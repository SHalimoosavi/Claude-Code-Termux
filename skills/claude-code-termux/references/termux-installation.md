# Termux installation and base tools

This reference covers the Android-side Termux environment. It does not install Kali, Claude Code, or configure an API gateway.

## Install the app

Install Termux from [F-Droid](https://f-droid.org/packages/com.termux/) or use the official [Termux app installation instructions](https://github.com/termux/termux-app#installation). Install Termux add-ons from the same source as the main app. F-Droid and GitHub APKs are signed differently; mixing sources can prevent installation or updates.

**Google Play warning:** the official Termux Package Management page explicitly says: “Playstore builds are deprecated and no longer supported.” The official app README labels its Play Store distribution an experimental branch with missing functionality and bugs compared with the stable F-Droid build. For this guide, use F-Droid or the official GitHub release source; do not treat the Play Store build as the current stable/supported distribution. Sources: [Termux Package Management](https://github.com/termux/termux-packages/wiki/Package-Management) and [Termux app installation guidance](https://github.com/termux/termux-app#installation). If the official pages change, re-check their current status before relying on this statement.

The owner-verified device uses Termux 0.118.3 from F-Droid on Android 16 (API 36), aarch64. This is a device observation, not a required version.

**Common installation error — signature mismatch:** do not repeatedly reinstall APKs from different sources. First identify the source of the installed app and read the official [source-switching and backup notes](https://github.com/termux/termux-app#installation). Uninstalling Termux can remove its private home directory; back up important data before any source migration.

## Update package metadata and install base tools

Termux packages are managed with `pkg` (a wrapper around the package manager). The official Termux package repository maintains the `nodejs`, `npm`, and `git` packages. Install npm explicitly rather than assuming it is bundled with every Node.js package revision.

```bash
# [TERMUX]
pkg update
pkg install git nodejs npm
```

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

The owner-reported Termux home is `/data/data/com.termux/files/home`. On the owner's device the observed versions were Node.js v24.22.3, npm 12.2.3, and Git 2.56.1. These are evidence values only; package repositories and installed versions change. Do not pin your setup to these exact versions.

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
