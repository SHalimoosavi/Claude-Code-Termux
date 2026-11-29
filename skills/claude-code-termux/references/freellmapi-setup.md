# FreeLLMAPI gateway setup

This guide documents the upstream FreeLLMAPI source pinned by the project owner:

- Repository: [tashfeenahmed/freellmapi](https://github.com/tashfeenahmed/freellmapi)
- Reviewed revision: [6e48fe981ad088f80ae5c6597f8bdf99c234b3f5](https://github.com/tashfeenahmed/freellmapi/tree/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5)

Re-check this exact revision when reproducing the steps. Upstream `main` may differ.

## Install and start the local development build

The upstream [Local development section](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/install/01-install.md#L85-L113) specifies Node.js 20+, npm, dependency installation, an encryption key, and `npm run dev`. The pinned root `package.json` declares Node.js `>=20.18.0 <25.0.0` and npm `>=10.0.0`; use that manifest range for this revision rather than interpreting the guide's shorter prerequisite line as an unlimited version range. The monorepo root `dev` script starts the server and dashboard together ([root package.json](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/package.json)).

For an existing checkout:

```bash
# [KALI LINUX]
cd "$HOME/freellmapi"
npm install
npm run dev
```

The owner reports using `~/freellmapi` and starting it with `npm run dev`. On that device, the observed API client endpoint was `127.0.0.1:3001` and the Vite dashboard was `localhost:5173`. These are owner observations for that setup, not a universal bind-address guarantee.

**First-run encryption:** FreeLLMAPI uses `ENCRYPTION_KEY` to encrypt stored provider credentials. Its source documents AES-256-GCM with a 32-byte key, represented as 64 hexadecimal characters. Production startup requires an explicit key. In non-production mode, the application can generate a development key and persist it in a `.encryption-key` file beside the SQLite database; do not rely on this fallback for real provider credentials. See the pinned [installation guide](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/install/01-install.md#L109-L113) and [crypto implementation](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/lib/crypto.ts#L9-L52).

**Important:** do not replace, delete, or regenerate an existing encryption key casually. Existing encrypted provider keys depend on it. Changing it without the upstream re-encryption procedure makes stored secrets unreadable. Back up the database and follow upstream's [key-rotation procedure](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/install/01-install.md#L115-L142) before rotating.

## Database initialization

The server initializes SQLite during startup: `server/src/index.ts` calls `initDb()` before the HTTP listener starts. The default database path is `server/data/freeapi.db`; `FREEAPI_DB_PATH` can override it. In non-development mode, `initDb()` applies pending migrations. In development mode, it checks that the migration schema already exists and exits with an instruction to run `npm run db:migration:up` if it does not. Sources: [server startup](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/index.ts#L32-L50), [database path](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/db/index.ts#L14-L28), [migration initialization behavior](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/db/index.ts#L207-L238).

For a fresh development checkout, install dependencies and initialize the schema once before the first `npm run dev`:

```bash
# [KALI LINUX]
npm run db:migration:up
```

This migration command changes the local database. Back up any existing database before running migration or reset operations; do not run destructive migration/reset commands to solve a startup error.

## Dashboard, provider credentials, and unified key

Open the local development dashboard at `http://localhost:5173` in the same environment where the Vite development server is running. The API development server's observed local endpoint is `http://127.0.0.1:3001`.

1. Complete the dashboard's first-run account setup if prompted.
2. Open **Keys** and add provider credentials that you personally control. Some upstream integrations may offer keyless access; others require your own provider account and credential.
3. Use the dashboard's provider/model controls and **Fallback Chain** to configure the routing pool.
4. Obtain your own **unified API key** from the Keys page header.

The unified key authenticates your client to your FreeLLMAPI instance. Provider keys authenticate FreeLLMAPI to individual upstream services. They are different secrets, have different purposes, and must not be shared. Each user must create and manage their own credentials. Upstream source: [install guide](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/install/01-install.md#L153-L155) and [API guide](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/api/01-rest-api.md#L357-L377).

**[WEB DASHBOARD]** Do not paste any provider credential or unified key into chat, Git, screenshots, issue reports, or a command argument. Follow [persistent configuration](persistent-configuration.md) to store the unified key locally with restrictive permissions.

## API routes relevant to Claude Code

The pinned upstream source confirms:

- `POST /v1/messages` is implemented by the Anthropic-compatible router and uses the shared request-routing path. See [anthropic route](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/routes/anthropic.ts#L41-L53) and [handler registration](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/routes/anthropic.ts#L533-L550).
- The app mounts the Anthropic router under the versioned API path. See [app route mounting](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/app.ts#L358-L368).
- `GET /v1/models` is content-negotiated: the Anthropic-shaped listing is selected when the request includes `anthropic-version`; otherwise the request continues to the OpenAI-compatible model-listing route. See [Anthropic model route](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/server/src/routes/anthropic.ts#L1422-L1445) and [API reference](https://github.com/tashfeenahmed/freellmapi/blob/6e48fe981ad088f80ae5c6597f8bdf99c234b3f5/docs/en/api/01-rest-api.md#L357-L377).

The owner observed different `/v1/models` response shapes with and without `anthropic-version` on the installed build. The upstream documentation describes the content-negotiated behavior. Catalogue availability is not a guarantee that a later Messages request will succeed.

## Stop, restart, and diagnose

Stop the foreground development process with Ctrl+C in the terminal where it is running. Restart it from the checkout with `npm run dev`. If startup fails, preserve the error output without exposing credentials; check the pinned upstream install guide and the project's [verification documentation](../../../docs/verification.md).

Do not infer a service bind address from the observed client URL. The gateway's bind address is **UNVERIFIED** for the owner's setup.
