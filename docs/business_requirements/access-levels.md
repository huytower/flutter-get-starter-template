# Access and level progression

Feature gates, VIP and guest access, onboarding requirements and LV1–LV3 progression.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Onboarding steps](transactions.md#a-initialization--setup)
- [Streak rules](reconciliation.md)
- [Sign-in and privacy](accounts-privacy.md)

## 3. Access Model: Levels, VIP and Guests

| Capability | Requirement |
|---|---|
| Expense, Income, Transfer, wallets, budgets, reconciliation, reports | Everyone (LV1) |
| Investment tab and investment section | LV2 **or** VIP (two independent paths, see below) |
| Creating a new investment position | LV2 or VIP, from the Investment tab; without VIP the position takes the category's default name. A custom name, and creating from the add sheet on the Budget Allocation page, require VIP |
| Debt/Loan (Liability and Lend tabs) | LV3 or VIP — still locked at LV2 |
| AI Smart Entry (text, voice, camera, gallery) | (LV3 or VIP) **and** AI data-sharing consent **and** completed onboarding guideline. The input is offered where cloud parsing is enabled or on-device parsing supports the language and book currency (Vietnamese/English with VND). Receipt parsing requires cloud access (see [§6 AI Integration](smart-entry.md#ai-integration)). |
| Emergency Fund wallet type | (LV3 **and** ebook viewed) or VIP |
| AI financial advice in Reports | VIP **and** AI data-sharing consent |

- **Two independent unlock paths.** Every gated feature opens either by **level** (earned through [§8](#8-level-progression-system)) or by
  **VIP** (an account entitlement). The paths do not depend on each other and do not conflict: reaching LV2
  opens the Investment tab for a non-VIP user, and a VIP user has it from LV1. LV2 opens **only** the
  Investment tab; the Liability and Lend tabs stay locked until LV3 or VIP. In code the level/VIP part of each
  gate is one getter on `UserLevelStatusEntity` (`canUseInvestment`, `canUseLiability`, `canUseAiSmartEntry`)
  of the form `level >= N || hasVip`. Some features add conditions on top of that getter (see the table):
  - **AI Smart Entry**: `canUseAiSmartEntry`, AI data-sharing consent and completed onboarding guideline.
    Availability by mode depends on remote cloud policy and local language/currency support (see [§6](smart-entry.md#ai-integration)).
  - **AI advice**: VIP **and** AI data-sharing consent.
  - **Emergency Fund wallet**: (LV3 **and** ebook viewed) or VIP (`EmergencyFundAccess`).
- **VIP ("Unlock Invest, Liability, AI (experiment)")**: today a manual switch in the Profile tab. Turning it on shows level 3 on the
  Profile badge and enables all investment and debt categories; the earned level is unchanged. Its default comes
  from the `ENABLE_VIP_MODE` environment flag. The VIP flag belongs to the account and is synced with it (see [§5](app-architecture.md#mobile-app-architecture)).
  - **The free switch is temporary** (development / QA and early users). Until paid VIP ships, the fact that
    anyone can use it to skip the level path is a known, accepted state, not a bug.
  - [Planned] **Paid VIP**: the switch will be hidden from users, and VIP will be bought (in-app purchase) to
    shorten the path to higher levels. There is no in-app purchase or billing yet.
  - **Storage, ready for paid VIP**: the free switch and paid VIP are stored apart — `hasVip` (Hive field 14,
    synced with the account settings) holds the switch, `hasPaidVip` (Hive field 32, set only by the future
    purchase check, never synced from the device) holds paid VIP. VIP access = paid **or** switch. Hiding the
    switch later only stops reading `hasVip`; no data migration, and installs without either field load as
    "not VIP".
  - **Paid VIP belongs to the account that bought it**: both flags are cleared on the device whenever another
    account or a guest takes it over ([§5 Account switch](app-architecture.md#mobile-app-architecture)), so a purchase never carries over to someone else.
- **Guests**: the app is fully usable without an account; data stays on the device. A guest is prompted to sign in after 8 stored financial records and again (final warning) at 15, and receives one local notification 14 days after first launch if still not registered.
  - **Signing in discards the guest's local data.** Guest records and guest profile progress (level, guideline, audit day, birth year) are never uploaded; the signed-in account starts from its own cloud data, or empty. Both prompts say so explicitly. This is deliberate: the prompts push users to create an account early, so that serious money management starts on an account that is backed up from day one.
- Level rules are in [§8](#8-level-progression-system).

## 8. Level Progression System

Levels are computed from data recorded after the account's level start date (stamped when the account first uses the level feature, synced with the account). **A level never decreases**: the highest level reached is stored with the account and re-applied on every device even if the conditions later lapse.

**Levels are not sequential.** Each level is checked on its own conditions: a user who meets the LV3 conditions reaches LV3 directly, even without having met the LV2 conditions (e.g. the 6 guideline tasks). This is intended: the level path is a guide, not a gate, and paid VIP (planned, see [§3](#3-access-model-levels-vip-and-guests)) will be another way to shorten it.

**Reconciliation streak**: the longest run of consecutive audit cycles ([§4.C](reconciliation.md#c-reconciliation--audit-weekly)) that each contain a reconciliation, done on **any day of the cycle**. A cycle with no reconciliation breaks the run. Changing the audit day restarts the count from that moment.

### Level 1 (Entry Level)
- **Locked Features**: Investment, Debt/Loan tabs, AI Smart Entry, Emergency Fund
- **Purpose**: Build the habit of disciplined usage and weekly audits
- **Unlock Level 2** (both required):
  1. Reconciliation streak ≥ 2 weeks
  2. All 6 LV1 guideline tasks completed (see [§4.A](transactions.md#a-initialization--setup))

### Level 2 (Intermediate)
- **Unlocked Features**: Investment tab only. The Liability and Lend tabs, AI Smart Entry and the Emergency Fund
  stay locked until LV3 (or VIP).
- **Unlock Level 3** (all required):
  1. At least 3 active **fixed-price** budgets (mandatory monthly costs)
  2. Reconciliation streak ≥ 4 weeks
  3. Positive cash flow in the current month (income > expense)
     - Every income and expense of the month counts, reconciliation adjustments included: a surplus found
       when reconciling ("dôi dư") is an income, so recording a higher actual balance can turn the month
       positive. This is **allowed**: it is what a smart, daily user does when their real money is larger
       than the book. It cannot shortcut the level on its own, because condition 2 still requires a streak of
       real reconciliations, one per audit cycle ([§4.C](reconciliation.md#c-reconciliation--audit-weekly)).
     - All amounts are in the one book currency ([§5](app-architecture.md#mobile-app-architecture)), so they are summed as recorded, with no conversion.

### Level 3 (Advanced)
- **Reached when** the three conditions above hold, whatever the current level
- **Unlocked Features**: Debt/Loan management, AI Smart Entry, Emergency Fund wallet (after viewing the ebook)
- **Rationale**: advanced features, for users who already keep a disciplined book. The LV3 conditions
  themselves prove it (fixed costs declared, 4 cycles of reconciliation, a positive month), so LV2 is a
  suggested stop on the way, not a required one (see "Levels are not sequential" above).

VIP is a second, independent path to the same features (see [§3](#3-access-model-levels-vip-and-guests)): it grants LV3 access and shows level 3 on the
Profile badge, but does not change the level earned here. Turning VIP off returns the user to their earned level.
