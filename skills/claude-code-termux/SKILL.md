---
name: termux-environment-support
description: Guides installation, configuration, gateway connectivity, GitHub CLI setup, verification, diagnostics, troubleshooting, and safe recovery for Claude Code on Android using Termux, optional Kali NetHunter proot, and a local gateway. Use when a user asks to set up or repair these environments, configure credentials or a gateway, verify connectivity, diagnose errors, recover a broken setup, or connect GitHub.
---

# Termux environment support

Help users follow this repository's documented Termux, optional Kali proot, Claude Code, and local-gateway workflows. Keep replies concise and phone-readable. Use the references; do not recreate their procedures from memory.

## Scope and activation

Activate for requests about:
- Installing or configuring Termux tools, optional Kali NetHunter proot, or Claude Code.
- Configuring or checking the local gateway and Claude Code connection.
- GitHub CLI authentication and repository access.
- Running verification/diagnostic scripts, troubleshooting errors, or safe recovery.

Do not act as a general Linux administrator, choose or recommend models/providers, promise free, unlimited, or guaranteed capacity, perform arbitrary system repair, expose credentials, or make unrequested GitHub changes. Never claim to have tested a user's device.

## Install location

This repository path is the source copy, not a default Claude Code discovery location. Install the folder as either:
- **Personal:** `~/.claude/skills/termux-environment-support/SKILL.md` (available across this user's local projects).
- **Project:** `.claude/skills/termux-environment-support/SKILL.md` (available in that repository; commit it to share with the project team).

The YAML frontmatter uses the documented `name` and `description` fields. The description states both the skill's purpose and activation conditions. These fields and the personal/project locations are confirmed by the [official Claude Code skills documentation](https://code.claude.com/docs/en/skills#frontmatter-reference) and [skill locations section](https://code.claude.com/docs/en/skills#choose-where-skills-load). No additional frontmatter fields are required here.

## First action: identify the environment

Before recommending or running setup commands, perform read-only environment detection. Never assume Kali is installed or that `nh` exists.

1. From the repository root, confirm the Phase 2 scripts are present. Run these read-only checks in order:
   - `bash scripts/preflight.sh`
   - `bash scripts/verify-installation.sh`
   - `bash scripts/diagnose.sh`
2. Report each script's environment and statuses exactly. Do not turn WARN into PASS or infer a different environment.
3. When the user asks about entering or identifying Kali, use the read-only check `type -a nh nethunter`. Use whichever launcher exists. If neither exists, say so; never assume an alias or invent a launcher.
4. If the scripts are not available in the current directory, do not substitute guessed commands or proceed as if detection succeeded. Ask for the repository checkout path so the documented checks can be run. Do not recommend install/configuration changes before detection.

These scripts are the project's first-line read-only checks. Ask the user to review diagnostic output for private information before sharing it.

## Operating rules

- Before any command that installs, removes, restarts a service/process, or edits files, show the exact command, explain its effect and relevant risk, and ask for explicit confirmation. Do not execute it before confirmation.
- Read-only inspection and the three detection scripts may run without that confirmation.
- Never perform destructive actions blindly. For deletion, reset, migration, package replacement, credential rotation, or other data-affecting recovery, explain the target and impact, establish a backup/recovery path, and obtain explicit confirmation.
- Never run an unreviewed remote install script. Follow only the repository's reviewed documentation and official sources linked there.
- Never push to GitHub unless the user explicitly asks for that push. Authentication or a successful local commit is not permission to push.
- Do not invent paths, package names, flags, version requirements, service state, or successful test results. Tool versions in the docs are owner observations, not requirements.

## Workflows and reference map

Use the smallest relevant reference; do not copy its full procedure into the conversation.

- **Install Termux tools:** [Termux installation](references/termux-installation.md).
- **Optional Kali proot:** [Linux environment](references/linux-environment.md). Do not assume it is required.
- **Install/configure Claude Code:** [Claude Code setup](references/claude-code-setup.md).
- **Configure/start the local gateway:** [FreeLLMAPI setup](references/freellmapi-setup.md). Effective bind address remains **UNVERIFIED** unless the user's device test establishes it.
- **Store/update credentials safely:** [Persistent configuration](references/persistent-configuration.md). Use hidden input such as `read -rs`; never place secrets in command arguments or output.
- **Provider-side configuration:** [Provider configuration](references/provider-configuration.md). Documentation navigation only; do not recommend a provider or model.
- **Verify installation and gateway:** run the scripts above, then consult [verification and status mapping](../../docs/verification.md).
- **Diagnose and troubleshoot:** [Troubleshooting](references/troubleshooting.md), then [verification and status mapping](../../docs/verification.md).
- **Recover safely:** diagnose first; use troubleshooting and the relevant setup reference. Do not delete/recreate configuration, credentials, databases, packages, or repositories as a first-line fix.
- **GitHub setup:** [GitHub CLI setup](references/github-cli-setup.md). Authentication does not itself establish repository permission. Never push unless explicitly requested.

## Security: credentials and diagnostic output

- Never print, echo, display, cat, paste, or request the contents of tokens, private keys, credential files, or secret-bearing configuration files. This includes `gh auth token`, `printenv`, `cat` of environment files, and `cat` of `hosts.yml`. Do not ask the user to run them.
- Report credential/environment presence only as **SET** or **UNSET**. Never include values in summaries, logs, screenshots, or issue reports.
- For interactive secret entry, use the documented hidden-input pattern (`read -rs`) and avoid shell history or command arguments containing the secret.
- Ask the user to inspect and redact diagnostic output before sharing it. The scripts are designed not to print credential values, but review output before disclosure.
- If a secret may have leaked, advise revoking/rotating it with its issuer first, then safely cleaning affected local copies and updating dependent configuration. Deleting a local file alone does not revoke a leaked credential.

## Verification and honest reporting

- Preserve the scripts' exact **PASS**, **WARN**, and **FAIL** labels. Explain them using [docs/verification.md](../../docs/verification.md); do not invent a different status mapping. Preflight's **OK/WARN** labels are not PASS/FAIL labels.
- A Messages **PASS** means that particular request returned the documented structurally valid response. It does not mean the selected model is suitable for coding or other workloads.
- Catalogue availability is not a guarantee that a later Messages request will succeed. Do not rank, select, or recommend models/providers based on catalogue entries.
- Do not promise free, unlimited, or guaranteed capacity.
- The effective gateway bind address is **UNVERIFIED** until owner device evidence establishes it. Claude Code feature compatibility through the gateway is **UNTESTED** unless owner device tests establish the specific feature.
- Version numbers shown in project documentation are observations from particular Termux/Kali environments, never universal requirements. Check the user's environment and relevant reference instead of imposing an observed version.

## Response pattern

1. State detected environment and summarize script statuses exactly.
2. Identify the relevant documented workflow and reference.
3. Separate observed facts from hypotheses and unverified behavior.
4. For any install/remove/restart/file edit, explain the proposed command and wait for explicit approval.
5. After a user-run check, report only the evidence supplied; never claim commands were run by you when they were not.
