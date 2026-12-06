# Contributing

Thanks for helping improve Claude Code Termux. Small, evidence-backed contributions are welcome.

## What is welcome

- Documentation corrections and clearer instructions.
- Real validation evidence from other Android devices, Termux installations, and Kali proot environments.
- Reproducible bug reports.
- Focused improvements to existing diagnostic and verification scripts.

Please keep changes relevant to this repository's documented scope.

## Report a bug

Use the repository's [bug report issue form](.github/ISSUE_TEMPLATE/bug-report.yml). For device observations, use the [device report issue form](.github/ISSUE_TEMPLATE/device-report.yml). These are GitHub issue forms using the [documented YAML syntax](https://docs.github.com/en/communities/using-templates-to-encourage-useful-issues-and-pull-requests/syntax-for-issue-forms); blank issues are disabled. The forms request:

- The environment: Android/device details where relevant, Termux or Kali, and architecture.
- Relevant tool versions (for example Bash, Python, Git, curl, Node.js, and Claude Code).
- The exact steps to reproduce and the observed result.
- Relevant script output and exit status, reviewed and redacted before posting.
- The expected result and the actual result.

Do not paste raw environment dumps or unreviewed logs. Report credential state only as `SET` or `UNSET`. Redact IP addresses, usernames, personal paths, tokens, provider keys, session identifiers, and other private information.

For security vulnerabilities or suspected credential exposure, follow [SECURITY.md](SECURITY.md). **Never report vulnerabilities, credentials, or exploitable details in public issues.**

## Pull request checklist

Before requesting review:

- [ ] Keep the change small and focused; explain the problem and the reason for the change.
- [ ] Confirm CI is green. The repository workflow checks Bash syntax, ShellCheck, Python compilation, the gateway regression suite, and SVG/XML asset policy.
- [ ] Include no secrets, populated environment files, private keys, tokens, or personal data.
- [ ] Label every pasted command block with its execution context: `[TERMUX]`, `[KALI LINUX]`, `[CLAUDE CODE]`, or `[WEB DASHBOARD]`.
- [ ] Back factual claims with reproducible evidence, or mark them `UNVERIFIED` / `UNTESTED`.
- [ ] Never fabricate test results, device observations, screenshots, or CI status.
- [ ] Review the complete diff and confirm every relative documentation link resolves.

For Claude Code skill or prompt tests, use a fresh clone and run `ls -a .claude` from the repository root before launching Claude Code. Stray project skills under `.claude/skills/` can change skill loading and test results; see Anthropic's [official skills documentation](https://code.claude.com/docs/en/skills).

See the [contribution guide](docs/contribution-guide.md) for repository conventions, local checks, asset rules, and evidence requirements.

Community project, not affiliated with Anthropic.
