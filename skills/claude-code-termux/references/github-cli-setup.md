# GitHub CLI setup: Termux and Kali

GitHub CLI (gh) provides authenticated GitHub operations. Git performs local version control; gh authenticates to GitHub and can configure Git to obtain HTTPS credentials through its credential helper.

Owner-reported: gh 2.105.0 in Termux and 2.106.0 in Kali proot, authenticated in both. These are observations, not requirements.

## Install and verify

### [TERMUX]

The GitHub CLI maintainers list Android/Termux as a community-supported installation maintained by the Termux community:

~~~bash
# [TERMUX]
pkg install gh
gh --version
~~~

This is not a GitHub-maintained Android binary. Source: [official gh Linux installation instructions](https://github.com/cli/cli/blob/trunk/docs/install_linux.md#android).

### [KALI LINUX]

Kali here is a proot Linux userspace under Termux. Use the current Debian instructions in the [official GitHub CLI Linux installation guide](https://github.com/cli/cli/blob/trunk/docs/install_linux.md#debian). It provides the official apt repository, signing key, and install/upgrade procedure. Review current key fingerprints and instructions before adding the repository; do not disable signature verification.

~~~bash
# [KALI LINUX]
gh --version
command -v gh
~~~

If gh is already installed, do not reinstall merely to match the owner's observed version.

## Authenticate in each environment

Termux and Kali have separate home directories and local gh configuration. Authenticate in each environment that needs GitHub access.

~~~bash
# [TERMUX] or [KALI LINUX]
gh auth login --hostname github.com --git-protocol https --web
~~~

Follow the browser/device authorization instructions shown by the CLI: open the displayed GitHub device-activation page, enter the one-time code shown in the terminal, and approve GitHub CLI. If the browser does not open automatically, open the displayed URL yourself. Do not share the one-time code.

The default login method is browser-based. GitHub CLI prefers a supported system credential store; if no usable credential store is found, it falls back to a plaintext file. Sources: [gh auth login](https://cli.github.com/manual/gh_auth_login), [gh auth](https://cli.github.com/manual/gh_auth).

### Scopes and permissions are not interchangeable

Request only the scopes needed for your own operations. The gh auth login --scopes option adds scopes beyond the CLI defaults; add one only when a specific operation reports that it is required. Do not copy another user's scope list as a universal requirement.

The owner observed scopes gist, read:org, repo, and workflow. This is owner-specific evidence, not a required scope set for this guide.

Authentication identifies the account. It does not grant access to a repository. Access also depends on the account's repository role, token scope or fine-grained repository selection, organization SSO, and repository rules. A broad token scope cannot substitute for missing repository permission.

## Check authentication without exposing credentials

~~~bash
# [TERMUX] or [KALI LINUX]
gh auth status
~~~

This reports the active account and authentication status. Never run or share token-revealing commands such as gh auth token or gh auth status --show-token. Do not paste terminal output into chat, issues, screenshots, or support requests until checking for tokens, one-time codes, and private repository details.

### Credential storage location

GitHub CLI uses a supported system credential store when available. If no usable store exists, it falls back to plaintext storage in its configuration file. The default configuration directory is normally $HOME/.config/gh, and the fallback host file is normally:

~~~text
$HOME/.config/gh/hosts.yml
~~~

If GH_CONFIG_DIR is set, the directory differs. Use gh auth status to identify the active storage location; do not open or print the credential file to diagnose authentication. Treat it and backups as secrets. Termux and Kali have different $HOME values.

Sources: [gh auth login](https://cli.github.com/manual/gh_auth_login), [gh environment](https://cli.github.com/manual/gh_help_environment).

## Configure HTTPS Git authentication

~~~bash
# [TERMUX] or [KALI LINUX]
gh auth setup-git
git remote -v
~~~

gh auth setup-git configures Git to use GitHub CLI as a credential helper for authenticated hosts. It does not clone, branch, commit, or push. Check that the remote is HTTPS; setup-git does not convert an SSH remote. Source: [gh auth setup-git](https://cli.github.com/manual/gh_auth_setup-git).

## Discover a repository and inspect permissions

~~~bash
# [TERMUX] or [KALI LINUX]
gh repo view OWNER/REPOSITORY
gh repo view OWNER/REPOSITORY --json nameWithOwner,defaultBranchRef,viewerPermission
~~~

Replace OWNER/REPOSITORY with the intended repository. viewerPermission reports the authenticated user's repository role. See [gh repo view](https://cli.github.com/manual/gh_repo_view).

A successful gh auth status proves authentication only. It does not prove read/write access to a repository. Check viewerPermission, fine-grained token repository selection, SSO, and branch/repository rules. A read-only role cannot push.

## Clone, branch, commit, and push

~~~bash
# [TERMUX] or [KALI LINUX]
gh repo clone OWNER/REPOSITORY
cd REPOSITORY
git status --short --branch
git remote -v
~~~

The clone command is documented at [gh repo clone](https://cli.github.com/manual/gh_repo_clone).

Create a feature branch before editing:

~~~bash
git switch -c my-feature-branch
git branch --show-current
~~~

See [git switch](https://git-scm.com/docs/git-switch).

Review changes, stage only intended paths, inspect the staged diff, then commit:

~~~bash
git status --short
git add path/to/intended-file
git diff --cached
git commit -m "Describe the change"
git status --short --branch
~~~

See [git commit](https://git-scm.com/docs/git-commit).

A commit is local. **Pushing is a separate, explicit user action.** Nothing in this project automatically pushes changes. Only after reviewing the branch, staged content, remote, and destination should the user choose to run:

~~~bash
git push -u origin "$(git branch --show-current)"
~~~

See [git push](https://git-scm.com/docs/git-push).

Do not push directly to main. Follow the repository's feature-branch and review process. A successful push does not mean a pull request has been merged.

## Troubleshoot authentication safely

- If gh auth status fails, read its host/account diagnostic without requesting token display.
- If the credential expired or an operation needs an additional scope, use gh auth refresh and add only the specific scope required. See [gh auth refresh](https://cli.github.com/manual/gh_auth_refresh).
- If HTTPS Git prompts for credentials after setup, check that the remote is HTTPS and rerun gh auth setup-git. Never put a token in a remote URL.
- If authenticated but denied access, check viewerPermission, repository selection for fine-grained tokens, SSO, and repository rules. Ask an administrator for the specific permission needed; do not request broad scopes as a workaround.
- If a credential may have leaked, revoke it at its issuer. Deleting a local file alone does not invalidate a leaked credential.

## Log out and revoke

~~~bash
gh auth logout --hostname github.com
~~~

The current GitHub CLI manual says logout revokes the selected GitHub CLI OAuth token and removes its saved local authentication. A separately created personal access token or another token type may need revocation in GitHub token settings. For suspected compromise, revoke the relevant credential at its issuer and authenticate again with minimum required access.

Official references: [gh auth logout](https://cli.github.com/manual/gh_auth_logout), [review authorized OAuth apps](https://docs.github.com/en/apps/oauth-apps/using-oauth-apps/reviewing-your-authorized-oauth-apps), [manage personal access tokens](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens).

Logging out does not delete repositories or local Git commits. Do not delete the gh configuration directory manually as a first-line repair.

## Owner verification status

Owner-reported: gh 2.105.0 in Termux and 2.106.0 in Kali; authenticated in both; gh auth setup-git used for HTTPS Git. These are owner observations, not maintainer-run tests.

**NOT RUN:** installation, browser/device login, credential-store inspection, clone, branch, commit, push, permission checks, and logout were not executed for this documentation change.
