# Financial Assistant on website and home-screen widgets

**[Planned]** Bring the same Financial Assistant to the signed-in website and add a home-screen
entry point on Android and iOS. Deliver these extensions after the in-app chat workflow is validated.
The Flutter repository currently targets Android and iOS.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Shared implementation plan](financial-assistant.md#implementation-plan)
- [Execution sequence](financial-assistant-sequence.md#sequence-diagram)
- [Mobile storage, sync and widgets](app-architecture.md#mobile-app-architecture)
- [Account and privacy rules](accounts-privacy.md)
- [Transaction lifecycle](transactions.md)
- [Report ranges and record navigation](reporting.md)

## Website

1. **Add an Assistant route to the signed-in dashboard.** Support desktop and mobile browser layouts.
   Reuse the composer, suggestions and guide from `cc_micro_features` when the host can use Flutter.
   For a different web stack, implement the same interaction and typed action contract in its adapter.
   The implementation must first identify the dashboard host and its auth and data integration.
2. **Adapt input to browser capabilities.** Provide typing and image file selection. Offer microphone
   dictation with an editable transcript and camera capture where supported and permitted. If the
   user declines those permissions or there is no device, keep the typed composer and file picker
   available. The chat displays excerpts as text for every input source. Send media to interpretation
   only after the user submits and AI consent and regional policy allow it.
3. **Define the shared book and write path before enabling automatic recording on web.** Authenticate
   the browser session and resolve the current book and its currency through the account's authorized
   data path. Define the authoritative source for history lookup and writes, and how the current
   Hive/Firestore sync merges web changes and pending offline mobile edits. Records still local to an
   offline device may be absent from the website's history. Preserve the identity of synced records
   across clients and verify that a sync or retry does not create an extra entry. Keep guest books
   device-local.
4. **Apply the same rules at execution.** Use a trusted application service to enforce account and book
   scope, AI consent, regional policy and the shared transaction rules. Use the same book-local
   calendar for dates and report ranges. Make the final duplicate check and write safe under concurrent
   online web and mobile requests. Persist the
   financial request ID for deduplication, read back the stored result, then link to the correct
   transaction in the web Report. Keep conversation, draft and evidence in browser memory for the open
   page. Reloading or closing the page starts a fresh conversation on return.

## Android and iOS home-screen widgets

1. **Add an Open Assistant action.** The widget opens the same mobile Assistant page as the in-app
   launcher. On Android, pass a known entry action to the app Activity. On iOS, use a WidgetKit link
   to the app route. Treat widget input as navigation only and validate its route parameters. Keep
   the balance and quick actions under the existing [widget plan](app-architecture.md#home-screen-widgets).
2. **Resolve the session before opening chat.** Handle cold and warm starts, honor the current book
   and app access rules, and route signed-out users through the applicable account entry flow.
   A cold start opens a new conversation. Repeated taps during a warm start reuse the open Assistant
   route and preserve its in-memory state for the same session.
3. **Run the task in the foreground Assistant.** Text, mic dictation and image capture use the same
   composer and permission checks as entry from the app. Sending is an explicit user action. The
   widget displays only its entry control and carries no amounts, evidence, chat content or account
   identifiers in its links.

## Acceptance checks

- On desktop and mobile browsers, submit typed, dictated and image-based requests. Verify that
  permissions denied or unsupported devices leave typing and image upload usable. Confirm age-of-entry
  checks, duplicate handling, automatic recording, localized evidence text and navigation to the
  verified row in Reports. Cover all supported app languages and book currencies.
- Repeat or race a write across clients, retry after a lost response and sync changes from an offline
  mobile device. Verify the authoritative record, its transaction ID and the expected duplicate status.
  Check session expiry, account switching, read-only lookups and attempts to open another book's
  transaction. Reload the browser and verify that saved entries remain available and chat starts empty.
- Add the widget on Android and iOS. Open Assistant from cold and warm app states and while signed out.
  Repeated taps must open one route. Verify that widget launch alone creates zero transactions, and
  sending an eligible request after launch produces one verified transaction through the mobile flow.
- Check website and widget entry with the app language, book currency, consent and region configured
  independently. Verify parity with the corresponding in-app behavior for each available capability.

## Platform references

- [Android Developers: launch an Activity from a Glance widget](https://developer.android.com/develop/ui/compose/glance/user-interaction)
- [Apple Developer: link WidgetKit widgets to a scene](https://developer.apple.com/documentation/widgetkit/linking-to-specific-app-scenes-from-your-widget-or-live-activity)
- [MDN: browser media access and permissions](https://developer.mozilla.org/en-US/docs/Web/API/MediaDevices/getUserMedia)
