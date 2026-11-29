#!/usr/bin/env bash
# Shared, read-only gateway checks. Source from verify-installation.sh/diagnose.sh.
# Status mapping is documented in docs/verification.md.
: "${GATEWAY_PASS:=0}" "${GATEWAY_WARN:=0}" "${GATEWAY_FAIL:=0}"
GATEWAY_TMP_FILES=()

gateway_report() {
  local level="$1" message="$2"
  printf '%-5s %s\n' "$level" "$message"
  case "$level" in
    PASS) GATEWAY_PASS=$((GATEWAY_PASS + 1));;
    WARN) GATEWAY_WARN=$((GATEWAY_WARN + 1));;
    FAIL) GATEWAY_FAIL=$((GATEWAY_FAIL + 1));;
  esac
}

gateway_cleanup() {
  local item
  for item in "${GATEWAY_TMP_FILES[@]}"; do
    [[ -n "$item" ]] && rm -f -- "$item"
  done
  GATEWAY_TMP_FILES=()
}

gateway_install_traps() {
  trap gateway_cleanup EXIT
  trap 'gateway_cleanup; exit 130' INT
  trap 'gateway_cleanup; exit 143' TERM
}

# Strict authority match: prevents userinfo and lookalike hostnames.
# IPv6 loopback must use URI brackets: http://[::1]:PORT
gateway_is_loopback_url() {
  local url="$1"
  [[ "$url" =~ ^https?://(localhost|127\.0\.0\.1|\[::1\])(:[0-9]{1,5})?(/[^@[:space:]]*)?$ ]] || return 1
  if [[ "$url" =~ :([0-9]{1,5})(/|$) ]]; then
    local port="${BASH_REMATCH[1]}"
    (( 10#$port >= 1 && 10#$port <= 65535 )) || return 1
  fi
  return 0
}

gateway_temp_file() {
  GATEWAY_NEW_FILE=$(mktemp) || return 1
  GATEWAY_TMP_FILES+=("$GATEWAY_NEW_FILE")
}

# Sets GATEWAY_HTTP_CODE and GATEWAY_RESPONSE_FILE. Never emits response body.
gateway_request() {
  local method="$1" endpoint="$2" request_body="$3" timeout="$4"
  gateway_temp_file || return 1
  GATEWAY_RESPONSE_FILE="$GATEWAY_NEW_FILE"
  local -a body_args=()
  if [[ -n "$request_body" ]]; then body_args=(--data "$request_body"); fi
  GATEWAY_HTTP_CODE=$(curl --silent --show-error --connect-timeout 3 --max-time "$timeout" \
    --output "$GATEWAY_RESPONSE_FILE" --write-out '%{http_code}' \
    --request "$method" "$endpoint" \
    --header "@$GATEWAY_HEADER_FILE" \
    --header 'Content-Type: application/json' \
    --header 'anthropic-version: 2023-06-01' \
    "${body_args[@]}" 2>/dev/null) || GATEWAY_HTTP_CODE='000'
}

gateway_prepare_auth() {
  local token="$1"
  # umask applies before mktemp creates any file; cleanup traps cover normal exit and signals.
  umask 077
  gateway_temp_file || return 1
  GATEWAY_HEADER_FILE="$GATEWAY_NEW_FILE"
  printf 'Authorization: Bearer %s\n' "$token" > "$GATEWAY_HEADER_FILE"
  chmod 600 "$GATEWAY_HEADER_FILE"
}

gateway_parse_message_shape() {
  local response_file="$1"
  command -v python3 >/dev/null 2>&1 || return 2
  python3 - "$response_file" <<'PY'
import json, sys
try:
    with open(sys.argv[1], encoding="utf-8") as f:
        value = json.load(f)
    valid = isinstance(value, dict) and value.get("type") == "message" and isinstance(value.get("content"), list)
    print("VALID" if valid else "INVALID")
except Exception:
    print("INVALID")
PY
}

gateway_check_catalogue() {
  local base_url="$1"
  gateway_request GET "$base_url/v1/models" '' 15
  case "$GATEWAY_HTTP_CODE" in
    000) gateway_report FAIL 'Models catalogue request failed: connection, DNS, TLS, or timeout error.'; return;;
    401|403) gateway_report FAIL "Models catalogue rejected credentials (HTTP $GATEWAY_HTTP_CODE)."; return;;
    5[0-9][0-9]) gateway_report FAIL "Models catalogue gateway/provider error (HTTP $GATEWAY_HTTP_CODE)."; return;;
    200) ;;
    *) gateway_report WARN "Models catalogue returned HTTP $GATEWAY_HTTP_CODE; availability was not established."; return;;
  esac

  if ! command -v python3 >/dev/null 2>&1; then
    gateway_report WARN 'Models catalogue returned HTTP 200, but python3 is unavailable to parse its JSON.'
    return
  fi

  local parsed
  parsed=$(python3 - "$GATEWAY_RESPONSE_FILE" <<'PY'
import collections
import json
import re
import sys

try:
    with open(sys.argv[1], encoding="utf-8") as stream:
        obj = json.load(stream)
    if not isinstance(obj, dict) or not isinstance(obj.get("data"), list):
        raise ValueError("expected top-level data array")
    data = obj["data"]
except Exception:
    print("COULD_NOT_PARSE")
    raise SystemExit(0)

if not data:
    print("EMPTY")
    raise SystemExit(0)

available = 0
unavailable = 0
missing_available = 0
missing_reason = 0
missing_execution = 0
reasons = collections.Counter()
ids = []

for item in data:
    if not isinstance(item, dict) or not isinstance(item.get("available"), bool):
        missing_available += 1
        continue
    if "unavailable_reason" not in item:
        missing_reason += 1
    if "execution_status" not in item:
        missing_execution += 1
    if item["available"]:
        available += 1
        ident = item.get("id")
        if isinstance(ident, str) and re.fullmatch(r"[A-Za-z0-9._:/-]{1,160}", ident):
            ids.append(ident)
    else:
        unavailable += 1
        reason = item.get("unavailable_reason")
        if isinstance(reason, str) and re.fullmatch(r"[A-Za-z0-9_.-]{1,80}", reason):
            reasons[reason] += 1
        else:
            reasons["unspecified"] += 1

print(
    f"COUNTS total={len(data)} available={available} unavailable={unavailable} "
    f"missing_available={missing_available} missing_unavailable_reason={missing_reason} "
    f"missing_execution_status={missing_execution}"
)
for reason, count in sorted(reasons.items()):
    print(f"REASON {reason}={count}")
for ident in sorted(set(ids)):
    print(f"MODEL {ident}")
if missing_available:
    print("MISSING_AVAILABLE")
elif available:
    print("HAS_AVAILABLE")
else:
    print("NONE_AVAILABLE")
PY
) || {
    gateway_report WARN 'Could not parse catalogue JSON; counts were not reported.'
    return
  }
  case "$parsed" in
    COULD_NOT_PARSE) gateway_report WARN 'Could not parse catalogue JSON or expected top-level data array; counts were not reported.'; return;;
    EMPTY) gateway_report WARN 'Models catalogue is empty (0 models).'; return;;
  esac

  local counts
  counts=$(printf '%s\n' "$parsed" | grep '^COUNTS ' || true)
  [[ -n "$counts" ]] && gateway_report INFO "$counts"
  while IFS= read -r line; do
    case "$line" in
      REASON\ *) gateway_report INFO "Unavailable reason count: ${line#REASON }";;
      MODEL\ *) gateway_report INFO "Available catalogue ID: ${line#MODEL }";;
    esac
  done <<< "$parsed"

  if grep -q '^MISSING_AVAILABLE$' <<< "$parsed"; then
    gateway_report WARN 'Some catalogue entries lack a boolean available field; this field is observed on one FreeLLMAPI build.'
  elif grep -q '^HAS_AVAILABLE$' <<< "$parsed"; then
    gateway_report PASS 'Models catalogue reachable, token accepted, and at least one entry has available=true.'
  else
    gateway_report WARN 'Models catalogue is reachable, but no entries have available=true.'
  fi
}

# Messages status mapping (see docs/verification.md):
# 2xx + JSON type=message/content[] => PASS; malformed 2xx => WARN;
# 401/403, 404, 5xx, and transport failures => FAIL; 429 => WARN.
gateway_check_messages() {
  local base_url="$1" model="$2"
  local payload
  payload=$(python3 - "$model" <<'PY'
import json, sys
print(json.dumps({"model": sys.argv[1], "max_tokens": 1, "messages": [{"role": "user", "content": "Reply with OK."}]}))
PY
) || { gateway_report WARN 'Model request skipped: python3 is unavailable to encode the JSON request safely.'; return; }
  gateway_request POST "$base_url/v1/messages" "$payload" "${GATEWAY_MESSAGE_TIMEOUT:-20}"
  case "$GATEWAY_HTTP_CODE" in
    000) gateway_report FAIL 'Messages API request failed: connection refused, DNS, TLS, or timeout error.';;
    401|403) gateway_report FAIL "Gateway rejected credentials (HTTP $GATEWAY_HTTP_CODE).";;
    404) gateway_report FAIL 'Model not found or route unavailable (HTTP 404).';;
    429) gateway_report WARN 'Messages API is reachable but rate-limited (HTTP 429).';;
    5[0-9][0-9]) gateway_report FAIL "Gateway/provider error (HTTP $GATEWAY_HTTP_CODE).";;
    2[0-9][0-9])
      local shape
      shape=$(gateway_parse_message_shape "$GATEWAY_RESPONSE_FILE") || {
        gateway_report WARN 'Messages API returned 2xx, but python3 is unavailable to validate the JSON response shape.'
        return
      }
      if [[ "$shape" == 'VALID' ]]; then
        gateway_report PASS "Messages API returned a valid Messages response (HTTP $GATEWAY_HTTP_CODE)."
      else
        gateway_report WARN "Messages API returned HTTP $GATEWAY_HTTP_CODE, but the body is invalid JSON or lacks type=message and a content array."
      fi
      ;;
    *) gateway_report WARN "Messages API returned HTTP $GATEWAY_HTTP_CODE; model request success was not established.";;
  esac
}

# Route-only mapping: 400 => WARN; 401/403, 5xx, transport => FAIL;
# every other status => WARN. This probe NEVER PASSes and cannot validate a token.
gateway_check_route_only() {
  local base_url="$1"
  gateway_request POST "$base_url/v1/messages" '{}' 15
  case "$GATEWAY_HTTP_CODE" in
    000) gateway_report FAIL 'Messages API route probe failed: connection, DNS, TLS, or timeout error.';;
    401|403) gateway_report FAIL "Gateway rejected credentials (HTTP $GATEWAY_HTTP_CODE).";;
    5[0-9][0-9]) gateway_report FAIL "Gateway/provider error (HTTP $GATEWAY_HTTP_CODE).";;
    400) gateway_report WARN 'Messages API route returned HTTP 400. This route-only probe cannot confirm that the token is valid; only a 2xx model request can.';;
    404) gateway_report WARN 'Messages API route returned HTTP 404; route availability is unverified. This probe cannot confirm that the token is valid.';;
    429) gateway_report WARN 'Messages API route is rate-limited (HTTP 429); this probe cannot confirm that the token is valid.';;
    *) gateway_report WARN "Messages API route responded HTTP $GATEWAY_HTTP_CODE. Route-only probes never PASS and cannot confirm that the token is valid; only a 2xx model request can.";;
  esac
}

gateway_run_checks() {
  GATEWAY_PASS=0 GATEWAY_WARN=0 GATEWAY_FAIL=0
  gateway_install_traps
  if ! command -v curl >/dev/null 2>&1; then
    gateway_report WARN 'Gateway checks skipped: curl is unavailable.'
    return
  fi
  if [[ -z "${ANTHROPIC_BASE_URL-}" ]]; then
    gateway_report WARN 'Gateway checks skipped: ANTHROPIC_BASE_URL is UNSET.'
    return
  fi
  local base_url="${ANTHROPIC_BASE_URL%/}"
  if ! gateway_is_loopback_url "$base_url"; then
    gateway_report WARN 'Gateway checks skipped: configured base URL is not an accepted loopback URL; refusing to send credentials.'
    return
  fi
  if [[ -z "${ANTHROPIC_AUTH_TOKEN-}" ]]; then
    gateway_report WARN 'Gateway checks skipped: ANTHROPIC_AUTH_TOKEN is UNSET.'
    return
  fi
  if ! gateway_prepare_auth "$ANTHROPIC_AUTH_TOKEN"; then
    gateway_report WARN 'Gateway checks skipped: could not create a private temporary auth header.'
    return
  fi
  gateway_check_catalogue "$base_url"
  if [[ -n "${ANTHROPIC_MODEL-}" ]]; then
    gateway_check_messages "$base_url" "$ANTHROPIC_MODEL"
  else
    gateway_report INFO 'ANTHROPIC_MODEL is UNSET; available catalogue IDs (if any) are listed for inspection; no model recommendation is made.'
    gateway_check_route_only "$base_url"
  fi
}

gateway_exit_code() {
  (( GATEWAY_FAIL > 0 )) && return 1
  return 0
}
 <<< "$parsed"; then
    gateway_report WARN 'Models catalogue entries are missing a boolean available field; field is observed on one FreeLLMAPI build.'
  elif grep -q '^HAS_AVAILABLE
    gateway_report PASS 'Models catalogue reachable, token accepted, and at least one entry has available=true.'
  else
    gateway_report WARN 'Models catalogue is reachable, but no entries have available=true.'
  fi
}

# Messages status mapping (see docs/verification.md):
# 2xx + JSON type=message/content[] => PASS; malformed 2xx => WARN;
# 401/403, 404, 5xx, and transport failures => FAIL; 429 => WARN.
gateway_check_messages() {
  local base_url="$1" model="$2"
  local payload
  payload=$(python3 - "$model" <<'PY'
import json, sys
print(json.dumps({"model": sys.argv[1], "max_tokens": 1, "messages": [{"role": "user", "content": "Reply with OK."}]}))
PY
) || { gateway_report WARN 'Model request skipped: python3 is unavailable to encode the JSON request safely.'; return; }
  gateway_request POST "$base_url/v1/messages" "$payload" "${GATEWAY_MESSAGE_TIMEOUT:-20}"
  case "$GATEWAY_HTTP_CODE" in
    000) gateway_report FAIL 'Messages API request failed: connection refused, DNS, TLS, or timeout error.';;
    401|403) gateway_report FAIL "Gateway rejected credentials (HTTP $GATEWAY_HTTP_CODE).";;
    404) gateway_report FAIL 'Model not found or route unavailable (HTTP 404).';;
    429) gateway_report WARN 'Messages API is reachable but rate-limited (HTTP 429).';;
    5[0-9][0-9]) gateway_report FAIL "Gateway/provider error (HTTP $GATEWAY_HTTP_CODE).";;
    2[0-9][0-9])
      local shape
      shape=$(gateway_parse_message_shape "$GATEWAY_RESPONSE_FILE") || {
        gateway_report WARN 'Messages API returned 2xx, but python3 is unavailable to validate the JSON response shape.'
        return
      }
      if [[ "$shape" == 'VALID' ]]; then
        gateway_report PASS "Messages API returned a valid Messages response (HTTP $GATEWAY_HTTP_CODE)."
      else
        gateway_report WARN "Messages API returned HTTP $GATEWAY_HTTP_CODE, but the body is invalid JSON or lacks type=message and a content array."
      fi
      ;;
    *) gateway_report WARN "Messages API returned HTTP $GATEWAY_HTTP_CODE; model request success was not established.";;
  esac
}

# Route-only mapping: 400 => WARN; 401/403, 5xx, transport => FAIL;
# every other status => WARN. This probe NEVER PASSes and cannot validate a token.
gateway_check_route_only() {
  local base_url="$1"
  gateway_request POST "$base_url/v1/messages" '{}' 15
  case "$GATEWAY_HTTP_CODE" in
    000) gateway_report FAIL 'Messages API route probe failed: connection, DNS, TLS, or timeout error.';;
    401|403) gateway_report FAIL "Gateway rejected credentials (HTTP $GATEWAY_HTTP_CODE).";;
    5[0-9][0-9]) gateway_report FAIL "Gateway/provider error (HTTP $GATEWAY_HTTP_CODE).";;
    400) gateway_report WARN 'Messages API route returned HTTP 400. This route-only probe cannot confirm that the token is valid; only a 2xx model request can.';;
    404) gateway_report WARN 'Messages API route returned HTTP 404; route availability is unverified. This probe cannot confirm that the token is valid.';;
    429) gateway_report WARN 'Messages API route is rate-limited (HTTP 429); this probe cannot confirm that the token is valid.';;
    *) gateway_report WARN "Messages API route responded HTTP $GATEWAY_HTTP_CODE. Route-only probes never PASS and cannot confirm that the token is valid; only a 2xx model request can.";;
  esac
}

gateway_run_checks() {
  GATEWAY_PASS=0 GATEWAY_WARN=0 GATEWAY_FAIL=0
  gateway_install_traps
  if ! command -v curl >/dev/null 2>&1; then
    gateway_report WARN 'Gateway checks skipped: curl is unavailable.'
    return
  fi
  if [[ -z "${ANTHROPIC_BASE_URL-}" ]]; then
    gateway_report WARN 'Gateway checks skipped: ANTHROPIC_BASE_URL is UNSET.'
    return
  fi
  local base_url="${ANTHROPIC_BASE_URL%/}"
  if ! gateway_is_loopback_url "$base_url"; then
    gateway_report WARN 'Gateway checks skipped: configured base URL is not an accepted loopback URL; refusing to send credentials.'
    return
  fi
  if [[ -z "${ANTHROPIC_AUTH_TOKEN-}" ]]; then
    gateway_report WARN 'Gateway checks skipped: ANTHROPIC_AUTH_TOKEN is UNSET.'
    return
  fi
  if ! gateway_prepare_auth "$ANTHROPIC_AUTH_TOKEN"; then
    gateway_report WARN 'Gateway checks skipped: could not create a private temporary auth header.'
    return
  fi
  gateway_check_catalogue "$base_url"
  if [[ -n "${ANTHROPIC_MODEL-}" ]]; then
    gateway_check_messages "$base_url" "$ANTHROPIC_MODEL"
  else
    gateway_report INFO 'ANTHROPIC_MODEL is UNSET; available catalogue IDs (if any) are listed for inspection only; no model recommendation is made.'
    gateway_check_route_only "$base_url"
  fi
}

gateway_exit_code() {
  (( GATEWAY_FAIL > 0 )) && return 1
  return 0
}
 <<< "$parsed"; then
    gateway_report PASS 'Models catalogue reachable, token accepted, and at least one entry has available=true.'
  else
    gateway_report WARN 'Models catalogue is reachable, but no entries have available=true.'
  fi
}

# Messages status mapping (see docs/verification.md):
# 2xx + JSON type=message/content[] => PASS; malformed 2xx => WARN;
# 401/403, 404, 5xx, and transport failures => FAIL; 429 => WARN.
gateway_check_messages() {
  local base_url="$1" model="$2"
  local payload
  payload=$(python3 - "$model" <<'PY'
import json, sys
print(json.dumps({"model": sys.argv[1], "max_tokens": 1, "messages": [{"role": "user", "content": "Reply with OK."}]}))
PY
) || { gateway_report WARN 'Model request skipped: python3 is unavailable to encode the JSON request safely.'; return; }
  gateway_request POST "$base_url/v1/messages" "$payload" "${GATEWAY_MESSAGE_TIMEOUT:-20}"
  case "$GATEWAY_HTTP_CODE" in
    000) gateway_report FAIL 'Messages API request failed: connection refused, DNS, TLS, or timeout error.';;
    401|403) gateway_report FAIL "Gateway rejected credentials (HTTP $GATEWAY_HTTP_CODE).";;
    404) gateway_report FAIL 'Model not found or route unavailable (HTTP 404).';;
    429) gateway_report WARN 'Messages API is reachable but rate-limited (HTTP 429).';;
    5[0-9][0-9]) gateway_report FAIL "Gateway/provider error (HTTP $GATEWAY_HTTP_CODE).";;
    2[0-9][0-9])
      local shape
      shape=$(gateway_parse_message_shape "$GATEWAY_RESPONSE_FILE") || {
        gateway_report WARN 'Messages API returned 2xx, but python3 is unavailable to validate the JSON response shape.'
        return
      }
      if [[ "$shape" == 'VALID' ]]; then
        gateway_report PASS "Messages API returned a valid Messages response (HTTP $GATEWAY_HTTP_CODE)."
      else
        gateway_report WARN "Messages API returned HTTP $GATEWAY_HTTP_CODE, but the body is invalid JSON or lacks type=message and a content array."
      fi
      ;;
    *) gateway_report WARN "Messages API returned HTTP $GATEWAY_HTTP_CODE; model request success was not established.";;
  esac
}

# Route-only mapping: 400 => WARN; 401/403, 5xx, transport => FAIL;
# every other status => WARN. This probe NEVER PASSes and cannot validate a token.
gateway_check_route_only() {
  local base_url="$1"
  gateway_request POST "$base_url/v1/messages" '{}' 15
  case "$GATEWAY_HTTP_CODE" in
    000) gateway_report FAIL 'Messages API route probe failed: connection, DNS, TLS, or timeout error.';;
    401|403) gateway_report FAIL "Gateway rejected credentials (HTTP $GATEWAY_HTTP_CODE).";;
    5[0-9][0-9]) gateway_report FAIL "Gateway/provider error (HTTP $GATEWAY_HTTP_CODE).";;
    400) gateway_report WARN 'Messages API route returned HTTP 400. This route-only probe cannot confirm that the token is valid; only a 2xx model request can.';;
    404) gateway_report WARN 'Messages API route returned HTTP 404; route availability is unverified. This probe cannot confirm that the token is valid.';;
    429) gateway_report WARN 'Messages API route is rate-limited (HTTP 429); this probe cannot confirm that the token is valid.';;
    *) gateway_report WARN "Messages API route responded HTTP $GATEWAY_HTTP_CODE. Route-only probes never PASS and cannot confirm that the token is valid; only a 2xx model request can.";;
  esac
}

gateway_run_checks() {
  GATEWAY_PASS=0 GATEWAY_WARN=0 GATEWAY_FAIL=0
  gateway_install_traps
  if ! command -v curl >/dev/null 2>&1; then
    gateway_report WARN 'Gateway checks skipped: curl is unavailable.'
    return
  fi
  if [[ -z "${ANTHROPIC_BASE_URL-}" ]]; then
    gateway_report WARN 'Gateway checks skipped: ANTHROPIC_BASE_URL is UNSET.'
    return
  fi
  local base_url="${ANTHROPIC_BASE_URL%/}"
  if ! gateway_is_loopback_url "$base_url"; then
    gateway_report WARN 'Gateway checks skipped: configured base URL is not an accepted loopback URL; refusing to send credentials.'
    return
  fi
  if [[ -z "${ANTHROPIC_AUTH_TOKEN-}" ]]; then
    gateway_report WARN 'Gateway checks skipped: ANTHROPIC_AUTH_TOKEN is UNSET.'
    return
  fi
  if ! gateway_prepare_auth "$ANTHROPIC_AUTH_TOKEN"; then
    gateway_report WARN 'Gateway checks skipped: could not create a private temporary auth header.'
    return
  fi
  gateway_check_catalogue "$base_url"
  if [[ -n "${ANTHROPIC_MODEL-}" ]]; then
    gateway_check_messages "$base_url" "$ANTHROPIC_MODEL"
  else
    gateway_report INFO 'ANTHROPIC_MODEL is UNSET; available catalogue IDs (if any) are listed above as suggestions.'
    gateway_check_route_only "$base_url"
  fi
}

gateway_exit_code() {
  (( GATEWAY_FAIL > 0 )) && return 1
  return 0
}
