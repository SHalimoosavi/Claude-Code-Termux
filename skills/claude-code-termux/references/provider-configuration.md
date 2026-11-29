# Provider configuration

FreeLLMAPI is a router for multiple upstream services. This document intentionally does not rank, name, or recommend providers or models.

## Configure providers in the dashboard

**[WEB DASHBOARD]**

1. Open the FreeLLMAPI dashboard and go to **Keys**.
2. Add credentials only for provider accounts you personally control. Follow each provider's own official instructions and terms.
3. Review the model catalogue and each key's health/usage information.
4. Configure the **Fallback Chain** using the dashboard's available controls.
5. Re-check the catalogue and live health state before relying on a route.

A provider key is a secret used by FreeLLMAPI to call that provider. The unified API key is a separate secret used by Claude Code or another client to authenticate to your local gateway. Never reuse, publish, or share another person's keys.

## Free and keyless access

Some integrations may offer free or keyless access; others require a user-created provider credential or paid account. Free access is not a service-level guarantee. Limits, quotas, supported regions, eligibility, outages, model availability, and terms of service vary by provider and can change without notice.

FreeLLMAPI's aggregate catalogue or advertised capacity must not be treated as guaranteed capacity for an individual user, account, region, or time window. A catalogue entry marked available is not proof that a real inference request will succeed. The owner has observed live request outcomes including success, authentication rejection, model/route not found, rate limiting, provider errors, and timeouts.

Some catalogue entries are safety or guard classifiers rather than general-purpose chat or coding models. Do not assume that every listed entry supports conversational output, tool use, or coding tasks.

## Verify actual behavior

Use the dashboard's current status and usage details, then follow the project's [verification guide](../../../docs/verification.md). The read-only scripts `scripts/verify-installation.sh` and `scripts/diagnose.sh` report gateway checks without printing credential values.

The current verification guide distinguishes:

- Catalogue discovery from a successful inference request.
- OpenAI-style and Anthropic-style `GET /v1/models` response shapes.
- A real authenticated `POST /v1/messages` request from a route-only probe.
- Provider errors, rate limits, authentication failures, and transport timeouts.

Do not select a model solely because it appears in the catalogue or has an availability flag. Run a real request and evaluate its response quality and tool behavior for your workload.

## Service and policy considerations

Read each upstream provider's current terms before enabling it. Check data handling, retention, geographic processing, rate limits, attribution requirements, acceptable-use restrictions, and whether commercial use is permitted. Do not send confidential, regulated, or customer data to a provider unless you have independently established that its terms and controls are appropriate.

**UNVERIFIED:** no provider's future uptime, free-tier quota, geographic eligibility, or continued keyless access can be guaranteed by this project. Check the provider and FreeLLMAPI dashboard at the time of use.
