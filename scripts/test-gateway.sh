#!/usr/bin/env bash
# Local, credential-free regression tests for gateway response mapping.
set -u

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=./scripts/lib/gateway.sh
. "$root/scripts/lib/gateway.sh"

command -v python3 >/dev/null 2>&1 || { printf 'FAIL: python3 is required for mock-server tests\n'; exit 1; }
command -v curl >/dev/null 2>&1 || { printf 'FAIL: curl is required for mock-server tests\n'; exit 1; }
command -v timeout >/dev/null 2>&1 || { printf 'FAIL: timeout is required to bound each mock test\n'; exit 1; }
command -v git >/dev/null 2>&1 || { printf 'FAIL: git is required for identity-sentinel checks\n'; exit 1; }

run_bounded() {
  timeout --signal=TERM --kill-after=2s 30s "$@"
}

umask 077
tmpdir=$(mktemp -d) || exit 1
port_file="$tmpdir/port"
server_log="$tmpdir/server.log"
server_pid=''
mock_server="$tmpdir/mock_gateway.py"

# Adapt only the temporary mock: GET must omit anthropic-version; POST must retain it.
python3 - "$root/scripts/fixtures/mock_gateway.py" "$mock_server" <<'PY'
import pathlib, sys
source = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
source = source.replace("fixture_file = sys.argv[2]", "fixture_file = sys.argv[2]\nanthropic_fixture_file = sys.argv[3]")
old = 'return self.headers.get("Authorization") == "Bearer TEST_SENTINEL_DO_NOT_PRINT_9f6c2d" and self.headers.get("anthropic-version") == "2023-06-01"'
new = 'return self.headers.get("Authorization") == "Bearer TEST_SENTINEL_DO_NOT_PRINT_9f6c2d" and ((self.command == "GET" and self.headers.get("anthropic-version") is None) or (self.command == "POST" and self.headers.get("anthropic-version") == "2023-06-01"))'
if old not in source:
    raise SystemExit("mock auth function changed; refusing to build test server")
source = source.replace(old, new)
needle = '            elif scenario == "models-available":'
insert = '            elif scenario == "models-anthropic-fixture":\n                with open(anthropic_fixture_file, encoding="utf-8") as fixture:\n                    self.send_json(200, json.load(fixture))\n'
if needle not in source:
    raise SystemExit("mock catalogue routes changed; refusing to build test server")
source = source.replace(needle, insert + needle)
pathlib.Path(sys.argv[2]).write_text(source, encoding="utf-8")
PY

cleanup_test() {
  stop_mock_server
  rm -rf -- "$tmpdir"
}
trap cleanup_test EXIT
trap 'cleanup_test; exit 130' INT
trap 'cleanup_test; exit 143' TERM

stop_mock_server() {
  if [[ -n "$server_pid" ]]; then
    kill "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
    server_pid=''
  fi
}

start_mock_server() {
  port_file="$tmpdir/port-$RANDOM-$RANDOM"
  server_log="$tmpdir/server-$RANDOM.log"
  python3 -u "$mock_server" "$port_file" "$root/scripts/fixtures/models-catalogue-337.json" "$root/scripts/fixtures/models-catalogue-anthropic-101.json" >"$server_log" 2>&1 &
  server_pid=$!
  local ready_code=000 candidate_port=''
  for _ in {1..100}; do
    if [[ -s "$port_file" ]]; then
      candidate_port=$(cat "$port_file")
      ready_code=$(curl --silent --output /dev/null --connect-timeout 0.3 --max-time 0.7 --write-out '%{http_code}' "http://127.0.0.1:$candidate_port/__ready__" 2>/dev/null || true)
      if [[ "$ready_code" == '204' ]]; then break; fi
    fi
    sleep 0.1
  done
  if [[ ! -s "$port_file" || "$ready_code" != '204' ]]; then
    printf 'FAIL: mock server readiness failed\n'
    cat "$server_log"
    stop_mock_server
    return 1
  fi
  port="$candidate_port"
  base="http://127.0.0.1:$port"
  printf 'PASS: isolated mock server ready on ephemeral loopback port\n'
}
sentinel='TEST_SENTINEL_DO_NOT_PRINT_9f6c2d'
tests_passed=0
tests_failed=0

# An unparsable sourced library must fail closed in both public diagnostics.
printf 'if then\n' > "$tmpdir/unparseable-gateway.sh"
for script in verify-installation.sh diagnose.sh; do
  output=$(run_bounded env GATEWAY_LIBRARY_PATH="$tmpdir/unparseable-gateway.sh" bash "$root/scripts/$script" 2>&1)
  rc=$?
  load_ok=0
  if [[ "$rc" -eq 1 ]] && grep -Fq 'FAIL  Could not load scripts/lib/gateway.sh' <<< "$output"; then
    if [[ "$script" == verify-installation.sh ]] &&
       grep -Fq 'Summary: 0 PASS, 0 WARN, 1 FAIL' <<< "$output"; then
      load_ok=1
    elif [[ "$script" == diagnose.sh ]] &&
         grep -Fq 'Gateway summary: 0 PASS, 0 WARN, 1 FAIL' <<< "$output"; then
      load_ok=1
    fi
  fi
  if [[ "$load_ok" -eq 1 ]]; then
    printf 'PASS: %s fails closed when gateway library is unparsable (exit=1)\n' "$script"
    tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: %s did not fail closed on an unparsable gateway library (exit=%s)\n%s\n' "$script" "$rc" "$output"
    tests_failed=$((tests_failed + 1))
  fi
done

assert_case() {
  local name="$1" scenario="$2" expected_exit="$3" expected_line="$4" timeout_override="${5:-}"
  local output rc
  if ! start_mock_server; then tests_failed=$((tests_failed + 1)); return; fi
  output=$(run_bounded env ANTHROPIC_BASE_URL="$base/$scenario" ANTHROPIC_AUTH_TOKEN="$sentinel" ANTHROPIC_MODEL='mock-model' \
    GATEWAY_MESSAGE_TIMEOUT="${timeout_override:-20}" bash "$root/scripts/verify-installation.sh" 2>&1)
  rc=$?
  stop_mock_server
  if [[ "$rc" -eq "$expected_exit" ]] && grep -Fq "$expected_line" <<< "$output" && ! grep -Fq "$sentinel" <<< "$output"; then
    printf 'PASS: %s (exit=%s; expected line found)\n' "$name" "$rc"
    tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: %s (exit=%s expected=%s)\n' "$name" "$rc" "$expected_exit"
    printf 'Expected line: %s\n' "$expected_line"
    printf '%s\n' "$output"
    tests_failed=$((tests_failed + 1))
  fi
}

assert_case '200 valid Messages body' valid-200 0 'PASS  Messages API returned a valid Messages response'
assert_case '200 invalid JSON body' invalid-200 0 'WARN  Messages API returned HTTP 200, but the body is invalid JSON'
assert_case '200 wrong Messages shape' wrong-shape-200 0 'WARN  Messages API returned HTTP 200, but the body is invalid JSON'
assert_case '401 rejected credentials' 401 1 'FAIL  Gateway rejected credentials (HTTP 401)'
assert_case '403 rejected credentials' 403 1 'FAIL  Gateway rejected credentials (HTTP 403)'
assert_case '404 missing model/route' 404 1 'FAIL  Model not found or route unavailable (HTTP 404)'
assert_case '429 rate limited' 429 0 'WARN  Messages API is reachable but rate-limited (HTTP 429)'
assert_case '500 provider error' 500 1 'FAIL  Gateway/provider error (HTTP 500)'
assert_case 'request timeout' timeout 1 'FAIL  Messages API request failed' 2

closed_port=$(python3 - <<'PY'
import socket
s=socket.socket()
s.bind(("127.0.0.1", 0))
print(s.getsockname()[1])
s.close()
PY
)
output=$(run_bounded env ANTHROPIC_BASE_URL="http://127.0.0.1:$closed_port" ANTHROPIC_AUTH_TOKEN="$sentinel" ANTHROPIC_MODEL=mock-model bash "$root/scripts/verify-installation.sh" 2>&1)
rc=$?
if [[ "$rc" -eq 1 ]] && grep -Fq 'FAIL  Messages API request failed' <<< "$output" && ! grep -Fq "$sentinel" <<< "$output"; then
  printf 'PASS: connection refused (exit=1)\n'; tests_passed=$((tests_passed + 1))
else
  printf 'FAIL: connection refused (exit=%s)\n%s\n' "$rc" "$output"; tests_failed=$((tests_failed + 1))
fi

assert_catalogue() {
  local name="$1" scenario="$2" expected="$3" expected_exit="${4:-0}"
  local output rc
  if ! start_mock_server; then tests_failed=$((tests_failed + 1)); return; fi
  output=$(run_bounded env -u ANTHROPIC_MODEL ANTHROPIC_BASE_URL="$base/$scenario" ANTHROPIC_AUTH_TOKEN="$sentinel" bash "$root/scripts/verify-installation.sh" 2>&1)
  rc=$?
  stop_mock_server
  local extra_ok=1
  if [[ "$scenario" == 'models-available' ]]; then
    grep -Fq 'Available catalogue ID: available-chat-model' <<< "$output" || extra_ok=0
  fi
  if [[ "$scenario" == 'models-none' ]]; then
    grep -Fq 'Unavailable reason count: no_key=1' <<< "$output" || extra_ok=0
    grep -Fq 'Unavailable reason count: needsKey=1' <<< "$output" || extra_ok=0
  fi
  if [[ "$scenario" == 'models-invalid-json' ]]; then
    grep -Fq 'Could not parse catalogue' <<< "$output" || extra_ok=0
    if grep -Fq 'COUNTS ' <<< "$output"; then extra_ok=0; fi
  fi
  if [[ "$scenario" == 'models-field-absent' || "$scenario" == 'models-anthropic-fixture' ]]; then
    if grep -Fq 'COUNTS ' <<< "$output"; then extra_ok=0; fi
  fi
  if [[ "$scenario" == 'models-anthropic-fixture' ]]; then
    grep -Fq 'Anthropic-style list: 101 entries; availability not reported; has_more=true; list is paginated and not complete' <<< "$output" || extra_ok=0
    grep -Fq 'Availability cannot be determined from this catalogue response' <<< "$output" || extra_ok=0
    if grep -Eq 'COUNTS |MISSING_AVAILABLE|HAS_AVAILABLE|NONE_AVAILABLE|Available catalogue ID:' <<< "$output"; then extra_ok=0; fi
  fi
  if [[ "$rc" -eq "$expected_exit" && "$extra_ok" -eq 1 ]] && grep -Fq "$expected" <<< "$output" && ! grep -Fq "$sentinel" <<< "$output"; then
    printf 'PASS: %s (exit=%s)\n' "$name" "$rc"; tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: %s (exit=%s)\n%s\n' "$name" "$rc" "$output"; tests_failed=$((tests_failed + 1))
  fi
}
assert_catalogue '/v1/models available entry' models-available 'PASS  Models catalogue reachable, token accepted, and at least one entry has available=true.'
assert_catalogue '/v1/models realistic 337-entry fixture' models-fixture 'COUNTS total=337 available=102 unavailable=235 missing_available=0'
assert_catalogue '/v1/models Anthropic-style 101-entry fixture' models-anthropic-fixture 'Anthropic-style list: 101 entries; availability not reported'
assert_catalogue '/v1/models none available' models-none 'WARN  Models catalogue is reachable, but no entries have available=true.'
assert_catalogue '/v1/models empty list' models-empty 'WARN  Models catalogue is empty (0 models).'
assert_catalogue '/v1/models invalid JSON emits no counts' models-invalid-json 'WARN  Could not parse catalogue JSON or expected top-level data array; counts were not reported.'
assert_catalogue '/v1/models unrecognized shape emits no counts' models-field-absent 'WARN  Could not parse catalogue JSON or expected top-level data array; counts were not reported.'
assert_catalogue '/v1/models missing unavailable_reason' models-reason-absent 'PASS  Models catalogue reachable, token accepted, and at least one entry has available=true.'
assert_catalogue '/v1/models missing execution_status' models-execution-absent 'PASS  Models catalogue reachable, token accepted, and at least one entry has available=true.'
assert_catalogue '/v1/models 401' models-unauthorized 'FAIL  Models catalogue rejected credentials (HTTP 401).' 1
assert_catalogue '/v1/models 403' models-forbidden 'FAIL  Models catalogue rejected credentials (HTTP 403).' 1

assert_available_model_list_cap() {
  local script output rc listed
  if ! start_mock_server; then tests_failed=$((tests_failed + 1)); return; fi
  for script in verify-installation.sh diagnose.sh; do
    output=$(run_bounded env -u ANTHROPIC_MODEL ANTHROPIC_BASE_URL="$base/models-fixture" ANTHROPIC_AUTH_TOKEN="$sentinel" bash "$root/scripts/$script" 2>&1)
    rc=$?
    listed=$(grep -c '^INFO  Available catalogue ID:' <<< "$output" || true)
    if [[ "$rc" -eq 0 ]] &&
       [[ "$listed" -eq 10 ]] &&
       grep -Fq 'COUNTS total=337 available=102 unavailable=235 missing_available=0' <<< "$output" &&
       grep -Fq 'INFO  ... and 92 more (see the dashboard or GET /v1/models)' <<< "$output" &&
       grep -Fq 'INFO  Listed as available does not guarantee a request will succeed, and does not mean the model suits coding. Some entries are safety/guard classifiers.' <<< "$output"; then
      printf 'PASS: %s caps available model IDs at 10, reports 92 more, retains counts and caveat\n' "$script"
      tests_passed=$((tests_passed + 1))
    else
      printf 'FAIL: %s available model list cap (exit=%s; listed=%s)\n%s\n' "$script" "$rc" "$listed" "$output"
      tests_failed=$((tests_failed + 1))
    fi
  done
  stop_mock_server
}
assert_available_model_list_cap

assert_route_only() {
  local output rc
  if ! start_mock_server; then tests_failed=$((tests_failed + 1)); return; fi
  output=$(run_bounded env -u ANTHROPIC_MODEL ANTHROPIC_BASE_URL="$base/default-route" ANTHROPIC_AUTH_TOKEN="$sentinel" bash "$root/scripts/verify-installation.sh" 2>&1)
  rc=$?
  stop_mock_server
  if [[ "$rc" -eq 0 ]] && grep -Fq 'WARN  Messages API route returned HTTP 400. This route-only probe cannot confirm that the token is valid' <<< "$output"; then
    printf 'PASS: route-only HTTP 400 is WARN and never validates token (exit=0)\n'
    tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: route-only HTTP 400 mapping (exit=%s)\n%s\n' "$rc" "$output"
    tests_failed=$((tests_failed + 1))
  fi
}
assert_route_only


assert_route_status() {
  local scenario="$1" expected_exit="$2" expected_line="$3"
  local output rc
  if ! start_mock_server; then tests_failed=$((tests_failed + 1)); return; fi
  output=$(run_bounded env -u ANTHROPIC_MODEL ANTHROPIC_BASE_URL="$base/$scenario" ANTHROPIC_AUTH_TOKEN="$sentinel" bash "$root/scripts/verify-installation.sh" 2>&1)
  rc=$?
  stop_mock_server
  if [[ "$rc" -eq "$expected_exit" ]] && grep -Fq "$expected_line" <<< "$output"; then
    printf 'PASS: route-only %s status mapping (exit=%s)\n' "$scenario" "$rc"
    tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: route-only %s status mapping (exit=%s)\n%s\n' "$scenario" "$rc" "$output"
    tests_failed=$((tests_failed + 1))
  fi
}
assert_route_status route-200 0 'WARN  Messages API route responded HTTP 200.'
assert_route_status route-401 1 'FAIL  Gateway rejected credentials (HTTP 401).'
assert_route_status route-403 1 'FAIL  Gateway rejected credentials (HTTP 403).'


printf '\nLoopback URL validation:\n'
for url in 'http://localhost' 'http://localhost:3001' 'http://127.0.0.1:3001' 'http://[::1]:3001'; do
  if gateway_is_loopback_url "$url"; then printf 'PASS: accepted %s\n' "$url"; tests_passed=$((tests_passed + 1)); else printf 'FAIL: rejected valid %s\n' "$url"; tests_failed=$((tests_failed + 1)); fi
done
for url in 'http://127.0.0.1@evil.com' 'http://localhost:123@attacker.example' 'http://localhost.evil.com' 'https://example.com' 'http://127.0.0.1.evil.com'; do
  if ! gateway_is_loopback_url "$url"; then printf 'PASS: rejected %s\n' "$url"; tests_passed=$((tests_passed + 1)); else printf 'FAIL: accepted unsafe %s\n' "$url"; tests_failed=$((tests_failed + 1)); fi
done

printf '\nPrivate auth header check:\n'
if gateway_prepare_auth "$sentinel"; then
  header_mode=$(stat -c '%a' "$GATEWAY_HEADER_FILE")
  if [[ "$header_mode" == '600' ]] && grep -Fq 'Authorization: Bearer ' "$GATEWAY_HEADER_FILE"; then
    printf 'PASS: Authorization Bearer header has mode 600\n'; tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: auth header mode or format\n'; tests_failed=$((tests_failed + 1))
  fi
  gateway_cleanup
else
  printf 'FAIL: could not create auth header\n'; tests_failed=$((tests_failed + 1))
fi

printf '\nEnvironment detection fixtures (env -i; PREFIX unset):\n'
kali_os_release="$root/scripts/fixtures/os-release-kali"
debian_os_release="$root/scripts/fixtures/os-release-debian"
missing_os_release="$root/scripts/fixtures/termux-no-os-release"
for script in preflight.sh verify-installation.sh diagnose.sh; do
  clean_output=$(run_bounded env -i PATH="$PATH" HOME="$HOME" OS_RELEASE_FILE="$kali_os_release" bash "$root/scripts/$script" 2>&1)
  if grep -Fq 'Kali Linux' <<< "$clean_output"; then
    printf 'PASS: %s detects Kali fixture on any host\n' "$script"; tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: %s Kali fixture detection\n%s\n' "$script" "$clean_output"; tests_failed=$((tests_failed + 1))
  fi
  clean_output=$(run_bounded env -i PATH="$PATH" HOME="$HOME" OS_RELEASE_FILE="$debian_os_release" bash "$root/scripts/$script" 2>&1)
  if { [[ "$script" == preflight.sh ]] && grep -Fq 'Debian GNU/Linux' <<< "$clean_output"; } || { [[ "$script" != preflight.sh ]] && grep -Fq 'Linux/other' <<< "$clean_output"; }; then
    printf 'PASS: %s handles Debian fixture\n' "$script"; tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: %s Debian fixture detection\n%s\n' "$script" "$clean_output"; tests_failed=$((tests_failed + 1))
  fi
  clean_output=$(run_bounded env -i PATH="$PATH" HOME="$HOME" TERMUX_VERSION='0.test' OS_RELEASE_FILE="$missing_os_release" bash "$root/scripts/$script" 2>&1)
  if grep -Fq 'Termux' <<< "$clean_output"; then
    printf 'PASS: %s detects Termux without os-release\n' "$script"; tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: %s Termux-without-os-release fixture\n%s\n' "$script" "$clean_output"; tests_failed=$((tests_failed + 1))
  fi
done

printf '\nSecret and Git identity sentinel checks across all three scripts:\n'
git_email_sentinel='GIT_EMAIL_SENTINEL_73c91a@example.invalid'
git config --file "$tmpdir/gitconfig" user.email "$git_email_sentinel"
for script in preflight.sh verify-installation.sh diagnose.sh; do
  if ! start_mock_server; then tests_failed=$((tests_failed + 1)); continue; fi
  output=$(run_bounded env ANTHROPIC_BASE_URL="$base/models-available" ANTHROPIC_AUTH_TOKEN="$sentinel" ANTHROPIC_MODEL=mock-model \
    GIT_CONFIG_GLOBAL="$tmpdir/gitconfig" bash "$root/scripts/$script" 2>&1)
  stop_mock_server
  if ! grep -Fq "$sentinel" <<< "$output" && ! grep -Fq "$git_email_sentinel" <<< "$output"; then
    printf 'PASS: %s does not print token or Git email sentinels\n' "$script"; tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: %s printed a token or Git email sentinel\n' "$script"; tests_failed=$((tests_failed + 1))
  fi
done

printf '\nTOTAL: %d PASS, %d FAIL\n' "$tests_passed" "$tests_failed"
(( tests_failed == 0 ))
