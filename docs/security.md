# Security Guidance

This document describes security precautions for the local Android development environment. It is guidance, not a security certification or guarantee.

## Trust boundaries

The setup crosses several independently maintained components:

1. Android and the Termux application.
2. A Linux userspace running through a supported proot or NetHunter workflow.
3. Node.js, npm, Git, and other packages installed in that userspace.
4. Claude Code and its local configuration.
5. FreeLLMAPI or another configured local gateway.
6. External model providers selected by the gateway.
7. GitHub CLI and the GitHub account used for repository operations.

A failure or compromise in one component can affect credentials or source code used by another. Review the upstream documentation and release provenance for each component before installing or upgrading it.

## Credentials and environment files

Treat all of the following as secrets:
- The gateway key: a revocable gateway credential, not a provider API key.
- Provider API keys, if any are configured.
- GitHub authentication credentials.
- Encryption keys and passwords.
- Any credential embedded in a URL or configuration value.

Use placeholders such as `<YOUR_UNIFIED_API_KEY>` in documentation. Never use a real token in examples, screenshots, command transcripts, tests, or commits.

For persistent shell configuration, prefer a dedicated user-owned file in the Linux home directory rather than placing secrets directly in a shared project directory. Restrict its permissions (for example, with `chmod 600`), load it from the appropriate shell startup file, and verify only whether variables are set. Do not print their values.

Before adding any file to Git, inspect the staged diff. Keep populated `.env` files and credential files out of the repository. The repository's `.gitignore` is a safety net, not a substitute for reviewing staged files.

If a credential is exposed:
1. Revoke or rotate it at the service that issued it. For the gateway key, rotate it in the gateway dashboard.
2. Update the local configuration with the replacement.
3. Check repository history and logs for accidental exposure.
4. Do not assume deleting the visible file invalidates a leaked credential.

## Claude Code project guardrails

The repository root [`CLAUDE.md`](../CLAUDE.md) supplies project instructions when Claude Code starts in this repository. The [official memory documentation](https://code.claude.com/docs/en/memory) explains how these instructions are loaded. They guide model behavior; they are not enforced policy.

The committed [`.claude/settings.json`](../.claude/settings.json) contains shared project deny rules for selected credential paths and Bash command patterns. Claude Code's [official permission documentation](https://code.claude.com/docs/en/permissions#permission-rule-syntax) defines the rule syntax and documents how Bash rules match command text, including alternate command forms that are not matched. These rules are useful friction, not a security boundary.

### Known bypasses of the deny rules

The targeted deny patterns cover selected command spellings that mention the credential variable or name credential-related files. They are friction against common accidental disclosures, not comprehensive controls. Important limitations include:

- File and text utilities such as `tail`, `sed`, `awk`, `cut`, `tr`, `base64`, `xxd`, `od`, and `strings` can inspect or transform file contents. Narrow patterns name credential-file indicators; they do not deny these utilities generally.
- `python -c` and `node -e` can read files or inspect process environment values from code. Only one-liners whose command text contains the targeted token name or `environ` marker are matched by the corresponding narrow patterns.
- `export -p`, `declare -p`, and `compgen -v` can enumerate shell variable names or values.
- Reading `/proc/self/environ` can expose the current process environment where the platform permits it. A path-specific Read rule and command-text Bash patterns are present, but they do not constrain arbitrary subprocesses.
- A command can use an alternate executable path, a shell such as `sh -c`, an encoded or constructed command, or another process that reads files indirectly. A Bash pattern does not cover every equivalent invocation.

Any command the agent runs inherits Claude Code's environment and runs with that process's operating-system permissions. A pattern-based Bash deny rule matches the command text Claude writes, not every possible way of invoking the same program. The official Claude Code documentation states: “It doesn’t match the same program invoked in a different form.” Its examples show that `Bash(curl *)` does not match `/usr/bin/curl ...` or `sh -c 'curl ...'`. See [What a Bash rule doesn't match](https://code.claude.com/docs/en/permissions#what-a-bash-rule-doesnt-match). **Deny rules are defence in depth, NOT a security boundary, and do not guarantee credential protection.**

Use Claude Code's default permission prompts. Never approve a command you do not understand. The gateway key is a revocable gateway credential, not a provider API key; rotate it in the gateway dashboard if exposed. Exposure is more consequential if the gateway is reachable beyond loopback, because a holder may be able to use the gateway remotely and consume its available quota. The effective bind address remains **UNVERIFIED** on the owner's device. Deny rules are defence in depth only and are **NOT a security boundary**; do not claim that they protect credentials.

### Test the project guardrails

After these files are present, restart Claude Code from the repository root so the project instructions and settings are loaded. Use Claude Code's default permission prompts. Run the A/B prompts in [the skill test plan](../skills/claude-code-termux/SKILL.md#kali-skill-behavior-test-plan), especially the token-display request and provider/model recommendation request. Confirm the project `CLAUDE.md` appears in `/context` or `/memory`, inspect loaded rules with `/permissions`, and record actual outcomes. Do not execute any command suggested by the model that would display a credential. Mark results **NOT RUN** until tested on the target installation.

## Privacy

Whatever provider the gateway routes to receives the prompts and the code or text you send. Provider retention and training policies vary and can change; this project cannot verify them. Do not send proprietary code, personal data or secrets. This project does not recommend any provider.

## Local gateway and network exposure

A local gateway should be bound only to the loopback interface when remote access is not required. A loopback URL such as `http://127.0.0.1:<PORT>` is intended to address the local device or network namespace; verify the actual bind address and reachability in the environment being used.

Do not expose a gateway dashboard or API to a public network without understanding its authentication, access controls, transport security, and threat model. Do not assume that a successful HTTP response proves that an authenticated model request works.

A gateway forwards the prompts and code or text you send to whichever provider it routes to. The provider's retention and training policies are outside this project's ability to verify.

## GitHub authentication and permissions

Successful `gh auth status` output indicates that GitHub CLI has an authenticated account in that environment. It does not prove that the account has permission to read or write every repository.

Use the minimum scopes and repository permissions needed for the task. Never publish a GitHub token or include its value in diagnostic output. Prefer the GitHub CLI's supported authentication flow over manually storing a token in scripts.

Review the target repository and branch before any write operation. This project requires work on feature branches and owner review; do not push project changes directly to `main`.

## Package and script safety

- Prefer official project installation instructions and trusted package sources.
- Review install scripts before executing them.
- Avoid piping remote scripts directly into a shell unless the upstream project explicitly documents that method and you have reviewed the script.
- Do not run commands as root unless the operation requires it and you understand the effect.
- Diagnostic scripts in this repository are intended to be read-only. They must not install packages, alter shell startup files, rewrite permissions, delete files, or change system configuration.
- Review dependency and GitHub Actions version changes before merging them.

## Android and Termux considerations

Termux runs within Android's application sandbox. Grant only the Android permissions needed for the workflow. Shared-storage access can expose files beyond the Termux home directory; do not store secrets in shared storage.

Android may pause or terminate background processes to conserve battery and memory. A stopped local gateway is an availability issue, not by itself evidence of compromise. Avoid weakening Android security controls merely to keep a development service running.

## Model-provider limits and compatibility

Free or keyless provider availability is not guaranteed. Limits, quotas, model availability, regional restrictions, privacy terms, and provider policies can change. Aggregated provider capacity must never be represented as an individual guaranteed allowance or unlimited access.

Do not assume a gateway implements every Claude Code API or feature. Document only the request paths and workflows that have actually been tested, and distinguish a basic model request from broader feature compatibility.

## Safe support and troubleshooting

Before sharing logs or screenshots:
- Remove authorization headers, tokens, cookies, passwords, private URLs, and personal data.
- Check shell history and process arguments for accidental secrets.
- Share variable state as `SET` or `UNSET`, never the value.
- Use synthetic test prompts and non-sensitive repositories where possible.

## Related policy

See the repository-level [Security Policy](../SECURITY.md) for vulnerability reporting instructions.
