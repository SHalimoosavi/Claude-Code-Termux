# Changelog

All notable changes to this project are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). There are no published releases yet; all merged work is listed under **Unreleased**. No version numbers or release dates are assigned.

## [Unreleased]

- Release preparation: drafted v0.1.0 pre-release documentation, issue forms and support-policy updates; no release or tag created.

- Recorded the owner-reported HTTP/2 200 availability check for the project website and troubleshooting page; no UNTESTED or UNVERIFIED validation status was changed.

- Added targeted Claude Code credential-disclosure deny patterns and a standard-library settings-policy regression check with negative fixtures; clarified gateway-key and deny-rule limitations.

- Corrected Phase 6e inference wording and recorded owner-provided Phase 6f consent-boundary observations and 15 Termux gateway repeats at `eb684e7` (51 PASS, 0 FAIL each); the earlier intermittent failure remains unexplained.

- Recorded owner-provided ShellCheck 0.11.0 results and clarified the official Termux/Claude Code platform position.

### Merged pull requests

- **PR #1 — Phase 1: security foundation and verified environment evidence:** added secret/artifact ignore rules, the repository security policy, and security guidance for credentials, trust boundaries, network exposure, and safe diagnostics.
- **PR #2 — Phase 2: Termux/Kali diagnostics, gateway status checks and consolidated CI:** added environment preflight, gateway verification and diagnostics, shared gateway helpers, synthetic fixtures and regression tests, verification/status documentation, and the shell/Python quality workflow.
- **PR #3 — Phase 3a: Termux and Kali installation documentation:** added the installation overview and Termux/Kali environment references.
- **PR #4 — Phase 3b: document gateway setup and credential safety:** documented the pinned FreeLLMAPI setup, Claude Code gateway configuration, persistent credential handling, and provider-neutral dashboard configuration.
- **PR #5 — Phase 3b follow-up: document how to restrict the FreeLLMAPI bind with `HOST=127.0.0.1` (effective bind on the owner's device UNVERIFIED):** documented the upstream bind defaults, IPv4 fallback conditions, and the procedure for explicitly restricting the bind with `HOST=127.0.0.1`; the effective bind on the owner's device remains UNVERIFIED.
- **PR #6 — Phase 3c: GitHub CLI and troubleshooting documentation:** added architecture and FAQ documentation, GitHub CLI setup guidance, and evidence-based troubleshooting.
- **PR #7 — Phase 4: add Termux environment support skill:** added the `claude-code-termux` skill and its consent, credential-safety, verification, and workflow guidance.
- **PR #8 — Phase 4b: refine Termux/Kali detection and consent guidance:** refined when the skill checks Termux-side launchers, clarified Kali/proot behavior, and strengthened gateway request consent and permission-mode guidance.
- **PR #9 — Phase 2B: add visual assets and SVG CI lint:** added light/dark animated and static SVG diagrams, the SVG policy linter and negative fixtures, and CI asset/XML checks.
- **PR #10 — Phase 5a: rewrite README and add MIT license:** replaced the initial README with the phone-first project overview, setup and verification guidance, limitations, and owner checklist; added the MIT license.
- **PR #11 — Phase 6a: add owner device validation protocol:** added the Termux/Kali owner-run validation procedure and evidence log, and linked it from the README. Device checks remain owner-run; the document does not claim they passed.
- **PR #12 — Fix interactive-shell exits in device validation blocks:** isolated pasted validation blocks in child Bash processes and guarded the foreground-server setup so failure handling does not close the interactive shell; retained the foreground server, Ctrl+C stop, and empty-directory-only cleanup.
- **PR #14 — Phase 6b: record owner device validation results:** recorded owner-provided Kali and Termux validation results for baseline commit `584c93c`; these are not CI or independent verification.
