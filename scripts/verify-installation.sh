#!/usr/bin/env bash
# Read-only installation checks. Does not install packages or modify configuration.
set -u

pass=0
warn=0
fail=0
report() {
  local level="$1" message="$2"
  printf '%-5s %s\n' "$level" "$message"
  case "$level" in PASS) pass=$((pass + 1));; WARN) warn=$((warn + 1));; FAIL) fail=$((fail + 1));; esac
}

if [[ -n "${TERMUX_VERSION-}" || "${PREFIX-}" == *com.termux* || -d /data/data/com.termux/files/usr ]]; then
  report PASS 'Environment detected: Termux'
elif [[ -r /etc/os-release ]] && grep -qi '^ID=kali$' /etc/os-release; then
  report PASS 'Environment detected: Kali Linux'
else
  report WARN 'Environment is Linux/other; Termux and Kali are the primary targets.'
fi

for tool in bash curl git; do
  if command -v "$tool" >/dev/null 2>&1; then report PASS "$tool is available"; else report WARN "$tool is missing; related checks may be skipped"; fi
done
for tool in node npm claude gh; do
  if command -v "$tool" >/dev/null 2>&1; then report PASS "$tool is available"; else report WARN "$tool is missing"; fi
done

if command -v gh >/dev/null 2>&1; then
  if gh auth status >/dev/null 2>&1; then report PASS 'GitHub CLI authentication is active (details suppressed)';
  else report WARN 'GitHub CLI is not authenticated or its status could not be checked'; fi
fi

if [[ -n "${ANTHROPIC_BASE_URL-}" ]]; then report PASS 'ANTHROPIC_BASE_URL is SET'; else report WARN 'ANTHROPIC_BASE_URL is UNSET'; fi
if [[ -n "${ANTHROPIC_AUTH_TOKEN-}" ]]; then report PASS 'ANTHROPIC_AUTH_TOKEN is SET'; else report WARN 'ANTHROPIC_AUTH_TOKEN is UNSET'; fi

# Claude Code's Anthropic-compatible request route is POST /v1/messages.
# Do not probe the gateway root: a root 404 does not establish API health.
if ! command -v curl >/dev/null 2>&1; then
  report WARN 'Gateway check skipped: curl is unavailable.'
elif [[ -z "${ANTHROPIC_BASE_URL-}" ]]; then
  report WARN 'Gateway check skipped: ANTHROPIC_BASE_URL is UNSET.'
else
  base_url="${ANTHROPIC_BASE_URL%/}"
  case "$base_url" in
    http://localhost|https://localhost|http://127.0.0.1|https://127.0.0.1|http://\[::1\]|https://\[::1\]) ;;
    http://localhost:*|https://localhost:*|http://127.0.0.1:*|https://127.0.0.1:*|http://\[::1\]:*|https://\[::1\]:*) ;;
    *) report WARN 'Gateway request skipped: configured base URL is not loopback; refusing to send credentials to a remote host.'; base_url='' ;;
  esac
  if [[ -n "$base_url" ]]; then
    if [[ -z "${ANTHROPIC_AUTH_TOKEN-}" ]]; then
      report WARN 'Gateway route probe skipped: ANTHROPIC_AUTH_TOKEN is UNSET.'
    else
      header_file=''
      if ! header_file=$(mktemp); then
        report WARN 'Gateway request skipped: could not create a private temporary header file.'
      else
        (umask 077; printf 'Authorization: Bearer %s\n' "$ANTHROPIC_AUTH_TOKEN" > "$header_file")
        chmod 600 "$header_file"
        if [[ -n "${ANTHROPIC_MODEL-}" ]]; then
          model="$ANTHROPIC_MODEL"
          if [[ ! "$model" =~ ^[A-Za-z0-9._:/-]+$ ]]; then
            report WARN 'Model request skipped: ANTHROPIC_MODEL contains unsupported characters.'
          else
            payload=$(printf '{"model":"%s","max_tokens":1,"messages":[{"role":"user","content":"Reply with OK."}]}' "$model")
            http_code=$(curl --silent --show-error --max-time 20 --output /dev/null --write-out '%{http_code}' \
              --request POST "$base_url/v1/messages" --header "@$header_file" \
              --header 'Content-Type: application/json' \
              --header 'anthropic-version: 2023-06-01' --data "$payload" 2>/dev/null) || http_code='000'
            if [[ "$http_code" =~ ^2[0-9][0-9]$ ]]; then report PASS "Messages API model request returned HTTP $http_code.";
            elif [[ "$http_code" == '000' ]]; then report WARN 'Messages API request failed at transport level (timeout, connection, TLS, or curl error).';
            else report WARN "Messages API returned HTTP $http_code; endpoint was contacted, but model/auth/provider success is not verified."; fi
          fi
        else
          # Invalid body probes route-level handling only; it is not a model test.
          http_code=$(curl --silent --show-error --max-time 15 --output /dev/null --write-out '%{http_code}' \
            --request POST "$base_url/v1/messages" --header "@$header_file" \
            --header 'Content-Type: application/json' \
            --header 'anthropic-version: 2023-06-01' --data '{}' 2>/dev/null) || http_code='000'
          if [[ "$http_code" == '000' ]]; then report WARN 'Messages API route probe failed at transport level.';
          elif [[ "$http_code" == '404' ]]; then report WARN 'Messages API route returned HTTP 404; configured route may be unavailable.';
          else report WARN "Messages API route responded HTTP $http_code; set ANTHROPIC_MODEL to run a real model request. This was not a model-success test."; fi
        fi
        rm -f -- "$header_file"
      fi
    fi
  fi
fi

printf '\nSummary: %d PASS, %d WARN, %d FAIL\n' "$pass" "$warn" "$fail"
if (( fail > 0 )); then exit 1; fi
exit 0
