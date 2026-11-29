#!/usr/bin/env bash
# Read-only installation checks. Does not install packages or modify configuration.
set -u

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./scripts/lib/gateway.sh
. "$script_dir/lib/gateway.sh"

pass=0
warn=0
fail=0
report() {
  local level="$1" message="$2"
  printf '%-5s %s\n' "$level" "$message"
  case "$level" in
    PASS) pass=$((pass + 1));;
    WARN) warn=$((warn + 1));;
    FAIL) fail=$((fail + 1));;
  esac
}

# OS_RELEASE_FILE is a test-only override; it suppresses host-only Termux path checks.
os_release_file="${OS_RELEASE_FILE:-/etc/os-release}"
if [[ -n "${TERMUX_VERSION-}" || "${PREFIX-}" == *com.termux* ]]; then
  report PASS 'Environment detected: Termux'
elif [[ -z "${OS_RELEASE_FILE-}" && -d /data/data/com.termux/files/usr ]]; then
  report PASS 'Environment detected: Termux'
elif [[ -r "$os_release_file" ]] && grep -qi '^ID=kali
  report PASS 'Environment detected: Kali Linux'
else
  report WARN 'Environment is Linux/other; Termux and Kali are the primary targets.'
fi

for tool in bash curl git; do
  if command -v "$tool" >/dev/null 2>&1; then
    report PASS "$tool is available"
  else
    report WARN "$tool is missing; related checks may be skipped"
  fi
done
for tool in node npm claude gh; do
  if command -v "$tool" >/dev/null 2>&1; then
    report PASS "$tool is available"
  else
    report WARN "$tool is missing"
  fi
done

if command -v gh >/dev/null 2>&1; then
  if gh auth status >/dev/null 2>&1; then
    report PASS 'GitHub CLI authentication is active (details suppressed)'
  else
    report WARN 'GitHub CLI is not authenticated or its status could not be checked'
  fi
fi

if [[ -n "${ANTHROPIC_BASE_URL-}" ]]; then
  report PASS 'ANTHROPIC_BASE_URL is SET'
else
  report WARN 'ANTHROPIC_BASE_URL is UNSET'
fi
if [[ -n "${ANTHROPIC_AUTH_TOKEN-}" ]]; then
  report PASS 'ANTHROPIC_AUTH_TOKEN is SET'
else
  report WARN 'ANTHROPIC_AUTH_TOKEN is UNSET'
fi

gateway_run_checks
pass=$((pass + GATEWAY_PASS))
warn=$((warn + GATEWAY_WARN))
fail=$((fail + GATEWAY_FAIL))

printf '\nSummary: %d PASS, %d WARN, %d FAIL\n' "$pass" "$warn" "$fail"
if (( fail > 0 )); then
  exit 1
fi
exit 0
 "$os_release_file"; then
  report PASS 'Environment detected: Kali Linux'
else
  report WARN 'Environment is Linux/other; Termux and Kali are the primary targets.'
fi

for tool in bash curl git; do
  if command -v "$tool" >/dev/null 2>&1; then
    report PASS "$tool is available"
  else
    report WARN "$tool is missing; related checks may be skipped"
  fi
done
for tool in node npm claude gh; do
  if command -v "$tool" >/dev/null 2>&1; then
    report PASS "$tool is available"
  else
    report WARN "$tool is missing"
  fi
done

if command -v gh >/dev/null 2>&1; then
  if gh auth status >/dev/null 2>&1; then
    report PASS 'GitHub CLI authentication is active (details suppressed)'
  else
    report WARN 'GitHub CLI is not authenticated or its status could not be checked'
  fi
fi

if [[ -n "${ANTHROPIC_BASE_URL-}" ]]; then
  report PASS 'ANTHROPIC_BASE_URL is SET'
else
  report WARN 'ANTHROPIC_BASE_URL is UNSET'
fi
if [[ -n "${ANTHROPIC_AUTH_TOKEN-}" ]]; then
  report PASS 'ANTHROPIC_AUTH_TOKEN is SET'
else
  report WARN 'ANTHROPIC_AUTH_TOKEN is UNSET'
fi

gateway_run_checks
pass=$((pass + GATEWAY_PASS))
warn=$((warn + GATEWAY_WARN))
fail=$((fail + GATEWAY_FAIL))

printf '\nSummary: %d PASS, %d WARN, %d FAIL\n' "$pass" "$warn" "$fail"
if (( fail > 0 )); then
  exit 1
fi
exit 0
