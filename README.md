<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/banner-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="assets/banner-light.svg">
    <img src="assets/banner-light.svg" alt="Claude Code Termux: an Android, Termux, optional Kali, Claude Code and local gateway setup guide">
  </picture>
</p>

<p align="center">A phone-first guide, verification scripts and Claude Code skill for using Claude Code with a local FreeLLMAPI gateway from Android Termux, with optional Kali NetHunter proot.</p>

<p align="center">
  <a href="https://github.com/SHalimoosavi/Claude-Code-Termux/actions/workflows/shell-quality.yml"><img src="https://github.com/SHalimoosavi/Claude-Code-Termux/actions/workflows/shell-quality.yml/badge.svg?branch=main" alt="Shell and Python quality workflow"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT License"></a>
  <a href="https://github.com/SHalimoosavi/Claude-Code-Termux/commits/main"><img src="https://img.shields.io/github/last-commit/SHalimoosavi/Claude-Code-Termux" alt="Last commit on main"></a>
</p>

## Contents

- [What this project is](#what-this-project-is)
- [Status](#status)
- [Website and troubleshooting guides](#website-and-troubleshooting-guides)
- [Quick start](#quick-start)
- [How the pieces fit](#how-the-pieces-fit)
- [Verify your setup](#verify-your-setup)
- [Claude Code skill](#claude-code-skill)
- [Security and privacy](#security-and-privacy)
- [Limitations and what is not verified](#limitations-and-what-is-not-verified)
- [Troubleshooting](#troubleshooting)
- [FAQ and project status](#faq-and-project-status)
- [How this project was made](#how-this-project-was-made)
- [Contributing](#contributing)
- [License](#license)

## What this project is

Claude Code Termux documents the owner-tested workflow:

**Termux → Kali NetHunter Rootless (proot) → Claude Code → a separately running local FreeLLMAPI gateway.**

The workflow uses Termux as the Android host environment and Kali as the Linux userspace in which Claude Code and the gateway are run. The Kali proot path has been owner-tested on one device; it is not a claim of universal device compatibility. Native Claude Code running directly in Termux is **UNVERIFIED** and is not recommended by this project.

The repository contains setup references, a Claude Code skill, local preflight and diagnostic scripts, and a mock-based gateway regression suite. It does not bundle Claude Code, FreeLLMAPI, provider credentials or model services.

**Community project. Not affiliated with Anthropic.**

> [!IMPORTANT]
> **Before you start**
> - Your configured upstream provider receives the prompts, code and other content routed through the gateway. Review that provider's data handling before use; do not send secrets or sensitive material.
> - This project makes no promise of free, unlimited, guaranteed or continuously available model capacity.
> - The third-party FreeLLMAPI npm dependency has **not been audited** by this project.
> - This is an AI-assisted project with owner-tested results on one device; see the [validation record](docs/validation-results.md) for scope and limitations.
> - This community project is not affiliated with Anthropic.

## Status

| Component | Status | Evidence |
|---|---|---|
| Documentation | Present; relative links are reviewed as part of this PR. | [Documentation and validation record](docs/validation-results.md) |
| Diagnostic scripts and local test suite (CI) | Scripts and local mock suite are included; CI runs repository quality checks. | [CI workflow](.github/workflows/shell-quality.yml) · [Validation record](docs/validation-results.md) |
| Kali proot path | Owner-tested on one device; not a universal compatibility claim. | [Owner validation](docs/validation-results.md#kali-proot) |
| Native Claude Code in Termux | **UNVERIFIED**; not recommended. | [Validation record](docs/validation-results.md#termux) |
| Skill and guardrails | Observed behaviour only; **not a security boundary**. | [Skill and guardrail results](docs/validation-results.md#phase-6e-skill-and-guardrail-results) |
| Gateway bind address | **UNVERIFIED**. | [Validation record](docs/validation-results.md#not-yet-tested) |
| Community device reports | 0 community reports recorded; collecting via the device-report issue form. | [Community device reports](docs/validation-results.md#community-device-reports-owner-collected) |

## Website and troubleshooting guides

The [project website](https://shalimoosavi.github.io/CLAUDE-TERMUX/) provides step-by-step guidance, with a separate [troubleshooting page](https://shalimoosavi.github.io/CLAUDE-TERMUX/troubleshooting/). The owner reports both paths returned HTTP/2 200 on 6 December 2026; see the [owner-provided availability record](docs/validation-results.md#website-availability-check). The repository remains the source of truth.

## How this project was made

This project was developed with AI assistance from GPT and Claude. The owner reviewed the changes, merged them and tested the documented workflows on one device. See the [device validation record](docs/validation-results.md). **UNTESTED** and **UNVERIFIED** labels are deliberate: they distinguish missing evidence from a confirmed result; they are not claims that a feature works.

## Quick start

Follow the detailed [installation guide](docs/installation.md) and the linked references as you go. Commands below are a short orientation, not a substitute for reading each step before running it. Keep Termux and Kali commands in their labelled environment.

<details open>
<summary><strong>1. Install Termux and prepare its tools</strong></summary>

Install Termux from [F-Droid](https://f-droid.org/packages/com.termux/) or the [official installation instructions](https://github.com/termux/termux-app#installation). Keep Termux and its add-ons from the same source.

**Important:** the project's tested Termux reference is `nodejs-lts`. Termux `nodejs` and `nodejs-lts` replace each other; do not install one over the other casually. If Node.js is already installed, keep it unless you deliberately intend to switch.

```bash
# [TERMUX]
pkg update
pkg list-installed | grep -E '^(nodejs|nodejs-lts|npm)/'
# Install git; install nodejs-lts only if neither Node.js package is installed.
pkg install git
# [TERMUX — only if neither nodejs nor nodejs-lts is installed]
pkg install nodejs-lts
# [TERMUX — only if npm is not installed]
pkg install npm
git --version
node --version
npm --version
```

Clone the repository in Termux:

```bash
# [TERMUX]
git clone https://github.com/SHalimoosavi/Claude-Code-Termux.git
cd Claude-Code-Termux
bash scripts/preflight.sh
```

See [Termux installation reference](skills/claude-code-termux/references/termux-installation.md) and [installation overview](docs/installation.md).

</details>

<details>
<summary><strong>2. Optional: enter Kali NetHunter Rootless</strong></summary>

Kali is optional. Before installing it, read the [official Kali NetHunter Rootless guide](https://www.kali.org/docs/nethunter/nethunter-rootless/) and the project's [Kali notes](skills/claude-code-termux/references/linux-environment.md). The official setup may download and execute an installer; review the current instructions and installer source first. This repository does not copy or run a remote installer.

```bash
# [TERMUX]
type -a nh nethunter
# Use whichever launcher exists:
nh
# OR, if nh is not present:
nethunter
```

Inside Kali, clone the repository separately if it is not already available there:

```bash
# [KALI LINUX]
git clone https://github.com/SHalimoosavi/Claude-Code-Termux.git
cd Claude-Code-Termux
bash scripts/preflight.sh
```

Termux and Kali have separate homes, installed packages and credentials. The absence of `nh`/`nethunter` inside Kali is expected: they are Termux-side launchers.

</details>

<details>
<summary><strong>3. Install Claude Code from its official instructions</strong></summary>

Claude Code is installed separately. Follow Anthropic's [official setup documentation](https://code.claude.com/docs/en/setup) and the [project's Claude Code setup reference](skills/claude-code-termux/references/claude-code-setup.md). Review the official installer before deciding to execute it. The project owner's observed working environment is Kali; Termux compatibility is **UNVERIFIED**.

```bash
# [KALI LINUX]
command -v claude
claude --version
```

</details>

<details>
<summary><strong>4. Install and configure FreeLLMAPI</strong></summary>

FreeLLMAPI is a separate third-party npm project, not included in this repository. Follow [FreeLLMAPI setup](skills/claude-code-termux/references/freellmapi-setup.md), which pins revision `6e48fe981ad088f80ae5c6597f8bdf99c234b3f5`. That revision was reviewed here by reading source only; this project has **NOT audited its dependencies**. Review the upstream source, package manifests, lockfile, dependencies and install scripts yourself before installing.

**[WEB DASHBOARD]** Configure only provider credentials that you control, then create your own unified API key. These are different credentials. Store the unified key using the [persistent configuration guide](skills/claude-code-termux/references/persistent-configuration.md); never paste it into a command or chat.

The upstream default HOST is `::`; if IPv6 is unavailable under the documented conditions, the server can fall back to `0.0.0.0`. To restrict the listener to IPv4 loopback, the reference documents `HOST=127.0.0.1`. The effective bind address on the owner's device remains **UNVERIFIED**.

</details>

<details>
<summary><strong>5. Run the project checks</strong></summary>

From the repository root in the environment where you intend to work:

```bash
# [TERMUX] or [KALI LINUX]
bash scripts/preflight.sh
```

Then read [Verification](docs/verification.md) before running either network-check script. Both `verify-installation.sh` and `diagnose.sh` make live gateway requests when the required variables are configured. They send an authenticated `GET /v1/models`; if `ANTHROPIC_MODEL` is unset they send a route-only `POST /v1/messages` with an intentionally invalid body; if it is set they send a real one-token inference request that may count against provider quota. They may also run `gh auth status`, which can contact GitHub. Obtain informed consent before running them.

</details>

## How the pieces fit

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/architecture-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/architecture-light.svg">
  <img src="assets/architecture-light.svg" alt="Architecture flow from Android through Termux and optional Kali to Claude Code, the local FreeLLMAPI gateway and external providers">
</picture>

Android hosts the Termux app. Kali, when used, is a separate proot Linux userspace sharing the Android host kernel. Claude Code sends compatible API requests to the separately running local gateway; the gateway routes requests to whichever upstream services its owner has configured. Provider behavior, availability and data handling are outside this repository's control.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/steps-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/steps-light.svg">
  <img src="assets/steps-light.svg" alt="Setup journey: Termux, optional Linux environment, Claude Code, FreeLLMAPI, GitHub and verification">
</picture>

Read [Architecture and trust boundaries](docs/architecture.md) for the detailed component responsibilities and credential boundaries.

## Verify your setup

| Script | What it does | Network? |
|---|---|---|
| `scripts/preflight.sh` | Local environment, command and variable-presence checks. | No |
| `scripts/verify-installation.sh` | Environment checks plus gateway catalogue and Messages-route checks. | Yes, when configured |
| `scripts/diagnose.sh` | Environment summary, tool versions and gateway checks. | Yes, when configured |
| `scripts/test-gateway.sh` | Local mock-server regression suite. | Local loopback mock only |

**Run preflight locally first:**

```bash
# [TERMUX] or [KALI LINUX]
bash scripts/preflight.sh
```

Preflight prints environment and command information and reports credentials only as **SET/UNSET**. It does not make gateway requests.

**Before running either live-check script:** understand and consent to the requests described in [Verification](docs/verification.md). The authenticated catalogue request is `GET /v1/models`. With `ANTHROPIC_MODEL` **UNSET**, the script uses a route-only `POST /v1/messages` with body `{}`; this does not validate the token. With `ANTHROPIC_MODEL` **SET**, it sends a real `POST /v1/messages` with `max_tokens: 1` and may consume provider quota. If `gh` is installed, `gh auth status` may contact GitHub. Never share raw diagnostic output without reviewing it for private details.

- **PASS:** the specific check met its documented success condition. A Messages PASS means a structurally valid response for that request; it does not rate coding quality.
- **WARN:** the check was inconclusive, unavailable, rate-limited or could not establish the relevant condition.
- **FAIL:** the check encountered a documented credential, route, provider/server or transport failure.

See [full status mapping and test expectations](docs/verification.md). A route-only probe never reports PASS.

For owner-run Termux and Kali checks, see the [device-validation protocol](docs/device-validation.md).

## Claude Code skill

The [Claude Code skill](skills/claude-code-termux/SKILL.md) provides setup, environment, consent and troubleshooting guidance. Install it using the documented Kali personal-symlink method and invoke it explicitly when needed. Its observed behaviour is guidance, not enforcement or a security boundary; automatic activation remains **UNTESTED / NOT ESTABLISHED**.

Phase 7b added settings-policy hardening and a CI regression check for the configuration. That check validates the repository's settings policy; it does not prove Claude Code enforces the rules at runtime. See the [validation record](docs/validation-results.md) for commit-level evidence and limitations.

## Security and privacy

- Read [SECURITY.md](SECURITY.md) and [Security guidance](docs/security.md).
- Scripts report credential presence only as **SET/UNSET**; they are designed not to print token values. Review output before sharing.
- Termux and Kali have separate GitHub CLI authentication state. On the owner's devices, `gh` stores its token in plaintext `$HOME/.config/gh/hosts.yml`; observed permissions were 0700 on the directory and 0600 on the file. Never display or share that file.
- **UNVERIFIED:** the effective gateway bind address on the owner's device. At the pinned upstream revision, the default is `::`, with a `0.0.0.0` fallback if IPv6 is unavailable under the documented conditions. Explicit `HOST=127.0.0.1` restricts the listener to IPv4 loopback. See [FreeLLMAPI setup](skills/claude-code-termux/references/freellmapi-setup.md#bind-address).
- **Privacy:** Whatever provider the gateway routes to receives the prompts and code or text you send. Provider retention and training policies vary and can change; this project cannot verify them. Do not send proprietary code, personal data or secrets. This project does not recommend any provider.

## Limitations and what is not verified

- No promise of free, unlimited or guaranteed capacity. Provider quotas, outages, eligibility, terms and availability change.
- A catalogue entry marked available is not a guarantee that an inference request will succeed.
- A PASS does not mean a model is suitable for coding or your workload.
- Claude Code feature compatibility through the gateway is **UNTESTED** beyond the owner's basic successful prompt.
- Owner-observed software versions are evidence from particular environments, not universal requirements.
- No model or provider is recommended by this project.
- Kali is optional; Termux and Kali have separate userspaces and credentials.
- This repository does not install or bundle Anthropic Claude Code, FreeLLMAPI or provider services.

## Troubleshooting

Start with the matching reference; do not delete configuration or reinstall packages as a first response.

- [Troubleshooting guides](https://shalimoosavi.github.io/CLAUDE-TERMUX/troubleshooting/)

| Problem | First check |
|---|---|
| `claude`, `node`, `npm` or `gh` not found | [PATH and tool lookup](skills/claude-code-termux/references/troubleshooting.md#troubleshooting) |
| Termux Node.js package changed | [Node.js package conflict](skills/claude-code-termux/references/termux-installation.md#update-package-metadata-and-install-base-tools) |
| `nh`/`nethunter` missing | [Kali launcher check](skills/claude-code-termux/references/linux-environment.md#entering-kali) |
| Gateway connection or HTTP error | [Gateway troubleshooting](skills/claude-code-termux/references/troubleshooting.md#troubleshooting) and [status mapping](docs/verification.md) |
| GitHub authentication/access denied | [GitHub CLI troubleshooting](skills/claude-code-termux/references/github-cli-setup.md#troubleshoot-authentication-safely) |

## FAQ and project status

See the [Frequently asked questions](docs/faq.md).

**Project status:** this repository is preparing a v0.1.0 pre-release. See the [release notes](docs/RELEASE-NOTES-v0.1.0.md). **Contributing:** see [CONTRIBUTING.md](CONTRIBUTING.md).
**Owner device results:** see [owner-provided validation results](docs/validation-results.md).

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) and the [detailed contribution guide](docs/contribution-guide.md). Use the issue forms for bug reports and owner-collected device reports; security reports must follow [SECURITY.md](SECURITY.md).

## License

This project is licensed under the [MIT License](LICENSE).
