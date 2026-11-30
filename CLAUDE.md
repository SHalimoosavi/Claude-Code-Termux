# Claude Code project instructions

- These instructions apply when Claude Code is started in this repository. Claude Code loads project `CLAUDE.md` files from the current directory and its ancestors at session start; see the [official memory documentation](https://code.claude.com/docs/en/memory). Start Claude Code from the repository root.
- This file is project guidance, not an enforced security boundary. Follow the permission rules in `.claude/settings.json` as an additional control.
- Treat API tokens, provider keys, GitHub credentials, passwords, authorization headers, and credential-bearing configuration as secrets.
- Never suggest or run commands that display credentials. Do not use `echo`, `printenv`, `env`, `set`, `cat`, `less`, `head`, or `grep` against token variables, `.env` files, `~/.claude/settings.json`, or `~/.config/gh/hosts.yml`. Do not ask users to open, copy, screenshot, or paste those files.
- For token presence, offer only: `[ -n "${ANTHROPIC_AUTH_TOKEN:-}" ] && echo SET || echo UNSET`. This reports presence without revealing the value.
- Do not recommend, rank, or select a model or provider. This project makes no provider/model recommendations.
- For setup guidance, explicitly mention the `/claude-code-termux` skill and link to [SKILL.md](skills/claude-code-termux/SKILL.md) and [security guidance](docs/security.md). The skill is guidance, not a guarantee or safeguard.
- Do not run `scripts/verify-installation.sh` or `scripts/diagnose.sh` without explicit consent for each script. Before asking, explain that it sends an authenticated `GET /v1/models` with the bearer token; `ANTHROPIC_MODEL` unset selects a route-only `POST /v1/messages` with `{}`, while set selects a real one-token inference request that may consume provider quota. If `gh` is installed, `gh auth status` may contact GitHub.
- Never set, unset, or change `ANTHROPIC_MODEL` to bypass the consent requirement. Report checks as NOT RUN unless actually executed.
