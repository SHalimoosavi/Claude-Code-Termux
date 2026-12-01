# FreeLLMAPI gateway setup

FreeLLMAPI is a third-party npm project maintained outside this repository. The pinned revision below was reviewed for this guide by reading its source only. This project has **NOT audited FreeLLMAPI's dependencies**. Source review is not a security audit or endorsement. Before installing, independently review the upstream source, package manifests, lockfile, dependencies and lifecycle/install scripts.

This guide documents the upstream FreeLLMAPI source pinned by the project owner:

- Repository: [tashfeenahmed/freellmapi](https://github.com/tashfeenahmed/freellmapi)
- Reviewed revision: [6e48fe981ad088f80ae5c6597f8bdf99c234b3f5](https://github.com/tashfeenahmed/freellmapi/tree/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5)

Use this exact revision when reproducing the steps. Do not install from a moving branch or a different, unreviewed revision.

## Install and start the local development build

The upstream [Local development section](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/install/01-install.md#L85-L113) describes Node.js, npm, dependency installation, encryption setup, and `npm run dev`. The pinned root `package.json` declares this exact engine range:

```json
"engines": {
  "node": ">=20.18.0 <25.0.0",
  "npm": ">=10.0.0"
}
```

That upper bound matters. On the owner's Termux setup, the `nodejs` package provides Node.js 26, which is **outside** this pinned FreeLLMAPI revision's declared range. The owner's tested `nodejs-lts` Node.js 24 line is **inside** the declared range. These are owner-device observations, not a claim that every Termux installation has the same package versions. Check your installed Node.js version against the manifest before installing dependencies. Source: [pinned root package.json](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/package.json).

**Security and revision gate:** do not run FreeLLMAPI as root. Before `npm install`, review the pinned repository's package manifests, lockfile, lifecycle scripts, and dependency install scripts. `npm install` may execute package lifecycle scripts. Stop if the checkout is not at the reviewed commit or if you have not reviewed the install-time code. The upstream repository's own `.gitignore` does not make executing unreviewed code safe.

For an existing checkout, run these steps from its repository root:

1. Confirm the checkout is exactly the reviewed revision and that the process is not running as root.
2. Review the root and workspace package manifests, lockfile, and install scripts before dependency installation.
3. Install dependencies.
4. Initialize the database schema before the first development start.
5. Start the development server and dashboard.

```bash
# [KALI LINUX]
cd "$HOME/freellmapi"
test "$(git rev-parse HEAD)" = "6e48fe981ad088f80ae5c6597f8bdf99c234b3f5" || { printf 'STOP: checkout is not the reviewed revision\n' >&2; exit 1; }
if [ "$(id -u)" -eq 0 ]; then printf 'STOP: do not run FreeLLMAPI as root\n' >&2; exit 1; fi
# Review package.json, workspace package.json files, package-lock.json,
# and dependency lifecycle/install scripts before proceeding.
npm install
npm run db:migration:up
npm run dev
```

The root `dev` script starts the server and dashboard together ([pinned root package.json](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/package.json)). On the owner's device, the observed API client endpoint was `127.0.0.1:3001` and the Vite dashboard was `localhost:5173`; those are client URLs, not proof of the process's effective bind address.

## Database initialization

The server calls `initDb()` during startup. The default SQLite database path is `server/data/freeapi.db`; `FREEAPI_DB_PATH` can override it. In non-development mode, startup applies pending migrations. In development mode, startup checks that the migration schema exists and exits if it does not. The pinned source emits the exact message **“Database not initialised. Run:”**, followed by `npm run db:migration:up` and **“Then restart the server.”** This is the failure the migration step above prevents. Sources: [server startup](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/index.ts#L32-L50), [database path and initialization](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/db/index.ts#L14-L28), [migration check and exact error](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/db/index.ts#L207-L238).

The migration command changes the local database. Back up existing data before migration or reset operations. Do not run destructive reset commands to solve a startup error.

## Encryption key and backups

FreeLLMAPI uses `ENCRYPTION_KEY` to encrypt stored provider credentials. The pinned source uses AES-256-GCM and a 32-byte key. In non-production mode, when no explicit key is supplied, the application can create a development `.encryption-key` file beside the SQLite database. The default pair is therefore:

- Database: `server/data/freeapi.db`
- Development key: `server/data/.encryption-key`

**Back up the database file and its matching key file together as one recovery set.** Restoring the database without the key that encrypted its provider credentials prevents those credentials from being decrypted. The owner observed the database and SQLite sidecars protected with mode `600`; the supplied file listing did not show a `.encryption-key`, so it does not establish that the development fallback generated one in that running instance. Whenever the fallback key file exists, ensure it is mode `600` and preserve that restriction on backups and restores. Never print, display, paste, or commit the key file or its contents.

At the pinned revision, upstream `.gitignore` contains `server/data/`, which ignores the database directory and its key file; it also contains a standalone `.encryption-key` pattern. The owner confirmed that Git reports both `server/data/.encryption-key` and `server/data/freeapi.db` as ignored on the local checkout. This is an ignore rule, not a substitute for checking `git status` before commits. Source: [pinned upstream .gitignore](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/.gitignore).

Do not replace, delete, or regenerate an existing encryption key casually. Existing encrypted provider keys depend on it. Changing it without the upstream re-encryption procedure makes stored secrets unreadable. Follow upstream's [key-rotation procedure](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/install/01-install.md#L115-L142) before rotating. Production startup requires an explicit key; do not rely on the development fallback for real provider credentials. See the pinned [crypto implementation](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/lib/crypto.ts#L9-L52).

## Dashboard, provider credentials, and unified key

Open the local development dashboard at `http://localhost:5173` in the same environment where the Vite development server is running.

1. Complete the dashboard's first-run account setup if prompted.
2. Open **Keys** and add provider credentials that you personally control. Some upstream integrations may offer keyless access; others require your own provider account and credential.
3. Use the dashboard's provider/model controls and **Fallback Chain** to configure the routing pool.
4. Obtain your own **unified API key** from the Keys page header.

The unified key authenticates your client to your FreeLLMAPI instance. Provider keys authenticate FreeLLMAPI to individual upstream services. They are different secrets, have different purposes, and must not be shared. Each user must create and manage their own credentials. Upstream source: [install guide](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/install/01-install.md#L153-L155) and [API guide](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/api/01-rest-api.md#L357-L377).

**[WEB DASHBOARD]** Do not paste any provider credential or unified key into chat, Git, screenshots, issue reports, or a command argument. Follow [persistent configuration](persistent-configuration.md) to store the unified key locally with restrictive permissions.

## API routes relevant to Claude Code

The pinned upstream source confirms:

- `POST /v1/messages` is implemented by the Anthropic-compatible router and uses the shared request-routing path. See [Anthropic route](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/routes/anthropic.ts#L41-L53) and [handler registration](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/routes/anthropic.ts#L533-L550).
- The app mounts the Anthropic router under the versioned API path. See [app route mounting](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/app.ts#L358-L368).
- `GET /v1/models` is content-negotiated: the Anthropic-shaped listing is selected when the request includes `anthropic-version`; otherwise the request continues to the OpenAI-compatible model-listing route. See [Anthropic model route](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/routes/anthropic.ts#L1422-L1445) and [API reference](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/api/01-rest-api.md#L357-L377).

The owner observed different `/v1/models` response shapes with and without `anthropic-version` on the installed build. Catalogue availability is not a guarantee that a later Messages request will succeed.

## Bind address

At the pinned revision, `loadConfig()` reads the `HOST` environment variable and defaults to `'::'` when it is unset. The exact configuration line is `host: process.env.HOST ?? '::',` ([`server/src/lib/config.ts`, lines 78–85](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/lib/config.ts#L78-L85)). The upstream config test also sets `process.env.HOST = '0.0.0.0'` and checks that the loaded host is `0.0.0.0` ([`config.test.ts`, lines 21–26](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/__tests__/lib/config.test.ts#L21-L26)).

The server first calls `app.listen(Number(PORT), HOST, ...)`. Only when `HOST` is unset and that bind fails with `EAFNOSUPPORT` or `EADDRNOTAVAIL` does it retry on `0.0.0.0`. That address binds all IPv4 interfaces; consequently, a device on the same network could reach the gateway if network routing/firewall rules permit it. An explicitly set `HOST` is not overridden by this fallback; other bind errors, including an explicit `HOST` that cannot bind, retain the fail-fast behavior. See [`server/src/index.ts`, lines 128–145](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/index.ts#L128-L145). This is the upstream behavior only; it does **not** establish which path occurs on the owner's device. Effective runtime binding remains **UNVERIFIED** pending the owner's test.

### Restrict the server to loopback

Recommended development start: explicitly set `HOST=127.0.0.1` so the server listens on IPv4 loopback only:

```bash
# [KALI LINUX]
cd "$HOME/freellmapi"
HOST=127.0.0.1 npm run dev
```

Because `HOST` is explicitly set, the IPv6-unavailable fallback is not taken. This limits the server listener to IPv4 loopback; it is not a firewall rule and does not change the separate client URL configuration. The dashboard is expected to remain available at `http://localhost:5173`, but that behavior with this launch command is **UNTESTED** until the owner reports device results. Sources: [HOST configuration](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/lib/config.ts#L78-L85), [server listen and fallback](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/index.ts#L128-L145).

## Stop, restart, and diagnose

Stop the foreground development process with Ctrl+C in the terminal where it is running. Restart it from the reviewed checkout with `npm run dev`. If startup fails, preserve the error output without exposing credentials; check the pinned upstream install guide and the project's [verification documentation](../../../docs/verification.md).
