# Slack callable relay

Source downloaded from the deployed `sosachxin/asia-southeast1/relaySlack`
function on 21 December 2026. Kept separately from financial authorization.

For an explicitly authorized deployment, run from this directory:

```sh
npm ci
firebase deploy --project sosachxin --only functions:relaySlack
```

Bind `SLACK_CRASH_WEBHOOK_URL` and `SLACK_FEEDBACK_WEBHOOK_URL` through
Secret Manager. Never put their values in this directory or app build config.
There is no `INGEST_API_KEYS` dependency in this callable contract.
Review the [migration](../../docs/SLACK_RELAY_MIGRATION.md) before changing enforcement.
Temporary non-Dart test scripts and their run report were removed after testing.
