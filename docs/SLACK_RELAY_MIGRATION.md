# Slack relay migration

The user approved replacing direct Slack delivery and deleting both GitHub
webhook secrets on 21 December 2026. This approval covers the SDK transport
removal and application DI migration. It does not authorize a branch push or
application release.

## Impact and implementation

Crash alerts and feedback use Firebase callable `relaySlack` in
`asia-southeast1`, with `{channel: "crash" | "feedback", text: string}`.
A successful acknowledgement is `{ok: true}`; network errors, rejection and
malformed responses never report success. The Firebase client SDK attaches
available App Check and Firebase Auth tokens.

`CcSlackCrashReporter`, `CcSlackFeedbackReporter` and `CcSlackHandler` receive
an injected `sendMessage` callback. The SDK contains no direct webhook
transport or `webhookUrl` constructor. Existing formatting, error filtering
and duplicate suppression remain. A rejected feedback delivery can be retried.
`CcFirebaseMessageRelay` bounds messages to 3500 UTF-16 code units without
splitting surrogate pairs and applies transient backoff separately by channel.
Full feedback beyond that limit is shortened with an ellipsis.

The composition root selects the callable, region and 20-second timeout.
Crashlytics remains in the composite reporter. Guest reporting remains
supported with a valid App Check token; no new login requirement is introduced.

Two Slack webhook values belong only to Secret Manager in project
`sosachxin`. They must not appear in app dart-defines, the local build env,
GitHub Actions secrets/variables or SDK examples. Server source is retained
in `security/slack_relay/` independently of the financial-command backend.

## Production checkpoint and remaining limits

The downloaded production source uses `onCall`, `enforceAppCheck: true`,
`maxInstances: 3` and both webhook secrets. It does not use
`INGEST_API_KEYS`, nor require `request.auth`. Its limiter is a fixed
30 requests/minute counter per instance, not shared per-UID enforcement.

On 21 December, both webhook secret bindings were updated to version 2.
Revision `relayslack-00002-yiy` was ACTIVE. Requests with missing/invalid App
Check returned 401 UNAUTHENTICATED. Separate direct webhook connectivity
checks received Slack 200 ok for both channels; these do not establish mobile
end-to-end delivery.

Removing GitHub secrets does not erase old artifacts, installed app binaries,
logs or conversation content. Any webhook distributed in older artifacts
must be rotated/revoked in Slack as a coordinated rollout step. Deleting the
GitHub copies does not revoke the Slack credentials.

## Sequence

```mermaid
sequenceDiagram
    participant App
    participant SDK as Firebase callable SDK
    participant Relay as relaySlack
    participant Secrets as Secret Manager
    participant Slack
    App->>SDK: channel + bounded text
    SDK->>Relay: Callable request + available tokens
    alt Missing or invalid App Check
        Relay-->>SDK: UNAUTHENTICATED
        SDK-->>App: false
    else Valid App Check
        Relay->>Relay: Validate channel/text and instance rate limit
        Relay->>Secrets: Read bound channel webhook
        Relay->>Slack: Forward message
        Slack-->>Relay: HTTP acknowledgement
        Relay-->>SDK: ok true or callable error
        SDK-->>App: Success only for ok true
    end
```

## Acceptance checks

- Reporter tests preserve translated feedback, ignored errors, crash formatting
  and successful-delivery deduplication; rejection and exceptions remain safe.
- Callable adapter tests cover its payload, strict acknowledgement, blank and
  oversized text, Unicode boundary, App Check/auth rejection, transient
  backoff and separation between channels.
- Generate DI and analyze the modified packages and application.
- Inspect app and CI sources for remaining direct webhook transport and build
  inputs. Confirm both GitHub secrets are absent after cleanup.
- On Android and iOS, submit feedback as guest and signed-in user with valid
  App Check, then record one controlled error. Confirm each channel receives
  the corresponding message through the relay. Repeat offline and with
  failed App Check; the UI must not claim success.
- Inspect newly built AAB/IPA for Slack credential values before distribution.
  Native builds and device execution are performed by the user under AGENTS.md.

Validation results and GitHub cleanup status are reported with delivery;
this implementation document does not claim a mobile/device test or release.
