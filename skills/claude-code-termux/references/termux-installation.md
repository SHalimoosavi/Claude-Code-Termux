# Termux installation and base tools

This reference covers the Android-side Termux environment. It does not install Kali, Claude Code, or configure an API gateway.

## Install the app

Install Termux from [F-Droid](https://f-droid.org/packages/com.termux/) or use the official [Termux app installation instructions](https://github.com/termux/termux-app#installation). Install Termux add-ons from the same source as the main app. F-Droid and GitHub APKs are signed differently; mixing sources can prevent installation or updates.

**Google Play warning:** the official Termux Package Management page explicitly says: “Playstore builds are deprecated and no longer supported.” The official app README labels its Play Store distribution an experimental branch with missing functionality and bugs compared with the stable F-Droid build. For this guide, use F-Droid or the official GitHub release source; do not treat the Play Store build as the current stable/supported distribution. Sources: [Termux Package Management](https://github.com/termux/termux-packages/wiki/Package-Management) and [Termux app installation guidance](https://github.com/termux/termux-app#installation). If the official pages change, re-check their current status before relying on this statement.

The owner-verified device uses Termux 0.118.3 from F-Droid on Android 16 (API 36), aarch64. This is a device observation, not a required version.

**Common installation error — signature mismatch:** do not repeatedly reinstall APKs from different sources. First identify the source of the installed app and read the official [source-switching and backup notes](https://github.com/termux/termux-app#installation). Uninstalling Termux can remove its private home directory; back up important data before any source migration.

## Update package metadata and install base tools

Termux packages are managed with `pkg` (a wrapper around the package manager). The official Termux package repository provides `nodejs`, `nodejs-lts`, `npm`, and `git`.

**Important — choose only one Node.js package.** Termux's `nodejs` and `nodejs-lts` packages are mutually exclusive: installing either removes the other. The `npm` package depends on either `nodejs` or `nodejs-lts`. Do not install the alternate package merely to update Node.js; it can replace your working runtime.

Check the installed package before installing or changing anything:

```bash
# [TERMUX]
pkg list-installed | grep -E '^(nodejs|nodejs-lts|npm)/'
```

**Project reference configuration:** use Termux's `nodejs-lts` package (Node.js 24 line). This is the configuration **tested on the owner's device**: Termux `nodejs-lts` 24.22.3, with the project's documented checks and scripts exercised in that environment. This is a project-tested reference configuration, not a claim that Node.js officially recommends this package over another line.

The Termux `nodejs` package provides the Node.js 26 line. **As of 2026-11-29**, the [official Node.js release schedule](https://nodejs.org/en/about/previous-releases) lists 26.x as an LTS line; re-check that schedule because release status changes over time. Node.js 26.13.1 was briefly installed on the owner's device during package-switch testing, but this project was **NOT TESTED** on Node.js 26. Users who choose `nodejs` / Node.js 26 do so at their own risk; compatibility with this project's scripts and tools is **UNVERIFIED**.

If Node.js is already installed (`nodejs` or `nodejs-lts`), skip the Node.js installation step; do not switch a working installation just to match this guide. If neither is installed, install the project-tested reference package:

```bash
# [TERMUX]
pkg update
pkg install git
# Only if neither nodejs nor nodejs-lts is installed:
pkg install nodejs-lts
# Only if npm is not already installed:
pkg install npm
```

**Warning before switching:** installing `nodejs` when `nodejs-lts` is installed (or installing `nodejs-lts` when `nodejs` is installed) removes the other package. Review the package manager's proposed changes and cancel if you do not intend to replace your current runtime. Do not switch a working installation just to match this guide; keep it unless you have a specific reason to change it.

**Owner device observation (not a universal package guarantee):** the device had `nodejs-lts` 24.22.3 installed. Running `pkg install git nodejs` reported that `nodejs-lts` would be removed and replaced it with `nodejs` 26.13.1; running `pkg install nodejs-lts` later removed `nodejs` and restored 24.22.3. The device also reported that `npm` depends on `nodejs | nodejs-lts`.

This guide does not claim that Claude Code or another tool requires either Termux package or a particular Node.js major version. Any such compatibility requirement is **UNVERIFIED** here; consult that tool's current official requirements.

**If repository metadata or mirrors fail:** check connectivity and the official [Termux Package Management guide](https://github.com/termux/termux-packages/wiki/Package-Management). It documents `termux-change-repo` for selecting another mirror when the configured mirror is unavailable. Do not copy a mirror URL from an untrusted post.

## Verify

```bash
# [TERMUX]
printf 'HOME=%s\n' "$HOME"
printf 'PREFIX=%s\n' "$PREFIX"
printf 'TMPDIR=%s\n' "$TMPDIR"
node --version
npm --version
git --version
command -v node
command -v npm
command -v git
```

The owner-reported Termux home is `/data/data/com.termux/files/home`. On the owner's device the observed versions were Node.js v24.22.3 (when `nodejs-lts` was installed), npm 12.2.3, and Git 2.56.1. These are evidence values only; package repositories and installed versions change. Do not pin your setup to these exact versions.

## Termux filesystem differences

Termux does not use a conventional Linux filesystem layout. Its package prefix is exposed as `$PREFIX`; the documented default is under `/data/data/com.termux/files/usr`. Its temporary directory is available as `$PREFIX/tmp` and normally through `$TMPDIR`.

The owner observed permission denied when writing to `/tmp` in Termux. Use the environment-provided temporary directory:

```bash
# [TERMUX]
printf 'TMPDIR=%s\n' "$TMPDIR"
test -n "$TMPDIR" && test -d "$TMPDIR" && test -w "$TMPDIR"
# Alternative Termux temporary directory:
test -d "$PREFIX/tmp" && test -w "$PREFIX/tmp"
```

**If a program hard-codes `/tmp`:** configure its temporary directory to `$TMPDIR` where supported, or consult that program's documentation. Do not create or modify Android system directories to work around the issue.

## Storage and permissions

Termux home is app-private. If you need shared Android storage, read the official [Termux storage guidance](https://github.com/termux/termux-tools/blob/master/doc/termux.1.md.in) and understand the permissions before granting access. Keep repositories and executable project files inside Termux's private home rather than shared storage; see the official [Termux execution environment notes](https://github.com/termux/termux-packages/wiki/Termux-execution-environment). This project does not require shared storage for its normal repository workflow.

## Continue

- Optional Kali environment: [Linux environment notes](linux-environment.md).
- Phase 2 read-only checks: [Verification and test expectations](../../../docs/verification.md).
