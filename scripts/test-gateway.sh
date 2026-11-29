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

cleanup_test() {
  if [[ -n "$server_pid" ]]; then
    kill "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
    server_pid=''
  fi
  rm -rf -- "$tmpdir"
}
trap cleanup_test EXIT
trap 'cleanup_test; exit 130' INT
trap 'cleanup_test; exit 143' TERM

python3 -u - "$port_file" "$root/scripts/fixtures/models-catalogue-337.json" >"$server_log" 2>&1 <<'PY' &
import json, sys, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

port_file = sys.argv[1]
fixture_file = sys.argv[2]
class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass
    def auth_ok(self):
        return self.headers.get("Authorization") == "Bearer TEST_SENTINEL_DO_NOT_PRINT_9f6c2d" and self.headers.get("anthropic-version") == "2023-06-01"
    def send_json(self, code, value, raw=False):
        body = value if raw else json.dumps(value)
        if isinstance(body, str):
            body = body.encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def do_GET(self):
        if self.path == '/__ready__':
            self.send_response(204)
            self.send_header('Content-Length', '0')
            self.end_headers()
            return
        if not self.auth_ok():
            self.send_json(401, {"error":"missing or incorrect auth/version headers"})
            return
        scenario = self.path.split("/", 2)[1] if self.path.count("/") >= 2 else ""
        if self.path.endswith("/v1/models"):
            if scenario == "models-invalid-json":
                self.send_json(200, "not-json", raw=True)
            elif scenario == "models-fixture":
                with open(fixture_file, encoding='utf-8') as fixture:
                    self.send_json(200, json.load(fixture))
            elif scenario == "models-available":
                self.send_json(200, {"data":[{"id":"available-chat-model","available":True,"unavailable_reason":None,"execution_status":"ready"},{"id":"locked-model","available":False,"unavailable_reason":"no_key","execution_status":"needsKey"}]})
            elif scenario == "models-none":
                self.send_json(200, {"data":[{"id":"locked-a","available":False,"unavailable_reason":"no_key","execution_status":"needsKey"},{"id":"locked-b","available":False,"unavailable_reason":"needsKey","execution_status":"needsKey"}]})
            elif scenario == "models-empty":
                self.send_json(200, {"data":[]})
            elif scenario == "models-field-absent":
                self.send_json(200, {"data":[{"id":"unknown-model"}]})
            elif scenario == "models-reason-absent":
                self.send_json(200, {"data":[{"id":"model-a","available":True}]})
            elif scenario == "models-execution-absent":
                self.send_json(200, {"data":[{"id":"model-a","available":True,"unavailable_reason":None}]})
            elif scenario == "models-unauthorized":
                self.send_json(401, {"error":"unauthorized"})
            elif scenario == "models-forbidden":
                self.send_json(403, {"error":"forbidden"})
            else:
                self.send_json(200, {"data":[{"id":"mock-model","available":True,"unavailable_reason":None,"execution_status":"ready"}]})
        else:
            self.send_json(404, {"error":"not found"})
    def do_POST(self):
        if not self.auth_ok():
            self.send_json(401, {"error":"missing or incorrect auth/version headers"})
            return
        scenario = self.path.split("/", 2)[1] if self.path.count("/") >= 2 else ""
        length = int(self.headers.get("Content-Length", "0"))
        self.rfile.read(length)
        if scenario == "timeout":
            time.sleep(4)
            try: self.send_json(200, {"type":"message","content":[]})
            except (BrokenPipeError, ConnectionResetError): pass
        elif scenario == "valid-200":
            self.send_json(200, {"type":"message","content":[{"type":"text","text":"OK"}]})
        elif scenario == "invalid-200":
            self.send_json(200, "not-json", raw=True)
        elif scenario == "wrong-shape-200":
            self.send_json(200, {"type":"error","content":[]})
        elif scenario == "route-200":
            self.send_json(200, {"type":"message","content":[]})
        elif scenario == "route-401":
            self.send_json(401, {"error":"unauthorized"})
        elif scenario == "route-403":
            self.send_json(403, {"error":"forbidden"})
        elif scenario == "401":
            self.send_json(401, {"error":"unauthorized"})
        elif scenario == "403":
            self.send_json(403, {"error":"forbidden"})
        elif scenario == "404":
            self.send_json(404, {"error":"model not found"})
        elif scenario == "429":
            self.send_json(429, {"error":"rate limited"})
        elif scenario == "500":
            self.send_json(500, {"error":"provider error"})
        else:
            self.send_json(400, {"error":"invalid request"})
server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
with open(port_file, "w") as f:
    f.write(str(server.server_address[1]))
server.serve_forever()
PY
server_pid=$!

ready_code=000
for _ in {1..100}; do
  if [[ -s "$port_file" ]]; then
    candidate_port=$(cat "$port_file")
    ready_code=$(curl --silent --output /dev/null --connect-timeout 0.2 --max-time 0.5 --write-out '%{http_code}' "http://127.0.0.1:$candidate_port/__ready__" 2>/dev/null || true)
    if [[ "$ready_code" != '000' && -n "$ready_code" ]]; then break; fi
  fi
  sleep 0.1
done
if [[ ! -s "$port_file" || "$ready_code" == '000' ]]; then
  printf 'FAIL: mock server did not start\n'
  cat "$server_log"
  exit 1
fi
port=$(cat "$port_file")
base="http://127.0.0.1:$port"
printf 'PASS: mock server ready on ephemeral loopback port\n'
sentinel='TEST_SENTINEL_DO_NOT_PRINT_9f6c2d'
tests_passed=0
tests_failed=0

assert_case() {
  local name="$1" scenario="$2" expected_exit="$3" expected_line="$4" timeout_override="${5:-}"
  local output rc
  output=$(run_bounded env ANTHROPIC_BASE_URL="$base/$scenario" ANTHROPIC_AUTH_TOKEN="$sentinel" ANTHROPIC_MODEL='mock-model' \
    GATEWAY_MESSAGE_TIMEOUT="${timeout_override:-20}" bash "$root/scripts/verify-installation.sh" 2>&1)
  rc=$?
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
  output=$(run_bounded env -u ANTHROPIC_MODEL ANTHROPIC_BASE_URL="$base/$scenario" ANTHROPIC_AUTH_TOKEN="$sentinel" bash "$root/scripts/verify-installation.sh" 2>&1)
  rc=$?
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
  if [[ "$rc" -eq "$expected_exit" && "$extra_ok" -eq 1 ]] && grep -Fq "$expected" <<< "$output" && ! grep -Fq "$sentinel" <<< "$output"; then
    printf 'PASS: %s (exit=%s)\n' "$name" "$rc"; tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: %s (exit=%s)\n%s\n' "$name" "$rc" "$output"; tests_failed=$((tests_failed + 1))
  fi
}
assert_catalogue '/v1/models available entry' models-available 'PASS  Models catalogue reachable, token accepted, and at least one entry has available=true.'
assert_catalogue '/v1/models realistic 337-entry fixture' models-fixture 'COUNTS total=337 available=102 unavailable=235 missing_available=0'
assert_catalogue '/v1/models none available' models-none 'WARN  Models catalogue is reachable, but no entries have available=true.'
assert_catalogue '/v1/models empty list' models-empty 'WARN  Models catalogue is empty (0 models).'
assert_catalogue '/v1/models invalid JSON emits no counts' models-invalid-json 'WARN  Could not parse catalogue JSON or expected top-level data array; counts were not reported.'
assert_catalogue '/v1/models missing available field' models-field-absent 'WARN  Some catalogue entries lack a boolean available field'
assert_catalogue '/v1/models missing unavailable_reason' models-reason-absent 'PASS  Models catalogue reachable, token accepted, and at least one entry has available=true.'
assert_catalogue '/v1/models missing execution_status' models-execution-absent 'PASS  Models catalogue reachable, token accepted, and at least one entry has available=true.'
assert_catalogue '/v1/models 401' models-unauthorized 'FAIL  Models catalogue rejected credentials (HTTP 401).' 1
assert_catalogue '/v1/models 403' models-forbidden 'FAIL  Models catalogue rejected credentials (HTTP 403).' 1

assert_route_only() {
  local output rc
  output=$(run_bounded env -u ANTHROPIC_MODEL ANTHROPIC_BASE_URL="$base/default-route" ANTHROPIC_AUTH_TOKEN="$sentinel" bash "$root/scripts/verify-installation.sh" 2>&1)
  rc=$?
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
  output=$(run_bounded env -u ANTHROPIC_MODEL ANTHROPIC_BASE_URL="$base/$scenario" ANTHROPIC_AUTH_TOKEN="$sentinel" bash "$root/scripts/verify-installation.sh" 2>&1)
  rc=$?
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
for url in 'http://127.0.0.1@evil.com' 'http://localhost.evil.com' 'https://example.com' 'http://127.0.0.1.evil.com'; do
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
  output=$(run_bounded env ANTHROPIC_BASE_URL="$base/models-available" ANTHROPIC_AUTH_TOKEN="$sentinel" ANTHROPIC_MODEL=mock-model \
    GIT_CONFIG_GLOBAL="$tmpdir/gitconfig" bash "$root/scripts/$script" 2>&1)
  if ! grep -Fq "$sentinel" <<< "$output" && ! grep -Fq "$git_email_sentinel" <<< "$output"; then
    printf 'PASS: %s does not print token or Git email sentinels\n' "$script"; tests_passed=$((tests_passed + 1))
  else
    printf 'FAIL: %s printed a token or Git email sentinel\n' "$script"; tests_failed=$((tests_failed + 1))
  fi
done

printf '\nTOTAL: %d PASS, %d FAIL\n' "$tests_passed" "$tests_failed"
(( tests_failed == 0 ))
