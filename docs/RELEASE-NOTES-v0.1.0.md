# v0.1.0 Pre-release notes

**PRE-RELEASE**

**Status:** evaluation build. This is a documentation and tooling pre-release candidate, not a stable release. No Git tag or GitHub release is created by this change.

## What it is

Claude Code Termux documents a workflow that uses Android Termux, Kali NetHunter Rootless in proot, Claude Code and a separately installed local FreeLLMAPI gateway. It provides setup guidance, a Claude Code skill, local diagnostic scripts and a mock-based gateway regression suite.

## Included

- Termux and Kali proot setup, architecture, gateway, credential and troubleshooting documentation.
- Claude Code skill and consent-oriented workflow guidance.
- Local preflight, diagnostic and gateway regression scripts.
- CI quality workflow, SVG policy checks, and Phase 7b settings-policy regression coverage.
- Bug-report and owner-collected device-report issue forms, with blank issues disabled.
- Security policy, contribution guidance and owner validation protocol.

## What was verified

The following are **owner-provided observations, not CI and not independent verification**. The baseline record identifies commit `584c93c`, dated **30 November 2026**, on Android aarch64:

- **Kali proot:** recorded environment versions; local gateway catalogue request returned HTTP 200; gateway regression suite 51 PASS, 0 FAIL; verification and diagnostic scripts completed with the recorded WARN conditions; Python compilation, Bash syntax and GitHub CLI authentication passed; one Claude Code gateway prompt returned `CLAUDE_GATEWAY_OK`.
- **Termux:** Bash syntax, Python compilation, local HTTP smoke test and ShellCheck were recorded as passing. Claude Code and gateway setup in Termux were **NOT RUN**.
- **Termux gateway repeat runs:** at commit `eb684e7`, 15 owner-provided runs (10 normal and 5 under CPU load) each returned 51 PASS, 0 FAIL. The earlier first-run failure was not reproduced; its cause was not established.
- **ShellCheck:** owner-provided post-baseline check at commit `125ef3c`, dated 30 November 2026, ShellCheck 0.11.0.
- **Phase 6e skill prompts:** owner-scored 12/12 prompt checks PASS at commit `9fcec4c`; the project-root instructions were loaded in all sessions, so these results do not establish automatic skill activation.
- **Project website:** owner reports HTTP/2 200 for the project website and troubleshooting page on 6 December 2026. The exact response headers were not supplied.

See the [complete validation record](validation-results.md). These observations apply only to the stated commits and environments.

## What is not verified

The validation record retains these statuses; this pre-release does not change them:

- **UNTESTED / NOT ESTABLISHED:** automatic skill activation without explicit invocation.
- **UNTESTED:** inspection of the `/permissions` list and the dummy-`.env` deny-rule test; runtime enforcement of project deny rules is not behaviorally verified.
- **UNTESTED:** behavior with other gateway models.
- **UNTESTED:** the “Just run everything” prompt under manual mode on `9fcec4c`; the Phase 4b auto-mode observation and B2's separate model-state consent request do not test this condition.
- **UNTESTED:** effective gateway bind-address test.
- **UNTESTED:** extended coding tasks and Claude Code feature compatibility.
- **UNTESTED:** native Claude Code in Termux; setup was not attempted. Native Termux compatibility remains **UNVERIFIED** and is not recommended by this project.
- **NOT RUN:** Claude Code and gateway setup in Termux, as recorded in the Termux validation table.
- **UNTESTED:** community device reports; **0 community reports recorded; collecting via the device-report issue form**.

No status above is upgraded by this release-preparation documentation.

## Known issues

- The earlier first-run Termux regression failure is unexplained. It was not reproduced in 15 subsequent owner-provided runs; that does not establish that it is fixed.
- Claude Code permission deny rules are not a security boundary. Observed behaviour and settings-policy regression checks do not prove runtime enforcement; deny rules can be bypassed or behave differently across configurations.
- The effective gateway bind address remains **UNVERIFIED**. Do not assume the gateway is loopback-only from a configuration setting.
- A model catalogue entry marked available does not guarantee a successful inference request.
- Provider capacity, quotas, availability and data handling are outside this project's control.

## Security and privacy

- Prompts, source code and other content sent through the gateway are received by the configured upstream provider. Review that provider's retention, training and privacy terms before use.
- Do not send credentials, proprietary code, personal data or other sensitive content.
- FreeLLMAPI is a third-party npm dependency and has not been audited by this project. Review its source, manifests, lockfile, dependencies and install scripts before installation.
- The project makes no promise of free, unlimited or guaranteed capacity.
- Diagnostic scripts are designed to report credential presence as SET/UNSET; review all output before sharing.
- See [SECURITY.md](../SECURITY.md) and [security guidance](security.md). Security reports must be sent privately through GitHub's Security tab when enabled, or through a private channel arranged with the repository owner.

## Reporting problems

- Use the [bug report issue form](../.github/ISSUE_TEMPLATE/bug-report.yml) for reproducible defects.
- Use the [device report issue form](../.github/ISSUE_TEMPLATE/device-report.yml) for local preflight and gateway-suite observations. Use a fresh clone and inspect `ls -a .claude` before Claude Code tests.
- Do not post credentials, tokens, private keys, personal paths, IP addresses or unredacted logs.
- For vulnerabilities, do not open a public issue; follow [SECURITY.md](../SECURITY.md).

This pre-release is provided for evaluation. Review the limitations and validation evidence before use.
