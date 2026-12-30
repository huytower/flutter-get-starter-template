# App architecture, data and presentation

Packages, local storage and sync, interface conventions, themes, localization and data schema.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Account and privacy rules](accounts-privacy.md)
- [Transaction lifecycle](transactions.md)
- [Release blockers](product-roadmap.md#release-blockers-must-be-done-before-the-next-store-release)

## 5. Technical Specifications

### Libraries & Packages
- **Charts**: `fl_chart`
- **Icons**: Material icons stored per category as icon code + family (font-based, no PNG); the Pop style draws colour SVG icons instead (`flutter_svg`)
- **Notifications**: `flutter_local_notifications` (local scheduling; no server push is used for reminders)
- **Fuzzy matching**: `string_similarity` (merchant matching)
- **Storage**: `hive_ce`; **Cloud**: Firebase Auth + Cloud Firestore
- Not used (earlier plan): `font_awesome_flutter`, `animations`, `hotspot`, `scroll_snap_list`

### Approved financial write contract — local implementation, production cutover pending

D1–D5 were approved on 21 December 2026 and the command/outbox implementation has been verified locally. For signed-in financial ledgers, durable commands will replace direct record uploads for operations affecting balances, reconciliations or links. A local save is pending; only an accepted server response establishes the cloud ledger. Revision conflicts require resolution, rather than allowing a later client timestamp to overwrite a closed period. Non-financial settings retain their existing sync policy unless they affect the protected ledger contract.

The app selects the new path with the build-time `ENABLE_FINANCIAL_COMMANDS` flag. Its default is `false`, so the current app keeps the legacy sync path. Setting it to `true` requires a new reviewed artifact after backend/Rules staging, migration and compatibility checks. This client flag never replaces server authorization and cannot be changed safely in an already installed app through Remote Config.

Guest sign-in continues to discard guest data. Logout/session cleanup retains its
approved discard policy. The user also approved locking the book currency after its
first reconciliation, including after an undo; other currencies only convert displayed
values. Input amounts remain in the book currency, and unavailable display rates cannot
be replaced with a relabeled original amount.
See the [approved plan](../FIRESTORE_BUSINESS_AUTHORIZATION_PLAN.md) and
[contract checkpoint](../FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md).
The architecture below describes the current implementation until cutover.

### Mobile App Architecture
- **Offline First**: Local database is Hive (`hive_ce`); Firestore is the cloud backup
- **Local Save First**: All saves execute locally first (instant success), then sync in the background
- **Automatic Sync (Push)**: Every local write (transaction, wallet, budget, category, reconciliation, liability,
  account settings)
  triggers `FinancialDataSyncService.syncAll()` fire-and-forget after the local save succeeds. Rapid bursts of
  writes are coalesced into at most one extra pass. Sync only runs for signed-in users with internet access;
  guests stay local-only and nothing is uploaded.
- **Automatic Sync (Triggers)**: `syncAll()` also runs when connectivity returns while records are pending, and
  on sign-in / account switch (push the account's own pending records first, then pull and merge from Firestore).
- **Manual Sync**: The sync indicator in the Profile tab lets the user force `syncAll()` by hand. It is tappable
  only when there are pending records and the device is online; it is a safety net, not the primary sync path.
- **Account settings sync**: the settings that belong to the account — highest level reached, VIP flag, guideline progress, weekly audit day (and when it changed), birth year, book currency (and whether it was detected or chosen by the user), level start date, emergency-fund ebook viewed, customized categories — are stored in Firestore at `users/{uid}/profile/settings` and follow the account to every device. They sync like financial records (pushed after each change, counted as pending, pulled on sign-in before the financial data so the book currency is right when the records arrive). When both the device and the cloud changed, each field keeps the side that changed it; the highest level is the larger of the two, so a level never drops.
- **Device settings stay local**: theme, reminder switch, tutorial seen, first-launch and backup-reminder stamps, AI data-sharing consent and the detected region are per device and are not synced.
- **Account switch / logout**: when another account (or a guest) takes over the device, the previous owner's financial data **and** account settings (VIP switch and paid VIP included) are cleared before the new account's are loaded, so nothing carries over between accounts.
- **Deletes reach the cloud.** Deleting a wallet, budget, category or liability, or undoing a reconciliation,
  removes the record on the device at once and queues its Firestore document (`PendingCloudDeletes`, stored on
  the device). Online, the next `syncAll()` deletes it in Firestore right away (a wallet is deleted at once when
  online); offline, the delete waits and is applied as soon as the device is back online. Until then the pull
  skips the queued documents, so a deleted record never comes back after a restart or sign-in, and queued
  deletes count as pending in the sync badge. Transactions use soft delete (a `deletedAt` stamp that
  syncs like any edit). Signing out after a verified sync, or another account taking the device over, clears
  the queue together with the local data.
- **Logout safety**: explicit logout is allowed offline and during synchronization. It invalidates the previous session, stops subsequent sync work and discards local financial records, account settings and queued deletes, including changes not yet uploaded. The cloud account is retained. A new account loads only after local cleanup. A request already accepted by the server cannot be recalled.
- **Data Caching**: Category and wallet lists are read from local storage - no API fetch on every screen open
- **Performance Target**: Transaction entry must be fast and easy

### Home Screen Widgets
- [Planned] **Android/iOS Widgets**: Display balance and quick buttons for **+ Chi** and **+ Thu**.
- [Planned] **Open Assistant**: The home-screen widget opens the mobile Assistant page. The app handles
  input, validation and recording in the foreground. [Widget plan](financial-assistant-platforms.md#android-and-ios-home-screen-widgets)

### Website Assistant

- [Planned] Add Assistant chat to the signed-in dashboard. Website recording depends on an authorized
  shared book and an authoritative write path that works with the mobile sync model.
  [Website plan](financial-assistant-platforms.md#website)

### UI/UX Guidelines
- **Minimal Text**: Use icons extensively, very little text
- **Number-Only Input**: Accounting operations only allow numbers
- **Keyboard**: In-app money keypad for amount entry
- **Image Optimization**: Font icons for categories instead of PNG
- **Loading**: shimmer placeholders for wallet and transaction cards. [Partial] a few screens still use `CircularProgressIndicator`.

## Theme Options
- **Theme mode**: *Light* (default) or *Dark*, picked in Profile (App preferences → Theme), on the same row and
  sheet as the style below. One device-local setting
  with a single owner (`ThemeProvider`); the app does not follow the device's brightness. Installs that saved light
  or dark before keep it; those that followed the system become light.
- **Style**: *Standard* (default) or *Pop*, picked in the same Theme sheet, independent of the theme mode and
  device-local. Pop keeps every screen's layout and changes only icons (colour SVG on every screen and
  sheet; navigation controls keep their glyphs) and the font (Plus Jakarta Sans, with softer resting labels).

## Localization
- **Languages**: Vietnamese (default), English, Japanese, Korean, Chinese
- **Currencies**: VND (default), USD, JPY, EUR, KRW, CNY
  - **One book currency.** The whole book (wallets, transactions, budgets, liabilities, reconciliations) is kept in the primary currency chosen in Profile; the initial choice is USD when first launched offline. Location permission and region refinement wait for connectivity. Online, region/GPS suggestions require a usable exchange rate before changing currency (see [Privacy](accounts-privacy.md#privacy-location-data)). Amounts are added and subtracted as typed, with no conversion.
  - **Whole units only — no cents, no decimals.** Every amount is an integer number of units of the book currency, in every currency: USD 4.99, EUR 0.50 or CNY 12.80 cannot be recorded (enter 5, 1, 13). This is a deliberate product limit, kept on purpose: a book without fractions adds up exactly, but any conversion between currencies has to round, which is where figures drift (see next point).
  - **Changing the primary currency converts the whole book once** at the current rate. The user is asked to confirm first; the confirmation sheet (`CurrencyConvertSheet`) lists the conversion and rounding rules below as bullets, styled like the reconciliation guide.
    - Each converted amount is rounded to the nearest whole unit.
    - **A non-zero amount never becomes 0**: anything under 1 unit after conversion is rounded **up to 1 unit** (−1 for a negative balance), in every currency — e.g. 10,000 đ ≈ USD 0.39 is recorded as **1 USD**; 5 JPY ≈ USD 0.03 → 1 USD. Without this rule small entries would silently vanish from the book.
    - Because of rounding (and the 1-unit floor), converting back does **not** restore the original values: VND → USD → VND turns 10,000 đ into 1 USD and back into ~26,000 đ. Totals can therefore differ slightly from the original after a conversion; this is accepted. Users who switch currency often should expect it.
    - The same rule applies wherever an amount is converted (book conversion, entries made in another currency, display totals): one shared function, `WholeUnitRounding`.
  - **Exchange rates** come only from the Frankfurter API v2 (`api.frankfurter.dev/v2/rates`), which covers all six currencies, VND included. Rates are cached locally. Offline, the last cached rates are used and marked as stale; with no cached rate the conversion is not done. No rate is ever hard-coded or estimated.

## 10. Data Schema Overview

| Entity | Description | Status |
| :--- | :--- | :--- |
| **Account settings** | Birth year, audit day (and when it changed), book currency (and whether it was detected or chosen), VIP switch, highest level, level start date, guideline progress, ebook viewed, customized categories. Synced per account (`profile/settings`). Paid VIP is stored apart and not synced from the device ([§3](access-levels.md#3-access-model-levels-vip-and-guests)). | [Done] |
| **Device settings** | Theme, reminders, tutorial seen, first-launch stamp, AI consent, detected region. Local only. | [Done] |
| **Wallet (Nguồn Tiền)** | Cash, bank, e-wallet, emergency fund, investment position. | [Done] |
| **Category / Category group** | Classification for expense, income, investment, debt/loan. | [Done] |
| **Transaction (Phiếu Thu/Chi)** | Income, expense, transfer legs, investment legs, debt legs; optional foreground expense location (new Android fixes approximate; historical/iOS precision retained), stored in existing Hive `lat/lng` and synced, see [§5 Privacy](accounts-privacy.md#privacy-location-data); soft delete. | [Done] |
| **Budget limit (Ngân Sách)** | Perpetual monthly limit per category, with fixed-price flag. | [Done] |
| **Liability** | Borrow/lend record with installment schedule or final due date. | [Done] |
| **Reconciliation (Kiểm Toán)** | Book vs. actual record, one per audit cycle, with per-wallet allocations and adjustment ids. It is also the cycle snapshot: there is no separate "weekly snapshot" entity, by design. | [Done] |
| **TimeBlock** | Not part of this app: habit and time tracking was an idea from an earlier plan, with no spec and no code. Out of scope; kept here only so it is not mistaken for a missing feature. | Out of scope |

Amounts are stored as integers in whole units of the book currency (no cents; conversions round, and never to 0 — [§5 Localization](#localization)), together with its currency code. Wallets, transactions, budget limits, categories, liabilities, reconciliations and account settings are synced to Firestore per user, and all of them are deleted with the account.
