# Test fixtures

All fixtures in this directory are synthetic test data. They are not captured API responses and must not be treated as provider guarantees.

- `models-catalogue-337.json` is a synthetic OpenAI-style catalogue built from the owner-reported structure: a top-level `data` array with boolean `available` fields and optional availability metadata. Its counts are fixed regression-test values, not live inventory.
- `models-catalogue-anthropic-101.json` is a synthetic Anthropic-style catalogue built from the owner-reported structure: 101 `data` entries with `type`, `id`, `display_name`, and `created_at`, plus top-level `has_more`, `first_id`, and `last_id`. It intentionally has no availability field; `has_more: true` exercises the paginated-list message.
- `os-release-kali` and `os-release-debian` are test-only `/etc/os-release` substitutes. The Termux-without-os-release case intentionally points `OS_RELEASE_FILE` at a nonexistent path while setting `TERMUX_VERSION`.
- `mock_gateway.py` is the local-only HTTP test server.

The model fixtures reflect structures reported by the repository owner for one installed FreeLLMAPI build. They are not vendor-supplied schemas, captured responses, or claims about other builds.
