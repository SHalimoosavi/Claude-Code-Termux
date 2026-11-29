# Frequently asked questions

### What is this project?
A set of Termux/Kali setup references, a Claude Code skill, and diagnostic scripts for a local gateway workflow.

### Do I need Kali?
No. Kali NetHunter Rootless under proot is optional. Termux is the Android shell environment.

### Are Termux and Kali the same environment?
No. They have separate homes, package installations, environment variables, and GitHub CLI authentication state. Kali proot shares the Android host kernel.

### Does GitHub CLI authentication mean I can push to any repository?
No. Authentication identifies the account. Repository access depends on account role, token permissions, organization policy, and repository rules.

### Does gh auth setup-git push my code?
No. It configures Git to use GitHub CLI as an HTTPS credential helper. A push occurs only when the user explicitly runs a Git push command.

### Where is the GitHub CLI token stored?
Preferably in a supported system credential store. If none is available, GitHub CLI may fall back to plaintext hosts.yml in its configuration directory, normally $HOME/.config/gh/hosts.yml. Treat it as a secret.

### Can I paste gh auth status output into a support request?
Only after checking it for sensitive data. Never run gh auth token or use --show-token, and never paste a token or one-time device code.

### Does an available catalogue entry guarantee a successful request?
No. Owner observed runtime statuses including 401, 404, 429, 502, and timeouts. Catalogue availability is not a runtime guarantee.

### Does PASS mean the entry is suitable for coding?
No. PASS means the tested request returned the expected structural response. It does not assess coding quality or suitability. Some catalogue entries may be safety/guard classifiers.

### Why can /v1/models look different?
On one owner-observed FreeLLMAPI build, response shape depended on whether anthropic-version was present. Other builds may differ. See [verification.md](verification.md).

### Is the gateway guaranteed to be loopback-only?
No. Effective bind address on owner's device remains **UNVERIFIED** until owner completes device test. A client URL does not prove the server listener address.

### Does every Claude Code feature work through the gateway?
**UNTESTED.** Owner's basic connection worked, but broader feature compatibility has not been established.

### Is free, unlimited, or guaranteed capacity promised?
No. Availability, quotas, rate limits, and provider policies can change. This project makes no promise of free, unlimited, or guaranteed capacity.

### Is this project affiliated with Anthropic?
No. This independent project is not affiliated with, endorsed by, or sponsored by Anthropic.
