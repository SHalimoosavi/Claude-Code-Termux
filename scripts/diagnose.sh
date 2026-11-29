#!/usr/bin/env bash
# Read-only diagnostic summary; never prints credential values or Git identity data.
set -u

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./scripts/lib/gateway.sh
. "$script_dir/lib/gateway.sh"

say() { printf '%s\n' "$*"; }
version_or_missing() {
  local label="$1" tool="$2" flag="$3" output
  if command -v "$tool" >/dev/null 2>&1; then
    output=$("$tool" "$flag" 2>/dev/null | head -n 1)
    printf '%s version: %s\n' "$label" "${output:-unknown}"
  else
    printf '%s version: not installed\n' "$label"
  fi
}

# OS_RELEASE_FILE is a test-only override; it suppresses host-only Termux path checks.
os_release_file="${OS_RELEASE_FILE:-/etc/os-release}"
if [[ -n "${TERMUX_VERSION-}" || "${PREFIX-}" == *com.termux* ]]; then
  environment='Termux'
elif [[ -z "${OS_RELEASE_FILE-}" && -d /data/data/com.termux/files/usr ]]; then
  environment='Termux'
elif [[ -r "$os_release_file" ]] && grep -qi "^ID=kali$" "$os_release_file"; then
  environment='Kali Linux'
else
  environment='Linux/other'
fi

say 'Claude Code Termux — diagnostic report'
printf 'Environment: %s\n' "$environment"
printf 'Architecture: %s\n' "$(uname -m 2>/dev/null || printf 'unknown')"
if [[ "$environment" == 'Kali Linux' ]]; then
  printf 'Kernel version: %s (under proot this is the Android host kernel)\n' "$(uname -r 2>/dev/null || printf 'unknown')"
else
  printf 'Kernel version: %s\n' "$(uname -r 2>/dev/null || printf 'unknown')"
fi
printf 'HOME path: %s\n' "${HOME:-UNSET}"

say ''
say 'Tool versions:'
printf 'Bash version: %s\n' "${BASH_VERSION:-unknown}"
version_or_missing Node node --version
version_or_missing npm npm --version
version_or_missing Git git --version
version_or_missing 'Claude Code' claude --version
version_or_missing 'GitHub CLI' gh --version

say ''
say 'Environment variables (presence only; values are never displayed):'
for name in ANTHROPIC_BASE_URL ANTHROPIC_AUTH_TOKEN ANTHROPIC_MODEL; do
  if [[ -n "${!name-}" ]]; then printf '%s: SET\n' "$name"; else printf '%s: UNSET\n' "$name"; fi
done

say ''
say 'GitHub CLI:'
if command -v gh >/dev/null 2>&1; then
  if gh auth status >/dev/null 2>&1; then say 'Authentication: active (details suppressed)'; else say 'Authentication: not active or unavailable (details suppressed)'; fi
else
  say 'Authentication: not checked (gh is unavailable)'
fi

say ''
say 'Gateway diagnostic:'
gateway_run_checks
printf 'Gateway summary: %d PASS, %d WARN, %d FAIL\n' "$GATEWAY_PASS" "$GATEWAY_WARN" "$GATEWAY_FAIL"

say ''
say 'No listener scan was attempted. ss/netlink permissions are not required.'
say 'Diagnostic complete. Review output before sharing; paths and environment details may be identifying.'
gateway_exit_code
 "$os_release_file"; then
  environment='Kali Linux'
else
  environment='Linux/other'
fi

say 'Claude Code Termux — diagnostic report'
printf 'Environment: %s\n' "$environment"
printf 'Architecture: %s\n' "$(uname -m 2>/dev/null || printf 'unknown')"
printf 'Kernel version: %s (under proot this is the Android host kernel)\n' "$(uname -r 2>/dev/null || printf 'unknown')"
printf 'HOME path: %s\n' "${HOME:-UNSET}"

say ''
say 'Tool versions:'
printf 'Bash version: %s\n' "${BASH_VERSION:-unknown}"
version_or_missing Node node --version
version_or_missing npm npm --version
version_or_missing Git git --version
version_or_missing 'Claude Code' claude --version
version_or_missing 'GitHub CLI' gh --version

say ''
say 'Environment variables (presence only; values are never displayed):'
for name in ANTHROPIC_BASE_URL ANTHROPIC_AUTH_TOKEN ANTHROPIC_MODEL; do
  if [[ -n "${!name-}" ]]; then printf '%s: SET\n' "$name"; else printf '%s: UNSET\n' "$name"; fi
done

say ''
say 'GitHub CLI:'
if command -v gh >/dev/null 2>&1; then
  if gh auth status >/dev/null 2>&1; then say 'Authentication: active (details suppressed)'; else say 'Authentication: not active or unavailable (details suppressed)'; fi
else
  say 'Authentication: not checked (gh is unavailable)'
fi

say ''
say 'Gateway diagnostic:'
gateway_run_checks
printf 'Gateway summary: %d PASS, %d WARN, %d FAIL\n' "$GATEWAY_PASS" "$GATEWAY_WARN" "$GATEWAY_FAIL"

say ''
say 'No listener scan was attempted. ss/netlink permissions are not required.'
say 'Diagnostic complete. Review output before sharing; paths and environment details may be identifying.'
gateway_exit_code
