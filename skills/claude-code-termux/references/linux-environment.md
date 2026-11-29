# Linux environment: Kali NetHunter Rootless

Kali is optional. The supported workflow described here is Kali NetHunter Rootless running in a proot userspace on Android. It is not a separate Android kernel or a rooted Kali installation.

## Entering Kali

The owner enters the Kali environment using a personal `nh` alias. That alias is not guaranteed to exist on other installations.

The official [Kali NetHunter Rootless guide](https://www.kali.org/docs/nethunter/nethunter-rootless/) documents the `nethunter` command and says it may be abbreviated to `nh`. If neither command is available, consult the installation method used on your device; do not invent an entry command.

```bash
# [TERMUX]
type -a nh nethunter
command -v nh
command -v nethunter
```

Use the command actually present on your device to enter Kali. For example, where the official `nethunter` launcher is installed:

```bash
# [TERMUX]
nethunter
```

After entering Kali, confirm that the shell and home directory changed:

```bash
# [KALI LINUX]
printf 'HOME=%s\n' "$HOME"
id
uname -a
command -v git
command -v node
command -v npm
```

The owner-reported Kali home is `/home/kali`. The owner uses an `nh` alias, but the canonical launcher documented by Kali is `nethunter`.

**If the launcher is missing:** return to Termux and check the command discovery output above. Revisit the exact NetHunter installation method and current official documentation. Do not run an installer downloaded from an unofficial mirror or a pasted shell snippet from an untrusted source.

## Proot and Android host behavior

Inside proot, `uname` reports the Android host kernel. It does not mean that the Kali userspace is missing or that Kali has booted its own kernel.

Some Linux utilities expect kernel privileges or interfaces that an unrooted proot environment does not provide. On the owner's device, `ss` returned permission denied. Do not make `ss` a prerequisite for this project; use the project's own loopback checks and verification scripts instead.

## Tool versions are environment-specific

Owner-reported reference values:

| Tool | Termux | Kali proot |
|---|---:|---:|
| Node.js | v24.22.3 | v24.22.2 |
| npm | 12.2.3 | 12.2.0 |
| Git | 2.56.1 | 2.53.0 |
| GitHub CLI | 2.105.0 | 2.106.0 |
| Claude Code | Not installed/reported | 2.1.332 |

In the owner's Kali environment, Node.js was a standalone installation under `~/.local/bin`. Do not assume that Kali's system package manager installed it, or that these versions are current. A separate later reference covers Claude Code installation.

Check the executable actually selected by your shell:

```bash
# [KALI LINUX]
printf 'HOME=%s\n' "$HOME"
printf 'PATH=%s\n' "$PATH"
command -v node
command -v npm
command -v git
node --version
npm --version
git --version
```

**If Node.js or npm is not found:** inspect the active PATH and the installation method you used. Do not add guessed directories or download an arbitrary binary. Node.js publishes official downloads and release verification guidance at [nodejs.org](https://nodejs.org/en/download/).

## Filesystem and diagnostics differences

- The owner-reported Kali home is `/home/kali`; Termux home is separate.
- Termux's `/tmp` write restriction does not imply the same restriction inside Kali.
- Termux does not have `/etc/os-release`; Kali does. The Phase 2 scripts detect environments using their own checks.
- The owner observed `ss` permission denied in the proot environment. Avoid relying on it for service discovery.
- Do not interpret `uname` output inside proot as a Kali kernel version.

## Verify the project environment

From the repository root, run the Phase 2 read-only verification path:

```bash
# [KALI LINUX]
bash scripts/preflight.sh
bash scripts/verify-installation.sh
bash scripts/diagnose.sh
```

See [docs/verification.md](../../../docs/verification.md) for the script contract, gateway status interpretation, and known limitations. These checks do not guarantee that a provider is online or that any particular model is suitable for a coding task.
