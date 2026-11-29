# Installation overview

This project targets a shell environment on Android through Termux, with an optional Kali NetHunter Rootless environment. These are separate environments with separate home directories, package databases, and tool versions.

> **Scope:** This guide prepares the shell environments only. Claude Code, FreeLLMAPI, provider settings, GitHub CLI authentication, and troubleshooting are covered by separate references in later Phase 3 pull requests.

## Before you begin

- Android device with a supported Termux installation. The owner-verified reference device is Android 16 (API 36), aarch64, using Termux 0.118.3 from F-Droid. These are observations, not minimum requirements.
- Network access and enough free storage for packages and optional Kali rootfs.
- A terminal session in the environment you intend to use. Commands are not interchangeable between Termux and Kali.

## 1. Install Termux

Use the [Termux F-Droid listing](https://f-droid.org/packages/com.termux/) or follow the official [Termux installation guidance](https://github.com/termux/termux-app#installation). Keep Termux and its add-ons from the same distribution source: F-Droid and GitHub builds use different signing keys and must not be mixed.

After opening Termux, continue with [Termux installation and base tools](../skills/claude-code-termux/references/termux-installation.md).

**If installation or package updates fail:** check the source/signature of any existing Termux app before changing sources. Do not uninstall an existing Termux installation as a casual repair; its app-private data can be lost. See the official [Termux app installation notes](https://github.com/termux/termux-app#installation).

## 2. Optional: use Kali NetHunter Rootless

Kali is optional. The owner uses Kali NetHunter Rootless through proot and enters it with a personal `nh` alias. **Do not assume that alias exists on another device.**

Read [Linux and Kali environment notes](../skills/claude-code-termux/references/linux-environment.md) before using Kali. For installation, use the current official [Kali NetHunter Rootless guide](https://www.kali.org/docs/nethunter/nethunter-rootless/). Its installation process can download and execute an installer; review the current official instructions and the installer source before choosing to proceed. This project does not provide a copied or unreviewed remote installer command.

**If you already have Kali installed:** discover the command your setup provides instead of assuming `nh`:

```bash
# [TERMUX]
type -a nh nethunter
command -v nh
command -v nethunter
```

The official NetHunter guide documents `nethunter` and notes that `nh` may be used as its abbreviation. Your shell may instead provide a personal alias or wrapper.

## 3. Verify the environment

Run the read-only checks in the environment you plan to use. They report paths and versions; versions vary by environment and repository state.

```bash
# [TERMUX]
printf 'HOME=%s\nPREFIX=%s\nTMPDIR=%s\n' "$HOME" "$PREFIX" "$TMPDIR"
uname -m
node --version
npm --version
git --version
```

```bash
# [KALI LINUX]
printf 'HOME=%s\n' "$HOME"
uname -m
command -v node
command -v npm
command -v git
node --version
npm --version
git --version
```

The owner-reported reference homes are `/data/data/com.termux/files/home` in Termux and `/home/kali` in Kali. On the owner's device, Node.js/npm/Git versions differ between the two environments; do not treat those version strings as requirements.

## 4. Run the project verification path

From a clone of this repository, use the Phase 2 checks rather than relying on version strings alone:

```bash
# [TERMUX] or [KALI LINUX] — run in the repository root
bash scripts/preflight.sh
bash scripts/verify-installation.sh
bash scripts/diagnose.sh
```

See [Verification and test expectations](verification.md) for what these checks do and do not prove. A successful local check is not a guarantee of provider capacity, service availability, or compatibility with every model or workload.

## Notes and limitations

- Termux and Kali are distinct environments. Installing a tool in one does not install it in the other.
- Kali running under proot shares the Android host kernel; `uname` does not identify a separate Kali kernel.
- Termux does not provide the conventional Linux `/etc/os-release` file. Do not use its absence as an installation failure.
- On the owner's Termux device, writing to `/tmp` failed with permission denied. Use `$TMPDIR` or `$PREFIX/tmp` for temporary files.
- Network, package mirror, regional, provider, and terms-of-service restrictions may affect availability. No free, unlimited, or guaranteed capacity is promised.
