# Wallets, investments and debt

Wallet types and lifecycle, debt and lending, investment ROI and Emergency Fund access.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Unlock rules](access-levels.md)
- [Linked entries and edit locks](transactions.md#b-daily-transaction-management)
- [Balances used by runway](budgeting-runway.md#financial-runway-survival-indicator)

## Debt & Loan Management (LV3 or VIP)
- **Separation Policy**: Debt (Liability) and Loan (Lend) are separate tabs to prevent data mixing.
- **Linkage**: All payments are linked to specific wallets and generate corresponding transactions for the audit trail.
- **UI Position**: the **Secondary Card** of the Transaction Entry page (Investment · Liability · Lend), reached via the Card Stack Reveal.
- **Lend Sub-segment**: **Lend (Cho vay)** — outgoing principal; **Collect (Thu nợ)** — incoming repayments.
- **Liability Sub-segment**: **Borrow (Đi vay)** — incoming principal; **Repay (Trả nợ)** — outgoing payments.
- **Outstanding balance**: always derived from linked transactions, never stored.
- **Repayment methods**: installment schedule (due date + amount per period) or lump sum (one final due date).
- **Reminders** (optional per record, 09:00 local): installment — 1 day before each due date; lump sum — 30 days, 7 days and 1 day before the final due date.

### Manual Borrow and Lend allow settlements above the outstanding balance

The manual **Borrow / Repay** and **Lend / Collect** forms record the actual amount
entered for the selected liability and wallet. Each liability can have multiple
principal and settlement entries in any order. Repay and Collect accept amounts
below, equal to, or greater than the outstanding balance. A zero or negative
outstanding balance still allows another entry in either direction.

Outstanding balance is calculated from the linked entries for display. It must
never disable submission, trigger a validation error, cap the saved amount, or
filter out an otherwise selectable liability in these two forms. Apply this
rule both to the submit button and to the parameters passed to
`RecordLiabilityPaymentUseCase`. The form controllers omit
`outstandingBalance`, the optional validation ceiling. They still pass the
settlement direction so Repay debits the wallet and Collect credits it. Outgoing
Repay and Lend entries require sufficient wallet funds. Existing amount,
currency, and date validation continue to apply.

This rule covers manual entries on the current sync path. The
[Financial Assistant](financial-assistant.md) supplies its own settlement
ceiling. The [planned Financial Commands cutover](../FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md)
still enforces principal and settlement limits on the server. Reconcile that
contract with this rule before enabling Financial Commands for the manual forms.

**Regression checks**

- In a funded wallet, record Borrow 5M → Repay 4M → Repay 10M → Borrow 1M →
  Repay 100M against the same liability. Repeat with Lend and Collect. Every
  entry must appear in the report with its original amount and direction.
- With the selected liability at zero or already overpaid, confirm the form can
  still submit another positive amount. With insufficient wallet funds, confirm
  an outgoing Repay or Lend is rejected for insufficient funds.
- Run the [liability payment simulation](../../modules/domain_features/test/features/liability/record_liability_payment_simulation_test.dart)
  when changing either form, the shared payment use case, or the sync path.

## Emergency Fund ((LV3 and ebook viewed) or VIP)
**Emergency Fund ("Quỹ dự phòng khẩn cấp")**

**Concept:**
Knowing how long you can "survive" without income is the most critical step toward financial freedom. This is the "Safety Index" that helps users handle crises (unemployment, illness) without falling into debt.

**Example:**
After listing essential expenses, user determines minimum survival cost is 10M/month.
If user has saved 60M (Emergency Fund), they have 6 months of complete freedom.

**Implementation:**
- A wallet type of its own, shown in its own banner on the Budget Allocation page
- Unlock: (LV3 and the user has opened the emergency fund ebook) or VIP
- Balance is entered by the user; it counts as available money for the runway and is reconciled normally
- [Undone] **Ebook — release blocker.** The guide does not exist yet: the link (`emergencyFundEbookUrl`) points to
  a placeholder (`https://example.com/terms-of-service`), so "viewing the ebook" unlocks the wallet without the
  user reading anything. To do: write and host the real guide, link it, and only then ship ([§2 Release
  blockers](product-roadmap.md#release-blockers-must-be-done-before-the-next-store-release)).

## Investment Tracking (LV2 or VIP)

- **Profile walkthroughs [Done]**: opening the first expense, investment or liability task
  from Profile shows its respective `first_*_guide.json` for three total plays. The liability
  guide covers creating the debt, then entering the borrowed amount and receiving wallet.
  Investment tap pointers, ripples and focus outlines share the same target centers in the
  embedded screenshots; screenshots themselves are unchanged. Keep the last frame for one second
  between plays, then restart; stop on the last frame after the third play. Closing the
  sheet or choosing “Làm ngay” can interrupt playback. Respect the system's reduced-motion setting.
  Acceptance checks: observe exactly three plays and two one-second pauses; close during a
  pause without a later replay; reopen to start a fresh three-play session; “Làm ngay”
  continues into the existing task flow. Check investment overlays at Customize, Stock,
  AAPL, Save, amount, source wallet and Record Investment: the focus, ripple and pointer
  must follow the same screenshot target at each step.

```mermaid
sequenceDiagram
    actor User
    participant Sheet as Profile task guide
    participant Animation
    User->>Sheet: Open first expense, investment or liability task
    Sheet->>Animation: Play first walkthrough
    loop Two replays
        Animation-->>Sheet: Playback complete
        Sheet->>Sheet: Hold last frame for 1 second
        Sheet->>Animation: Restart from beginning
    end
    Animation-->>Sheet: Third play complete, hold last frame
    User->>Sheet: Close or continue (available throughout playback)
```

- An investment position is a wallet of type investment, classified by an investment category (stocks, personal business, …)
- **Name suggestions follow the user's region** (add-investment sheet), shown left to right as listed in
  `InvestmentNameCatalog`: regions **VN**, **US / Global**, **KR**, **JP**, **CN**, one list per category, written
  in that market's own language whatever the app language is.
  - The region (`SuggestionRegion.resolve`) is, in order: the currency the user **chose** in Profile; otherwise the
    **detected country** (GPS or device locale); otherwise the book currency. USD, EUR and any other country use
    the US / Global list.
  - The lists are a fixed editorial set for filling in a name quickly. They are **not** ranked by performance, not
    updated with the market and **not investment advice**. Changing them requires an app release.
- **Chi ra** records contributed capital; **Thu vào** records returns
- **ROI** = total returns ÷ total contributed capital, across all positions
  - **Known limitation** ([§2](product-roadmap.md#2-roadmap)): there is no market value and no time weighting, and capital taken back out of a
    position can only be recorded as *Thu vào*, so it counts as a return and inflates ROI. Treat ROI as a rough
    indicator. [Planned] a proper return (current value, capital withdrawals kept apart from profit).
- Kept out of the runway and out of reconciliation (the position itself is not counted; its *Chi ra* out-leg and
  *Thu vào* sit on liquid wallets, which are)
- **Deleting a position** refunds the *Chi ra* to the liquid wallet and removes the position from ROI; it is
  preserves reconciled transactions and deletes only open transactions — see [§9 Functions](#functions)
- **Unlocks at LV2 or with VIP** (independent paths, [§3](access-levels.md#3-access-model-levels-vip-and-guests)): the Investment tab appears in the Transaction secondary
  card and the investment section on the Budget Allocation page. A non-VIP user creates positions from the
  Investment tab with the category's default name; a custom name and the Budget Allocation add sheet require VIP.

## 9. Wallet Management (Budget Allocation)

### Wallet Types
- **Cash**: a single wallet with a fixed name and icon
- **Bank** and **e-Wallet**: user-managed, custom names. The default Bank wallet created on first launch cannot
  be deleted but can be renamed; until it is renamed it shows the localized "Bank" label
- **Emergency Fund**: see [§6](#emergency-fund-lv3-and-ebook-viewed-or-vip)
- **Investment**: investment positions, see [§6](#investment-tracking-lv2-or-vip)
- Bank, e-Wallet and Emergency Fund count as liquid money in Expense/Income pickers; only Investment is excluded.

### Bank card classification

- **[Done] Debit / Credit** is a separate `cardType` attribute on Bank wallets.
  Add/edit allows Debit, Credit or None: selecting one checkbox clears the other;
  tapping the selected checkbox clears it to None. New wallets start at None.
- Bank wallets show a Debit/Credit badge; None and other wallet types have no badge.
- The attribute persists in Hive (new optional field 13) and Firestore, including edits,
  currency annotation and sync metadata updates. Missing/unknown values read as Debit.
  This is classification only: opening balances, ledger calculations and wallet gates are unchanged.

Acceptance checks: toggle Debit/Credit/None, save and reopen; verify the selection and badge
survive local restart and Firestore round-trip. Legacy records without field 13 read as Debit.

```mermaid
sequenceDiagram
    actor User
    participant Sheet as Add/edit wallet
    participant Controller as WalletController
    participant Hive
    participant Sync as Existing background sync
    User->>Sheet: Select Bank, toggle Debit / Credit / None
    User->>Sheet: Save
    Sheet->>Controller: Wallet with cardType
    Controller->>Hive: Save locally
    Controller-->>Sheet: Refresh wallet badge
    Hive-->>Sync: Existing wallet sync flow
    Sync->>Sync: Serialize cardType to Firestore
```

### Functions
- **Add / edit / delete wallet** with custom name and icon
- **Deleting a wallet follows the closed-period rule ([§4.B](transactions.md#b-daily-transaction-management)):** a reconciled period is immutable, so no delete
  may change a balance a reconciliation has confirmed.
  - **Liquid wallet** (cash, bank, e-wallet, emergency fund): can be deleted only while it has **no
    transactions** ("not empty" otherwise); Cash and the default Bank are protected. With no transactions,
    nothing else changes.
  - **Investment position**: deleting it soft-deletes every linked transaction — its own *Chi ra* in-leg, and
    the legs that live on a **liquid** wallet: the *Chi ra* out-leg and every *Thu vào* (matched by
    `investmentWalletId`). That is consistent everywhere, because every balance and stat is derived from the
    remaining transactions: the liquid wallet gets the *Chi ra* money **back** and loses the *Thu vào*
    amounts, and the position leaves ROI and the investment totals.
  - **The delete confirmation lists these effects as bullets** (`InvestmentDeleteSheet`: linked entries deleted,
    contributed money returned, collected returns taken back, ROI, and preserving reconciled entries), styled like the
    reconciliation guide (`HighlightedGuideRow`).
  - **Reconciled transactions preserved when deleting an investment position**: open-period transactions (dated
    after the latest reconciliation) are soft-deleted, while closed-period transactions (dated at or before the
    latest reconciliation) are kept intact (`WalletLedger.removeTransactionsOf`).
  - Debug trace: every step logs with the `[DeleteWallet]` prefix (request, linked transactions with their
    `RECONCILED (kept)` / `open (soft-deleting)` state, soft delete, cloud delete, outcome).
  - [Planned] archive a closed position (hide it, keep its history) instead of deleting it.
- **Transfer** between wallets
- **Ordering**: liquid wallets are grouped by type, then sorted by name
- **Budget Allocation page sections**: liquid assets (hero banner + wallet strip) · investments (LV2 or VIP) · liabilities and lending (LV3 or VIP) · budget limits preview · insights
