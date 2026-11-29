#!/usr/bin/env bash
# Read-only environment preflight for Termux and Linux/Kali.
set -u

say() { printf '%s\n' "$*"; }
command_status() {
  local name="$1"
  if command -v "$name" >/dev/null 2>&1; then
    printf 'OK      %s: %s\n' "$name" "$(command -v "$name")"
  else
    printf 'WARN    %s: not found (optional for some workflows)\n' "$name"
  fi
}
secret_status() {
  local name="$1"
  if [[ -n "${!name-}" ]]; then
    printf 'SET     %s\n' "$name"
  else
    printf 'UNSET   %s\n' "$name"
  fi
}

environment="Linux (distribution not identified)"
# OS_RELEASE_FILE is a test-only override; it takes precedence over host filesystem indicators.
os_release_file="${OS_RELEASE_FILE:-/etc/os-release}"
if [[ -n "${TERMUX_VERSION-}" || "${PREFIX-}" == *com.termux* ]]; then
  environment="Termux"
elif [[ -z "${OS_RELEASE_FILE-}" && -d /data/data/com.termux/files/usr ]]; then
  environment="Termux"
elif [[ -r "$os_release_file" ]]; then
  os_id=$(sed -n 's/^ID=//p' "$os_release_file" | head -n 1 | tr -d '"')
  pretty_name=$(sed -n 's/^PRETTY_NAME=//p' "$os_release_file" | head -n 1 | sed 's/^"//; s/"$//')
  if [[ "$os_id" == "kali" ]]; then
    environment="Kali Linux"
  elif [[ -n "$pretty_name" ]]; then
    environment="$pretty_name"
  fi
fi

say 'Claude Code Termux — preflight'
printf 'Environment: %s\n' "$environment"
printf 'Architecture: %s\n' "$(uname -m 2>/dev/null || printf 'unknown')"
printf 'OS kernel: %s\n' "$(uname -s 2>/dev/null || printf 'unknown')"
printf 'HOME: %s\n' "${HOME:-UNSET}"
printf 'Bash: %s\n' "${BASH_VERSION:-unknown}"

say ''
say 'Command availability (informational):'
for tool in curl git node npm claude gh; do command_status "$tool"; done

say ''
say 'Credential/environment presence (values are never displayed):'
secret_status ANTHROPIC_BASE_URL
secret_status ANTHROPIC_AUTH_TOKEN

say ''
say 'Network tools:'
if command -v curl >/dev/null 2>&1; then
  say 'OK      curl is available; gateway checks can use HTTP requests.'
else
  say 'WARN    curl is unavailable; gateway checks will be skipped.'
fi
if command -v ss >/dev/null 2>&1; then
  say 'INFO    ss exists but is not required or invoked by these scripts.'
else
  say 'INFO    ss is absent; this does not block diagnostics.'
fi

say ''
say 'Preflight complete. Missing optional commands are reported as WARN, not fatal.'
exit 0
