# Security Policy

## Scope

This repository documents and provides read-only diagnostic tooling for an Android-based development environment involving Termux, a Linux userspace, Claude Code, a local model gateway, model providers, Git, and GitHub CLI.

The project does not operate the upstream services and cannot guarantee their security, availability, compatibility, quotas, or data-handling practices.

## Reporting a vulnerability

Please do not publish credentials, access tokens, private keys, personal data, or an exploitable vulnerability in a public issue.

Use GitHub's **Security** tab and private vulnerability reporting if it is enabled for this repository. If private reporting is unavailable, contact the repository owner through the contact options on the owner's GitHub profile and request a private reporting channel before sharing technical details.

Include:
- A concise description and potential impact.
- Affected file, script, workflow, or documented procedure.
- Reproduction steps that do not expose real credentials or private data.
- A suggested mitigation, if known.

Do not test against infrastructure or accounts that you do not own or have permission to assess.

## Supported versions

- `v0.1.0` pre-release — supported for issue intake and security reports during pre-release evaluation; experimental and not a stable release.
- `main` — supported development branch for current repository content.

## Secret-handling expectations

- Never commit API keys, gateway tokens, GitHub tokens, passwords, private keys, or populated environment files.
- Use clearly marked placeholders in examples.
- Keep local credential files outside version control and restrict their permissions.
- Rotate a credential immediately if it may have been disclosed.
- Do not paste secrets into issues, pull requests, screenshots, terminal transcripts, or support requests.
- Review staged changes before committing.

## Response

The repository owner is the final authority for triage, remediation, disclosure timing, and releases. No response-time or remediation-time guarantee is made.
