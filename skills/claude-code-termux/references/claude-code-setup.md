# Claude Code setup with a third-party gateway

This guide installs the official Claude Code CLI and configures it to use a separately installed FreeLLMAPI gateway. FreeLLMAPI is a third-party gateway, not an Anthropic service. Compatibility with every Claude Code feature is **not guaranteed**.

## Install Claude Code

Use Anthropic's current official instructions: [Claude Code setup](https://code.claude.com/docs/en/setup). The official Linux/macOS native installer is hosted at `https://claude.ai/install.sh`.

**Security rule:** read the official page first, download the installer to a local file, review that file yourself, and only then decide whether to run it. Do not pipe an unreviewed remote script directly into a shell.

```bash
# [KALI LINUX]
mkdir -p "$HOME/.cache"
curl -fsSLo "$HOME/.cache/claude-install.sh" https://claude.ai/install.sh
less "$HOME/.cache/claude-install.sh"
```

After you have reviewed the downloaded script and accept what it does:

```bash
# [KALI LINUX]
bash "$HOME/.cache/claude-install.sh"
```

The official native Linux installer places its launcher at `~/.local/bin/claude`. If the shell cannot find it, check the path and add the directory to your shell startup file:

```bash
# [KALI LINUX]
ls -l "$HOME/.local/bin/claude"
export PATH="$HOME/.local/bin:$PATH"
command -v claude
claude --version
```

To persist PATH, add the export line to the startup file for the shell you actually use (for Bash, usually `~/.bashrc`; for Zsh, usually `~/.zshrc`). Open a new shell afterward. Do not assume the installer succeeded if `command -v claude` returns nothing.

**Platform limitation:** Anthropic's published installation matrix does not explicitly list Android Termux or Kali NetHunter proot as supported platforms. The owner's Kali device has Claude Code 2.1.332 at `~/.local/bin/claude`, but that observation is not an official support guarantee. Termux compatibility is **UNVERIFIED**.

## Configure the gateway

Complete [FreeLLMAPI setup](freellmapi-setup.md) and [persistent credential configuration](persistent-configuration.md) first. Set these variables in a private environment file loaded by your shell startup file:

- `ANTHROPIC_BASE_URL`: the gateway origin, without `/v1`. Anthropic clients append API paths such as `/v1/messages`.
- `ANTHROPIC_AUTH_TOKEN`: your own unified API key created in your FreeLLMAPI dashboard. Claude Code sends this value as a Bearer authorization token.

Anthropic documents both variables in its [environment variable reference](https://code.claude.com/docs/en/env-vars). Do not use `ANTHROPIC_API_KEY` as a substitute for this gateway's unified key.

The owner's observed local endpoint was `http://127.0.0.1:3001`. This is an observed client URL, not a statement about the gateway's bind address; the bind address is **UNVERIFIED**.

Verify only whether the variables are set; never print their values:

```bash
# [KALI LINUX]
if [ -n "${ANTHROPIC_BASE_URL:-}" ]; then printf 'ANTHROPIC_BASE_URL=SET\n'; else printf 'ANTHROPIC_BASE_URL=UNSET\n'; fi
if [ -n "${ANTHROPIC_AUTH_TOKEN:-}" ]; then printf 'ANTHROPIC_AUTH_TOKEN=SET\n'; else printf 'ANTHROPIC_AUTH_TOKEN=UNSET\n'; fi
command -v claude
claude --version
```

Start Claude Code from the repository you intend to work in:

```bash
# [KALI LINUX]
claude
```

**Observed owner test:** Claude Code 2.1.332 returned `FREE LLM API CONNECTION SUCCESSFUL` through the owner's gateway. This confirms that one tested connection path worked; it does not establish broad feature compatibility.

## Limitations and recovery

- A successful connection does not prove that every tool, streaming mode, model selector, permission flow, classifier, or newer Claude Code feature works through the gateway.
- FreeLLMAPI's pinned source documents an Anthropic Messages API adapter, but its auto-mode server-side safeguard review is explicitly unsupported when no upstream provider supplies a result. See the [pinned API reference](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/api/01-rest-api.md#L357-L390).
- **Owner observation (Kali, Claude Code 2.1.332):** with auto mode enabled through this gateway, one command showed `Not run · auto mode's check had no usable answer`. Use Claude Code's default permission prompts for the skill workflow; do not treat auto mode as a safety safeguard. This records the observed result only and makes no broader claim about all commands or runs.
- If `claude` is not found, re-check PATH and the official [installation troubleshooting guide](https://code.claude.com/docs/en/troubleshooting).
- If authentication fails, confirm the variables are SET, confirm the unified key is current in the dashboard, and review [verification guidance](../../../docs/verification.md). Do not print the token while diagnosing.

See [persistent configuration](persistent-configuration.md) for rotation and removal, and [verification scripts](../../../docs/verification.md) for project checks.
