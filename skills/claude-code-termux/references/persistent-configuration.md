# Persistent gateway configuration and credential safety

This guide stores the gateway URL and your own unified API key in a private file outside Git repositories. It never requires a secret in a command argument.

## Create a private environment file

Use the same Kali/Linux user that runs Claude Code. The example file is under your home configuration directory, not inside a project checkout.

```bash
# [KALI LINUX]
umask 077
mkdir -p "$HOME/.config/claude-code-termux"
ENV_FILE="$HOME/.config/claude-code-termux/gateway.env"
read -rs -p "Gateway origin (for example http://127.0.0.1:3001): " GATEWAY_URL
printf '\n'
read -rs -p "Your FreeLLMAPI unified API key: " UNIFIED_KEY
printf '\n'
# Bash printf %q safely quotes values for the shell file; assignments are exported.
printf 'export ANTHROPIC_BASE_URL=%q\nexport ANTHROPIC_AUTH_TOKEN=%q\n' "$GATEWAY_URL" "$UNIFIED_KEY" > "$ENV_FILE"
chmod 600 "$ENV_FILE"
unset UNIFIED_KEY GATEWAY_URL
ls -ld "$HOME/.config/claude-code-termux"
stat -c '%a %n' "$ENV_FILE"
```

Expected permissions for the file: `600`. The containing directory is created under the restrictive `umask 077`. If your `stat` implementation uses different options, use its documented permission display; do not print the file contents.

**Why use hidden input:** `read -rs` prevents input from being echoed to the terminal. The generated file contains exported assignments so child processes such as Claude Code inherit both variables. Putting a secret in a command argument can expose it in shell history, terminal scrollback, process listings, logs, or copied diagnostics. Do not put a real key in a pasted command, command-line option, URL, or chat message.

The unified key must be created by you in your own FreeLLMAPI dashboard. It is not a provider key. Provider keys are separately entered and managed in the dashboard; each user must supply their own.

## Load it from your shell startup file

For Bash, add the following source line to `~/.bashrc`. For Zsh, use the corresponding `~/.zshrc` file instead. Do not place secret values directly in the shell rc file.

```bash
# [KALI LINUX]
printf '\n[ -r "$HOME/.config/claude-code-termux/gateway.env" ] && . "$HOME/.config/claude-code-termux/gateway.env"\n' >> "$HOME/.bashrc"
. "$HOME/.bashrc"
```

Verify SET/UNSET only. Never print environment values, dump the environment, display the secret file, or enable shell tracing while credentials are loaded.

```bash
# [KALI LINUX]
if [ -n "${ANTHROPIC_BASE_URL:-}" ]; then printf 'ANTHROPIC_BASE_URL=SET\n'; else printf 'ANTHROPIC_BASE_URL=UNSET\n'; fi
if [ -n "${ANTHROPIC_AUTH_TOKEN:-}" ]; then printf 'ANTHROPIC_AUTH_TOKEN=SET\n'; else printf 'ANTHROPIC_AUTH_TOKEN=UNSET\n'; fi
stat -c '%a %n' "$HOME/.config/claude-code-termux/gateway.env"
```

Expected: both variables report `SET`; the file reports mode `600`. These checks do not reveal the secret.

## Rotate credentials

**Unified API key rotation**

1. Open your own FreeLLMAPI dashboard and regenerate/replace the unified API key using the dashboard's supported control.
2. Revoke or invalidate the old unified key in the dashboard if the interface offers a separate revoke action. Do not assume that creating a new key automatically revokes the previous one; verify the dashboard's behavior.
3. Replace the value in the private environment file using the same hidden-input procedure above.
4. Start a new shell and verify only that `ANTHROPIC_AUTH_TOKEN` is SET. Run the project verification scripts.

**Provider key rotation**

1. Rotate or revoke the old credential with the provider itself.
2. Replace that provider credential in your own FreeLLMAPI dashboard.
3. Run the dashboard's key test/health check. Do not confuse this provider credential with the unified key Claude Code uses.

If a credential may have been exposed, revoke/rotate it first. Do not wait for a repository cleanup before revoking a compromised credential.

## Remove the local credential file

First close Claude Code sessions and remove the source line you added to `~/.bashrc` (or `~/.zshrc`) using a text editor. Then, after confirming the path is exactly the dedicated configuration file below, remove it:

```bash
# [KALI LINUX]
printf 'Target: %s\n' "$HOME/.config/claude-code-termux/gateway.env"
```

**Warning — the next command permanently removes the credential file. Confirm the displayed target is the intended file before running it.**

```bash
# [KALI LINUX]
rm -- "$HOME/.config/claude-code-termux/gateway.env"
unset ANTHROPIC_BASE_URL ANTHROPIC_AUTH_TOKEN
```

If you no longer need the empty directory, remove it separately only after confirming it contains no other files. Revoke the unified key in the dashboard as well; deleting the local copy does not invalidate a server-side key.

## Keep secrets out of Git

The recommended file is outside the repository. Also ensure repository ignore rules cover common local secret files. Add patterns appropriate to your project, preserving any intentionally tracked example file:

```gitignore
# [KALI LINUX]
.env
.env.*
!.env.example
*.env
*.key
```

Do not commit the actual private environment file, provider credentials, unified API key, encryption key, backups, or database files. Review `git status --short` before committing.

If a secret was committed, **rotate/revoke it first** at the issuing dashboard or provider. Decide separately how to handle repository history with the repository owner. This guide does not instruct automatic history rewriting.

## Related checks

Use [docs/verification.md](../../../docs/verification.md), `scripts/verify-installation.sh`, and `scripts/diagnose.sh`. They are designed to avoid printing credential values. Do not duplicate their checks by printing environment variables or request headers.
