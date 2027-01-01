# Accounts, authentication and privacy

Profile, sign-in, location data, privacy declarations, account deletion and legal actions.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Guest and VIP access](access-levels.md)
- [Local storage and sync](app-architecture.md#mobile-app-architecture)
- [Consent and location suggestions](smart-entry.md)

## Authentication System
- **Sign-in methods**: Phone number (OTP), Google, Apple. Guest (no account) is the default starting state.
- **Account Linkage**: phone, Google and Apple can be linked to the same user
- **Profile Editing**: Edit display name
- **Settings groups** (Profile tab): three cards, each collapsible from its header: *Personal setup* (categories,
  birth year, weekly audit day), *Features & data* (unlock Invest / Liability / AI, share data with AI), *App
  preferences* (language, currency, theme, reminder). All are open at first; which
  ones are collapsed is remembered on the device. A collapsed card that holds the current guideline step shows the
  guideline dot on its header. Below the cards, a single *View more* row opens a sheet: tutorial, terms, privacy
  policy, rating.
- **Sign-in reminder** (guest, Profile tab): starts collapsed to its title; a tap or the chevron opens it, a tap on the
  open card goes to login. The collapsed state is not saved.
- **Tasks card** (Profile tab, under the reminder): the onboarding steps open to the user with done / total, collapsed at
  first (not saved), gone once all are done. *Do it now* goes straight to where the step is confirmed: birth year and
  categories from Profile; cash balance, spending limit, minimum living cost (fixed cost pre-ticked), first investment
  and first debt as sheets over Profile; recording the first expense, or the investment / debt entry after it is
  created, on the matching Transaction form.
  The approved task-row highlight uses a top-left to bottom-right gradient from the theme surface
  (white in light mode) to pale teal, a light teal shadow and border, and a primary-teal chevron.
  Its done / total counter uses `CcSheetTheme.accent`, the same token as the language picker's header
  icon and colour wash. Keep the gradient readable in dark mode and preserve the existing sheet-opening
  action and hide-when-complete rule.
- **Sync Status Indicator** (Profile tab, driven by `isOnline`, `isSyncing`, `pendingCount`):
  - Offline: cloud-off icon with a warning badge (not tappable) — data is safe locally but not backed up yet
  - Syncing: spinner (not tappable)
  - Pending records while online: cloud-sync icon with a badge and the pending count in the tooltip; tap to
    sync manually
  - Fully synced: cloud-done icon (not tappable)

## Privacy: Location Data
**What is collected (today's behaviour):**

| Use | When | What is kept | Where it goes |
|---|---|---|---|
| Currency suggestion | First launch, only while the currency is still "detected" (not chosen by the user) | The **country code** only (device setting) | Stays on the device; coordinates are not kept |
| Location-based suggestion ([§6](smart-entry.md#ai-integration)) | Opening the Expense form, **only for users with AI Smart Entry access (LV3 or VIP)** | The **precise** coordinates (latitude/longitude, high accuracy) saved on each new **expense** made while a fix is available | Stored with the transaction in Hive, and for signed-in users **uploaded to Firestore** (`users/{uid}/transactions`) like the rest of the transaction; deleted with the transaction / account. Guests: device only |

- **Offline launch**: first launch uses USD without requesting location. Location-based permission requests wait until connectivity returns. A currency change requires a usable live or cached exchange rate.
- **Permission**: the OS "while using the app" location prompt appears the first time a position is needed (first currency detection or the first Expense form for an LV3/VIP user). Denying it is fully supported: no coordinates are saved, the currency falls back to the device region, and location suggestions are off. There is no separate in-app switch today; the user manages it in the device Settings.
- **Purpose**: GPS coordinates serve the two features above, are not attached to custom analytics events,
  and are never sent to Gemini. Firestore processes expense coordinates for account backup. Separately,
  Firebase/Analytics can derive approximate geography from network/region metadata; that SDK collection
  must be disclosed even when the currency detector keeps its country code locally.

**Required disclosures (must be true before each store release):**
- [Done] **Bundled Privacy Policy** (`assets/legal/privacy_policy.html`, updated 1 January 2027, Vietnamese
  and English): currency detection, expense-coordinate backup, SDK approximate geography, platform speech
  processing and sanitized cleanup diagnostics are disclosed. Publishing the same revision at the live
  store policy URL remains a release check. The rights section explains location revocation.
- [Partial] **Release blocker.** **App Store privacy label** and **Google Play Data safety** form: the full answers
  (every data type, linked or not, purpose, optional/required, no tracking, nothing shared) are in
  [`docs/STORE_PRIVACY_LABELS.md`](../STORE_PRIVACY_LABELS.md). Left to do by hand in the store consoles: enter them, and give Play the
  account-deletion web link **https://app-qltc.vercel.app/delete-account**. Keep that file, the privacy policy,
  `ios/Runner/PrivacyInfo.xcprivacy` and this section in step.
- [Partial] **iOS privacy manifest** `ios/Runner/PrivacyInfo.xcprivacy` is registered in Runner and declares
  no tracking, but currently lacks Coarse Location. Reconcile app/SDK manifests with the reviewed label
  and inspect the signed artifact before release; see `STORE_PRIVACY_LABELS.md` for open provider checks.
- [Done] **Android permissions**: shared-storage permissions (`MANAGE_EXTERNAL_STORAGE`, `READ/WRITE_EXTERNAL_STORAGE`,
  `WRITE_INTERNAL_STORAGE`, `requestLegacyExternalStorage`) removed; nothing used them.
- [Done] **Sanitized cleanup diagnostics**: the temporary Slack account-deletion report with masked email
  is removed. Technical step timings and sanitized non-fatal errors/stacks can reach Crashlytics via
  `CcCrashReporter`; this path excludes original exception messages and account/financial values.
- [Done] **iOS purpose strings**: `NSLocationWhenInUseUsageDescription` (base `Info.plist`, `en.lproj` and
  `vi.lproj/InfoPlist.strings`) now says the location suggests the currency (only the country is kept) and, once
  smart suggestions are unlocked, is saved with each expense and backed up to the account; it is optional. The
  unused `NSLocationAlwaysAndWhenInUseUsageDescription` key is removed (the app only asks "while in use").
  iOS Fastlane sets `BYPASS_PERMISSION_LOCATION_ALWAYS=1` before Swift package resolution and archive;
  CocoaPods applies the equivalent geolocator flag and `PERMISSION_LOCATION_WHENINUSE=1` with
  `PERMISSION_LOCATION=0`. Local SPM builds also require `BYPASS_PERMISSION_LOCATION_ALWAYS=1`
  in the build environment. After changing this flag, clear DerivedData so the Swift package manifest
  is evaluated again. Native acceptance must verify the next signed IPA and App Store processing
  for the ITMS-90683 warning reported on TestFlight 2.1.0 (156).
- [Planned] **In-app control**: a Profile switch "Save location with expenses" (default on for LV3/VIP, off turns off capture without revoking the OS permission), and a way to strip saved coordinates from past transactions.

## Legal & Account Management
- **Terms of Use**: Available from the Profile menu
- **Delete Account**: Separate red text line next to the "Logout" button - not grouped with other menu items (Apple Guideline 5.1.1(v) compliance)
  - Also available on the web, without the app: https://app-qltc.vercel.app/delete-account (required by Google Play).
  - **Order of the flow**: confirm the account → re-authenticate if needed → delete the cloud data (all
    collections, `profile` included) → delete the sign-in account → clear the device. Re-authentication always
    happens **before** any data is deleted, so cancelling a confirmation sheet never leaves an account without
    its data. Local `[DeleteAccount]` logs are separate from sanitized cleanup diagnostics that can be
    sent through `CcCrashReporter`, as described below.
  - **The confirmation sheet always shows the same account that is being deleted.** The app never shows an Apple
    or Google sheet that could belong to someone else: the Apple sheet always shows the *device's* Apple ID, so it
    is shown only when Apple confirms that this Apple ID is the one linked to the account; the Google sheet lets
    the user pick any Google account, so the picked one is checked against the account's own Google email and a
    mismatch stops the deletion ("this is not the account you are deleting").
  - **Sign in with Apple token** (Apple guideline 5.1.1(v) asks apps to revoke it on account deletion).

  | Situation | What the user sees | Apple token | Status |
  |---|---|---|---|
  | Apple linked and the device's Apple ID is the linked one (`authorized`) — signed in **with Apple or with Google** | Apple sheet with the same Apple ID used at sign-in | **Revoked** (`revokeTokenWithAuthorizationCode`); the app disappears from the user's "Sign in with Apple" list | [Done] — verified on a release build, iOS 26.7.3, 27/11/2026: authorized → same Apple ID → re-auth ok → token revoked → data deleted → account deleted |
  | Signed in with Apple, but the Apple token was already revoked by the user (`revoked`) | No Apple sheet | Nothing left to revoke | [Done] |
  | Signed in with Apple, but the device's Apple ID is a different one (`notFound`), or Apple cannot answer | No Apple sheet (it would show someone else's Apple ID); re-authenticated another way, or asked to log in again | **Not revoked** | [Partial] |
  | Account has **Apple and Google** linked, signed in **with Google**, device Apple ID = linked one | Apple sheet with that Apple ID (same as Apple sign-in), then deletion. Cancelling the Apple sheet cancels the deletion (nothing deleted). If the Apple step fails for another reason (e.g. the 24/11/2026 error "credentials do not correspond"), the deletion is **not** blocked: it continues through the Google / recent-login path, without revoke | **Revoked** (not revoked on the fallback) | [Partial] — implemented 27/11/2026 (before: never the Apple sheet for a Google sign-in, log of 26/11/2026); becomes [Done] once verified on a release build |
  | Account has Apple and Google linked, signed in with Google, device Apple ID is another one or none | Google sheet only if the sign-in is older than ~4 minutes; never the Apple sheet | **Not revoked** | [Partial] |
  | Google only | Google sheet if the sign-in is older than ~4 minutes, checked against the account's email | — | [Done] |
  | Phone only | Nothing if signed in recently; otherwise "log in again", then delete | — | [Done] |
  | Android, account with Apple linked | No Apple sheet (no Apple credential check on Android) | **Not revoked** | [Partial] |

  - In the **[Partial]** cases the account and all its data are still deleted; only the Apple authorization
    remains listed in the user's Apple ID. The privacy policy (§4) tells the user to remove the app in Settings →
    [name] → Sign in with Apple. The remaining gap (device without the linked Apple ID, Android) can only be closed by a server
    that keeps the Apple refresh token and revokes it. [Planned]
  - A failed revoke (e.g. wrong Apple key setup in Firebase) does **not** block the deletion: the user asked to
    leave. It is logged locally and must be checked in Firebase Console → Authentication → Apple.
- **Re-access Tutorial**: Manual restart from Profile
- **Rate the app**: rating and feedback sheet in Profile

## Firestore SDK cache on account changes

The user approved SDK persistence cleanup before the next account signs in on 20 December 2026. Logout invalidates A's tasks, clears local views/drafts and Hive, terminates the Firestore native client and clears persistence before clearing the auth session. Pending offline writes are discarded. Writes already acknowledged by the server remain in A's cloud account.

A device marker is persisted before SDK cleanup and removed after success. Failed cleanup keeps syncing paused and returns a retry outcome. Login routing waits for the serialized transition and successful cleanup. Account initialization recovers an interrupted cleanup before fetching or uploading. A change in Hive ownership also clears SDK persistence before loading the new account.

The locked FlutterFire 7.3.0 Android/iOS plugins remove the cached native instance after successful termination. Subsequent operations resolve through the service after persistence is cleared. Device tests must verify real native operations after cleanup, repeated account changes, pending offline writes and interrupted cleanup.

A completed native cache cleanup is reused only within the current process, until any access through
FirestoreSyncService or FinancialCommandRemote invalidates that proof. A persisted unfinished-cleanup
marker always forces recovery. Restarting the app also discards the in-memory proof. Guest Hive data
is still cleared on account adoption. Sign-out errors propagate, and the auth repository must confirm
that no Firebase user remains before cleanup can finish.

Opening Login from the Profile avatar, sign-in button or reminder does not start routine cleanup
or display a cleanup sheet. Merely opening or leaving Login preserves guest records. Native cache
isolation still runs silently when an authenticated account is adopted, before any account data
is read or written; guest data is discarded at adoption as before. Logout and recovery of failed
or interrupted cleanup retain the blocking progress sheet and retry safeguards. An isolation failure
also exposes the recovery sheet and keeps account synchronization blocked.

Cleanup uses a non-dismissible bottom sheet with two visible progress rows: temporary cache
and sign-in session. Device-data cleanup remains an internal stage with its processing message.
The device-data row and the extra ready-for-next-login sentence are omitted. Rows complete from
service stage changes. The small bin/paper animation does not
delay the service or claim a numeric percentage. The Close submit button is enabled only after cleanup
finishes. Failure exposes Retry while Close stays disabled. After 15 seconds the sheet explains the
longer wait; after 45 seconds it suggests reopening the app to recover from the persisted checkpoint.
A time threshold never unlocks another account or launches concurrent cleanup while native work remains
unresolved. Reduced motion replaces flying paper with immediate state changes.

The approved cleanup artwork is `assets/lottie/account_cleanup.json`, with embedded raster layers
preserving frosted translucent plastic, a silver aluminum rim and crumpled paper. A masked front lip
places the falling paper behind the rim. The `loading` marker loops while cleanup runs, failure
freezes the artwork, and completion selects the settled-paper frame immediately. The animation
never delays cleanup or enables Close. Reduced motion shows static empty/completed states.

Production cleanup diagnostics use the injected `CcCrashReporter`, independently of the debug-only
`.Log()` switch. Technical breadcrumbs identify each Hive clear/compact/delete, local settings,
screen release/reload, checkpoint save/remove, Firestore terminate/clearPersistence and sign-out
step, including completion/failure and elapsed milliseconds. Account attempts log new/retry/recovery
and total elapsed time; native cleanup logs coalescing and clean-proof reuse. Detected unfinished
checkpoints produce a non-fatal `account_cleanup.interrupted` report when recovery starts. This
does not identify whether a user, crash or OS termination caused the interruption.

Caught step failures produce one non-fatal `account_cleanup.failed.<step>` report with the original
stack trace and error type, replacing the original exception message to exclude account details,
financial records, tokens and file paths. A step still pending after 45 seconds produces one
`account_cleanup.slow.<step>` report without cancelling, retrying or unlocking cleanup. Diagnostic
calls are best effort and never awaited by cleanup; reporter failures or stalled delivery do not
change the cleanup result. Breadcrumbs are context attached to reports, not a complete remote
success-event ledger. Delivery remains subject to Crashlytics collection, connectivity and SDK upload;
release-device verification must confirm receipt in the console.

Acceptance tests verify diagnostic ordering, failure attribution without duplicate reports,
original error propagation and sanitized report content, slow-step timer cancellation, one slow
report while the operation remains pending, reporter failure/stall isolation, and recovery detection.
Existing Login/Logout UI and checkpoint recovery checks remain required.

The performance targets proposed for native measurement are p95 <= 2 seconds from logout to guest
for a small ledger (online and offline), and p95 <= 250 ms for the cleanup preparation portion of opening
login after successful logout. Authentication, OTP and the first account-data pull are measured separately.
These are targets awaiting device measurement. Large ledgers additionally need Hive clear/compact and
frame responsiveness checks.

```mermaid
sequenceDiagram
    participant U as User
    participant App
    participant SDK as Firestore SDK
    participant Auth
    participant Diagnostics as Cleanup diagnostics
    U->>App: Logout A
    App--)Diagnostics: Best-effort start and timed step breadcrumbs
    App->>App: Invalidate A and pause synchronization
    App->>App: Persist account-cleanup marker, then clear views/Hive
    App->>App: Persist SDK-cleanup marker
    App->>SDK: terminate()
    App->>SDK: clearPersistence()
    alt Cleanup succeeds
        App->>App: Remove SDK marker, retain clean proof in RAM
        App->>Auth: Sign out A and verify no current user
        Auth-->>App: Verified signed out
        App->>App: Remove account-cleanup marker
        App--)Diagnostics: Completion and total elapsed time
        U->>App: Open login
        App->>App: Wait only for unfinished cleanup; do not start a routine wipe
        App->>U: Display login
        U->>Auth: Authenticate A again or B
        Auth-->>App: Authenticated UID
        App->>App: Silently isolate SDK cache (reuse clean proof when valid)
        App->>App: Clear guest Hive and set new owner
        App->>SDK: First account read invalidates clean proof
    else Cleanup fails
        App--)Diagnostics: Sanitized non-fatal error and original stack
        App->>U: Retry message
        App->>App: Keep synchronization blocked
    end
```

Acceptance checks cover a disabled Close button during hung native work, long-wait guidance, retained router state, responsive sheets across CcReferenceWindows, repeated-cleanup timer reset, reuse invalidation after client access, rejected sign-out failures, coalesced concurrent cleanup, persisted retry after failure, keeping A signed in until cleanup finishes, empty local records after failed cleanup, a successful logout retry and blocked login navigation after failed preparation. Unit/widget tests exercise these with doubles. Device verification must inspect the real SDK cache and B's first read/write after cleanup, online and offline. clearPersistence drops cached data and pending writes without guaranteeing forensic secure erasure.

Regression checks also cover A returning to A and switching to B, both online and offline.
Opening Login repeatedly does not start native cleanup or publish progress and retains guest data.
Account adoption silently isolates the native cache and discards guest Hive records separately,
reusing one successful native cleanup until client access. Logout and persisted-cleanup recovery
continue to publish progress. A response from A's earlier session cannot
overwrite a newer session of A. Process-recreation tests retain preferences and reopen Hive after
interruption at terminate, clearPersistence, before sign-out and after auth has become null. Recovery
must finish account cleanup before login, including when auth is already null, and may perform one
new native cleanup because the old RAM proof is gone. Failed cleanup keeps login blocked, and a
successful retry releases the serialized transition queue. These tests use native/auth/connectivity
doubles, so offline checks establish local cleanup and account adoption behavior, not the ability to
obtain new Firebase credentials without a network. Real process-kill and SDK behavior remain native
acceptance checks.
