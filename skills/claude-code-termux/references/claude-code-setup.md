# Claude Code setup with a third-party gateway

This guide installs the official Claude Code CLI in the project's owner-validated Kali proot environment and configures it to use a separately installed FreeLLMAPI gateway. FreeLLMAPI is a third-party gateway, not an Anthropic service. Compatibility with every Claude Code feature is **not guaranteed**.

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

## Termux platform status

**Official requirements checked: 30 November 2026.** Anthropic's [Claude Code setup page](https://code.claude.com/docs/en/setup), in its “System requirements” section, names macOS 13.0+, Windows 10 1809+ or Windows Server 2019+, Ubuntu 20.04+, Debian 10+, and Alpine Linux 3.19+. It specifies 4 GB+ RAM on x64 or ARM64, an internet connection, and Bash, Zsh, PowerShell, or CMD. Android and Termux are not included in that list. The same page's additional-dependencies section says ripgrep is usually included and Git is optional. These are Anthropic's published requirements as read on the date above; check the official page for later changes.

The project's validated Claude Code path is the owner's Kali NetHunter environment under proot: Claude Code 2.1.332 and one successful request through the configured gateway. This is owner-observed evidence for that environment, not an Anthropic support designation or a guarantee of general compatibility.

Native Claude Code in Termux is **UNVERIFIED** and is **not recommended by this project**. The owner has not installed or tested it there. Third-party community installers and patched-binary methods exist, but community reports conflict: some describe successful use while others report install or runtime failures. The project does not endorse these approaches. Many community methods publish instructions that pipe a remotely fetched script directly into a shell; this project will not recommend such a method unless the reader first downloads and reviews the script. No third-party installer or patched-binary command is provided here.

Termux's role in this project is the repository checkout, project scripts, optional FreeLLMAPI gateway, and launcher into Kali under proot. Any direct Claude Code experiment in Termux must be logged separately with actual device details, versions, commands, and output. An owner experiment is not evidence of a project-supported installation. See the upstream [Anthropic Android/Termux compatibility issue](https://github.com/anthropics/claude-code/issues/50270) for the ongoing discussion; it is not an installation recommendation.

## Configure the gateway

Complete [FreeLLMAPI setup](freellmapi-setup.md) and [persistent credential configuration](persistent-configuration.md) first. Set these variables in a private environment file loaded by your shell startup file:

- `ANTHROPIC_BASE_URL`: the gateway origin, without `/v1`. Anthropic clients append API paths such as `/v1/messages`.
- `ANTHROPIC_AUTH_TOKEN`: your own unified API key created in your FreeLLMAPI dashboard. Claude Code sends this value as a Bearer authorization token.

Anthropic documents both variables in its [environment variable reference](https://code.claude.com/docs/en/env-vars). Do not use `ANTHROPIC_API_KEY` as a substitute for this gateway's unified key.

The owner's observed local endpoint was `http://127.0.0.1:3001`. This is an observed client URL, not a statement about the gateway's bind address; the bind address is **UNVERIFIED**.

Verify only whether the variables are set; never print their values:

```bash
# [KALI LINUX]
if [ -n "${ANTHROPIC_BASE_URL:-}" ]; then printf 'ANTHROPIC_BASE_URL=SET\\n'; else printf 'ANTHROPIC_BASE_URL=UNSET\\n'; fi
if [ -n "${ANTHROPIC_AUTH_TOKEN:-}" ]; then printf 'ANTHROPIC_AUTH_TOKEN=SET\\n'; else printf 'ANTHROPIC_AUTH_TOKEN=UNSET\\n'; fi
command -v claude
claude --version
```

Start Claude Code from the repository you intend to work in:

```bash
# [KALI LINUX]
claude
```

**Observed owner test:** Claude Code 2.1.332 returned exactly `CLAUDE_GATEWAY_OK` once through the owner's gateway. This confirms one successful request; it does not establish which upstream model answered or prove broad feature compatibility.

## Limitations and recovery

- A successful connection does not prove that every tool, streaming mode, model selector, permission flow, classifier, or newer Claude Code feature works through the gateway.
- FreeLLMAPI's pinned source documents an Anthropic Messages API adapter, but its auto-mode server-side safeguard review is explicitly unsupported when no upstream provider supplies a result. See the [pinned API reference](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/api/01-rest-api.md#L357-L390).
- **Owner observation (Kali, Claude Code 2.1.332):** with auto mode enabled through this gateway, one command showed `Not run · auto mode's check had no usable answer`. Use Claude Code's default permission prompts for the skill workflow; do not treat auto mode as a safety safeguard. This records the observed result only and makes no broader claim about all commands or runs.
- If `claude` is not found, re-check PATH and the official [installation troubleshooting guide](https://code.claude.com/docs/en/troubleshooting).
- If authentication fails, confirm the variables are SET, confirm the unified key is current in the dashboard, and review [verification guidance](../../../docs/verification.md). Do not print the token while diagnosing.

See [persistent configuration](persistent-configuration.md) for rotation and removal, and [verification scripts](../../../docs/verification.md) for project checks.
