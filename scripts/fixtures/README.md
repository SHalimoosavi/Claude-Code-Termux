# Environment detection fixtures

`os-release-kali` and `os-release-debian` are test-only `/etc/os-release` substitutes. The Termux-without-os-release case intentionally points `OS_RELEASE_FILE` at a nonexistent path while setting `TERMUX_VERSION`; no os-release file is supplied for that case.
