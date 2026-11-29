# Troubleshooting

This page is limited to owner-reported evidence and behavior documented in this repository. A symptom is not proof of one root cause.

| Symptom | Evidence-based cause or interpretation | Check | Safe next step |
|---|---|---|---|
| gh, claude, node, or npm is not found | Executable may not be on active PATH. Owner has tools under ~/.local/bin in Kali. | [KALI LINUX] printf '%s\n' "$PATH"; command -v gh claude node npm; ls -la "$HOME/.local/bin" | If expected executable exists there, add that directory to PATH for the current shell. Persist only after confirming the shell startup file. Do not guess paths. |
| Node.js/npm version changed after package install | Termux nodejs and nodejs-lts are mutually exclusive; installing one replaces the other. Pinned FreeLLMAPI declares Node.js >=20.18.0 and <25.0.0. | [TERMUX] pkg list-installed \| grep -E '^(nodejs|nodejs-lts|npm)/'; node --version | Keep a working package unless switching is intentional. Review package-manager removals before confirming. Owner-tested Termux used nodejs-lts; other versions are not thereby tested. |
| Permission denied writing to /tmp | Owner observed no write access to Termux /tmp. | [TERMUX] printf 'TMPDIR=%s\n' "$TMPDIR"; test -d "$TMPDIR" && test -w "$TMPDIR"; test -d "$PREFIX/tmp" && test -w "$PREFIX/tmp" | Use $TMPDIR or $PREFIX/tmp where the application supports a configurable temp path. Do not alter Android system directories. |
| /etc/os-release is missing | Owner confirmed Termux has no /etc/os-release; Phase 2 scripts account for this. | [TERMUX] test -e /etc/os-release; printf 'exit=%s\n' "$?" | Expected in observed Termux environment. Use project checks; do not create a fake system file. |
| nh or nethunter is not found | Launcher availability differs by installation; owner's device has both executable files. | [TERMUX] type -a nh nethunter | Use whichever exists. If neither exists, consult official Kali NetHunter Rootless instructions; do not run an unofficial installer snippet. |
| ss returns permission denied in Kali | Owner observed restricted ss behavior inside Kali proot under Termux. | [KALI LINUX] command -v ss; ss -ltn | Do not treat this as proof gateway is stopped. Use project loopback checks and scripts. |
| Required environment variable is missing | Scripts/client use ANTHROPIC_BASE_URL and ANTHROPIC_AUTH_TOKEN; ANTHROPIC_MODEL is optional. | [CLAUDE CODE] Check only SET/UNSET: [ -n "$ANTHROPIC_BASE_URL" ] && echo SET || echo UNSET. Repeat for token and model. | Load intended private environment file. Never echo or paste token values. See [persistent configuration](persistent-configuration.md). |
| Gateway connection refused/no response | Gateway may not be running, may have exited, or may not be reachable from client's environment. Connection refusal is a transport failure in verification.md. | [KALI LINUX] Check terminal where gateway was started and confirm expected client URL/environment. | Start/restart only through gateway's documented procedure after checking output. Effective listener address remains **UNVERIFIED** pending owner testing. For loopback-only guidance, see [FreeLLMAPI gateway setup](freellmapi-setup.md); do not infer the listener address from a client URL. |
| HTTP 200 from Messages | Structurally valid successful Messages response is script PASS condition. | [CLAUDE CODE] Run project verification checks and inspect status summary, not secret-bearing headers. | PASS applies only to that request. It does not prove model suitability or full Claude Code feature compatibility. |
| HTTP 401 | Owner observed 401 with wrong token; verification docs classify 401/403 as credential rejection. | [CLAUDE CODE] Confirm token variable is SET. [WEB DASHBOARD] Confirm the unified key is current without exposing it. | Correct private configuration or rotate gateway key using documented dashboard workflow; rerun read-only checks. |
| HTTP 404 | Owner observed 404 for unknown model; verification docs also allow model-not-found or route-unavailable. | [CLAUDE CODE] Check configured model value without printing credentials; [WEB DASHBOARD] compare with gateway route setup. | Correct ID/route only after confirming it in dashboard. Catalogue availability is not a success guarantee. |
| HTTP 429 | Owner observed 429; verification docs classify it as reachable but rate-limited (WARN). | [CLAUDE CODE] Record status and consult gateway/provider retry guidance. | Wait and retry only as permitted. Do not flood endpoint to bypass limits. |
| HTTP 502 | Owner observed 502; verification docs classify 5xx as gateway/provider error (FAIL). | [CLAUDE CODE] Check gateway process output and upstream status without exposing provider keys. | Treat as gateway/provider failure, not proof local CLI is broken. Follow gateway's documented recovery process. |
| Request times out | Owner observed timeout; verification docs classify transport timeouts as FAIL. | [CLAUDE CODE] Rerun bounded verification check and check whether gateway process is present. | Check local process health and reachability. Do not disable timeouts or flood endpoint. |
| /v1/models is empty or cannot be parsed | Verification docs identify empty lists and unrecognized/invalid JSON as WARN. | [CLAUDE CODE] Use script summary; do not paste raw authenticated response bodies. | Review gateway build and request headers. See [catalogue behavior](../../../docs/verification.md#model-catalogue-get-v1models). |
| Catalogue is Anthropic-shaped and has no available field | On one owner-observed FreeLLMAPI build, anthropic-version changed response shape. Anthropic-shaped list has IDs/metadata but no availability flag. | [CLAUDE CODE] Check script INFO/WARN summary and header behavior in verification.md. | Do not infer availability from that shape. Project catalogue GET omits the header for observed build; other builds may differ. |
| Catalogue says available but request fails | Owner observed 404, 429, and 502 outcomes for entries marked available. | [CLAUDE CODE] Run Messages request check for configured ID. | Runtime request is authoritative for that test. Available is not a guarantee; PASS is not a coding suitability rating. |
| gh auth status reports a problem | CLI may not be logged in for that host/account or credential may need refresh. | [TERMUX] or [KALI LINUX] gh auth status | Complete gh auth login or gh auth refresh using [GitHub CLI setup](github-cli-setup.md). Never use gh auth token or --show-token. |
| gh auth status succeeds but repository access is denied | Authentication identifies account; it does not grant repository permissions. | [TERMUX] or [KALI LINUX] gh repo view OWNER/REPO --json viewerPermission | Check account role, fine-grained token repository selection, SSO, and repository rules. Ask administrator for specific permission required. |
| HTTPS git push prompts for credentials or fails | Git may not use gh credential helper, remote may be SSH, or account may lack write access. | [TERMUX] or [KALI LINUX] gh auth status; git remote -v | For HTTPS remote, run gh auth setup-git. Do not put token in remote URL. Confirm write access before an explicit, non-forced user push. |
| GitHub HTTPS credential helper needs inspection | The owner requested a configuration check; device behavior is **UNTESTED**. | [TERMUX] or [KALI LINUX] `git config --show-origin --get-all credential.https://github.com.helper` | Inspect the configured helper entry only. A public-repository `git ls-remote` result does not prove credentials were used. See [GitHub CLI setup](github-cli-setup.md). |
| Termux reports APK signature mismatch | Termux F-Droid and GitHub builds use different signing keys; mixing sources can block updates. | [TERMUX] Check installed app source and APK source. | Follow [official Termux installation/source-switching guidance](https://github.com/termux/termux-app#installation). Back up important data before considering uninstall/reinstall; uninstalling can remove private home data. |

## Verification scripts

Do not duplicate script behavior or detailed status mappings here. From repository root:

~~~bash
# [TERMUX] or [KALI LINUX]
bash scripts/preflight.sh
bash scripts/verify-installation.sh
bash scripts/diagnose.sh
bash scripts/test-gateway.sh
~~~

See [docs/verification.md](../../../docs/verification.md) for status codes, catalogue parsing, safe output behavior, and regression coverage. These commands are examples for the owner; they were **NOT RUN** by the maintainer for this documentation change.

## Recovery safety

Do not delete configuration, credential files, database files, package directories, or repositories as a first-line repair. Any deletion/reset is a data-loss operation: identify the exact target, make and verify a backup, explain impact, and obtain explicit owner confirmation before proceeding. No deletion command is provided here.
