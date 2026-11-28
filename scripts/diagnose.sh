#!/usr/bin/env bash
# Read-only diagnostic summary; never prints credential values.
set -u

say() { printf '%s\n' "$*"; }
version_or_missing() {
  local tool="$1" flag="$2"
  if command -v "$tool" >/dev/null 2>&1; then
    "$tool" "$flag" 2>/dev/null | head -n 1
  else
    printf '%s: not installed\n' "$tool"
  fi
}

if [[ -n "${TERMUX_VERSION-}" || "${PREFIX-}" == *com.termux* || -d /data/data/com.termux/files/usr ]]; then
  environment='Termux'
elif [[ -r /etc/os-release ]] && grep -qi '^ID=kali$' /etc/os-release; then
  environment='Kali Linux'
else
  environment='Linux/other'
fi

say 'Claude Code Termux — diagnostic report'
printf 'Environment: %s\n' "$environment"
printf 'Architecture: %s\n' "$(uname -m 2>/dev/null || printf 'unknown')"
printf 'Kernel: %s\n' "$(uname -r 2>/dev/null || printf 'unknown')"
printf 'HOME: %s\n' "${HOME:-UNSET}"

say ''
say 'Versions:'
printf 'Bash: %s\n' "${BASH_VERSION:-unknown}"
version_or_missing node --version
version_or_missing npm --version
version_or_missing git --version
version_or_missing claude --version
version_or_missing gh --version

say ''
say 'Environment variables (presence only):'
for name in ANTHROPIC_BASE_URL ANTHROPIC_AUTH_TOKEN ANTHROPIC_MODEL; do
  if [[ -n "${!name-}" ]]; then printf '%s: SET\n' "$name"; else printf '%s: UNSET\n' "$name"; fi
done

say ''
say 'GitHub CLI:'
if command -v gh >/dev/null 2>&1; then
  if gh auth status >/dev/null 2>&1; then say 'Authentication: active (details suppressed)'; else say 'Authentication: not active or unavailable'; fi
else
  say 'Authentication: not checked (gh is unavailable)'
fi

say ''
say 'Gateway diagnostic:'
if ! command -v curl >/dev/null 2>&1; then
  say 'WARN: curl unavailable; no gateway request made.'
elif [[ -z "${ANTHROPIC_BASE_URL-}" ]]; then
  say 'WARN: ANTHROPIC_BASE_URL is UNSET; no gateway request made.'
elif [[ -z "${ANTHROPIC_AUTH_TOKEN-}" ]]; then
  say 'WARN: ANTHROPIC_AUTH_TOKEN is UNSET; no authenticated gateway request made.'
else
  base_url="${ANTHROPIC_BASE_URL%/}"
  case "$base_url" in
    http://localhost|https://localhost|http://127.0.0.1|https://127.0.0.1|http://\[::1\]|https://\[::1\]|http://localhost:*|https://localhost:*|http://127.0.0.1:*|https://127.0.0.1:*|http://\[::1\]:*|https://\[::1\]:*)
      header_file=''
      if ! header_file=$(mktemp); then
        say 'WARN: could not create private temporary header file; no gateway request made.'
      else
        (umask 077; printf 'Authorization: Bearer %s\n' "$ANTHROPIC_AUTH_TOKEN" > "$header_file")
        chmod 600 "$header_file"
        code=$(curl --silent --show-error --max-time 15 --output /dev/null --write-out '%{http_code}' \
          --request POST "$base_url/v1/messages" --header "@$header_file" \
          --header 'Content-Type: application/json' \
          --header 'anthropic-version: 2023-06-01' --data '{}' 2>/dev/null) || code='000'
        rm -f -- "$header_file"
        if [[ "$code" == '000' ]]; then say 'WARN: transport failure contacting the Messages API route.';
        else printf 'Messages API route HTTP status: %s (route probe only; not a model-success test)\n' "$code"; fi
      fi
      ;;
    *) say 'WARN: configured base URL is not loopback; refusing to send credentials to a remote host.' ;;
  esac
fi

say ''
say 'No listener scan was attempted. ss/netlink permissions are not required.'
say 'Diagnostic complete. Review output before sharing; paths and environment details may be identifying.'
