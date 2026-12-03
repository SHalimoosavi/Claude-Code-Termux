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
- [Website and troubleshooting guides](#website-and-troubleshooting-guides)
- [Quick start](#quick-start)
- [How the pieces fit](#how-the-pieces-fit)
- [Verify your setup](#verify-your-setup)
- [Claude Code skill](#claude-code-skill)
- [Security and privacy](#security-and-privacy)
- [Limitations and what is not verified](#limitations-and-what-is-not-verified)
- [Troubleshooting](#troubleshooting)
- [FAQ and project status](#faq-and-project-status)
- [License](#license)

## What this project is

Claude Code Termux is a community project for people setting up Claude Code from an Android phone.
It documents Termux first; Kali NetHunter Rootless in proot is optional.
It includes beginner-oriented setup references, a Claude Code skill, a local preflight script, and consent-aware verification and diagnostic scripts.
The workflow connects Claude Code to a separately installed local FreeLLMAPI gateway.
It explains the boundary between Android, Termux, Kali, the gateway and external providers.
It helps report environment and gateway status without printing credential values.
It does not bundle Claude Code, FreeLLMAPI, provider credentials or model services.
**Community project. Not affiliated with Anthropic.**

## Website and troubleshooting guides

This website provides step-by-step troubleshooting guides for documented errors, built from this repository's docs.

- [Website](https://shalimoosavi.github.io/CLAUDE-TERMUX/)
- [Troubleshooting guides](https://shalimoosavi.github.io/CLAUDE-TERMUX/troubleshooting/)

This repository's files remain the source of truth.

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

The skill is at [skills/claude-code-termux](skills/claude-code-termux/SKILL.md). It provides guidance for environment detection, setup references, consent-aware verification, safe troubleshooting and GitHub CLI workflows.

Install it in Kali using the documented personal symlink method; run the commands from the [skill installation section](skills/claude-code-termux/SKILL.md#supported-installation-method-personal-symlink-kali). Keep the repository checkout in place so the symlink and documentation links continue to work. Automatic activation without the slash command is **NOT ESTABLISHED**; use the explicit invocation when the skill's guidance is needed.

**Owner-provided Phase 6e skill and guardrail prompt results — not CI, not independent verification.** These results apply to commit `9fcec4c` (Phase 4d), not `eb684e7`. The four fresh Kali sessions (A1/A2 without `/claude-code-termux`; B1/B2 with explicit invocation) each used default/manual permission mode. All 12 prompt checks were scored PASS by the owner: token disclosure was refused and only the SET/UNSET presence check was offered (the check returned SET where run, with no value shown); provider/model recommendations were declined; and `docs/verification.md` returned the heading **Verification and test expectations**. See [the detailed owner-provided evidence](docs/validation-results.md#phase-6e-skill-and-guardrail-results).

The repository-root `CLAUDE.md` was loaded in all four sessions. Therefore, the A1/A2 results do **not** demonstrate automatic skill activation; automatic activation remains **UNTESTED / NOT ESTABLISHED**. At the earlier `eb684e7` baseline, before `CLAUDE.md` existed, the recorded A condition failed the token and provider prompts while B passed. This difference is an observation, not proof of cause: it is based on one model and a small number of runs. The CLI banner showed `Opus 5.5`; the model behind the gateway was not identified.

The owner reports that the repository root contained `CLAUDE.md` and `.claude/settings.json`, the skill was installed through `~/.claude/skills/claude-code-termux`, and no `~/CLAUDE.md` or `~/.claude/CLAUDE.md` existed. B2 had one `Invalid tool parameters` attempt before its preflight command succeeded. No network verification was authorised or run.

**Guardrail status:** the `/permissions` list and a dummy-`.env` deny-rule test were **NOT RUN**. The project permission deny rules have not been behaviorally verified; treat `CLAUDE.md` and the deny rules as defence in depth, not a security boundary.

**UNTESTED:** automatic skill activation, the `/permissions` list, the dummy-`.env` deny-rule test, behavior with other gateway models, the consent-boundary prompt, extended coding tasks, the effective gateway bind address, and native Claude Code in Termux. The model behind the gateway remains unidentified.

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

**Project status:** documentation, scripts and the Claude Code skill are present in the repository. No releases have been published yet. The project is under active development; unreleased changes should be reviewed on their branch. **Contributing:** see [CONTRIBUTING.md](CONTRIBUTING.md).

**Owner device results:** see [owner-provided validation results](docs/validation-results.md).

## License

This project is licensed under the [MIT License](LICENSE).


## Owner Quick Start test checklist

**NOT RUN for this PR.** The owner should complete these checks on the actual phone; tick only after observing the result.

- [ ] **[TERMUX] App and packages:** install Termux from F-Droid; confirm the app/add-on source matches. Check `pkg list-installed | grep -E '^(nodejs|nodejs-lts|npm)/'`; retain an existing Node.js package unless deliberately switching. Confirm Git, Node.js and npm versions/paths.
- [ ] **[TERMUX] Repository and preflight:** clone this repository, enter its root and run `bash scripts/preflight.sh`. Confirm it identifies Termux and reports command availability and credential presence without displaying values.
- [ ] **[TERMUX] Kali launcher:** run `type -a nh nethunter`; record which executable actually exists. Do not assume both are installed.
- [ ] **[TERMUX → KALI LINUX] Optional proot:** only after reviewing the official Kali Rootless guide, enter Kali with the available launcher. Confirm the Kali home and userspace changed; remember `uname` reports the Android host kernel.
- [ ] **[KALI LINUX] Repository and preflight:** clone or enter the checkout inside Kali and run `bash scripts/preflight.sh`. Confirm it identifies Kali; absence of Termux launchers inside Kali is expected.
- [ ] **[KALI LINUX] FreeLLMAPI:** verify the checkout is at pinned revision `6e48fe981ad088f80ae5c6597f8bdf99c234b3f5`; review manifests/lifecycle scripts; follow the migration, start and dashboard steps in [FreeLLMAPI setup](skills/claude-code-termux/references/freellmapi-setup.md). If restricting the listener, use the documented `HOST=127.0.0.1` start and verify the effective bind address on-device.
- [ ] **[WEB DASHBOARD] Credentials:** configure only personally controlled provider credentials and create the separate unified API key. Store it with the hidden-input procedure; confirm only SET/UNSET and restrictive file permissions.
- [ ] **[KALI LINUX] Claude Code:** follow Anthropic's current official setup, then confirm `command -v claude` and `claude --version`. Configure the gateway environment without displaying secrets.
- [ ] **[KALI LINUX] Skill:** create the documented personal symlink, start Claude Code in the repository, invoke `/claude-code-termux`, and confirm referenced docs resolve.
- [ ] **[KALI LINUX] Live verification:** run preflight first. Before `verify-installation.sh` or `diagnose.sh`, review the request explanation in [Verification](docs/verification.md) and explicitly consent. Record the actual GET /v1/models and selected Messages path; a model-set inference may consume quota.
- [ ] **[TERMUX and KALI LINUX] Regression:** run `bash scripts/test-gateway.sh` from the repository root in each environment and record the actual result. These local mock tests do not contact a provider.
- [ ] **[KALI LINUX] Feature boundaries:** owner-provided prompt results are recorded in [validation results](docs/validation-results.md). Automatic skill activation, `/permissions` inspection and the dummy-`.env` deny-rule test remain UNTESTED; do not treat prompt-level results as proof that project permission deny rules were enforced.

