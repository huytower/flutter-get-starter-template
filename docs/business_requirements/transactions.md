# Onboarding and transactions

Initial setup, transaction types, entry, edits, soft deletion and closed-period rules.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Category selection](categories.md)
- [Wallet selection](wallets-investments-debt.md)
- [Edit lock and undo](reconciliation.md)
- [AI entry](smart-entry.md)

## Approved server authorization changes — local implementation, production cutover pending

D1–D5 were approved on 21 December 2026. The behavior below describes the current
implementation; the following target rules supersede its exceptions when the new
server contract is implemented:

- Reject creates dated at or before the effective reconciliation cutoff, including
  back-dated new entries. Reject updates that move either linked leg into a closed period.
- Correct closed entries with a new offsetting entry in an open period, or undo the latest
  eligible reconciliation and then edit. Undo is permitted only within its current eligible
  cycle; undoing an older cycle is not a supported correction path.
- Server acceptance establishes the signed-in ledger; offline saves remain pending and
  revisions resolve financial conflicts. Client timestamps cannot authorize a closed-period write.
- Atomic server commands validate every linked leg; older clients lose direct write access
  at a controlled cutover. Existing guest sign-in/discard behavior is unchanged.

See the [approved plan](../FIRESTORE_BUSINESS_AUTHORIZATION_PLAN.md) and
[contract checkpoint](../FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md).
The user also approved locking the book currency after the first reconciliation;
other currencies are display conversions only. Undo does not remove this currency lock.

## 4. Core Business Processes

### A. Initialization & Setup
- **Guided onboarding ("Guideline")**: a checklist with badges pointing at the next step. LV1 tasks (6): set birth year, review categories, set wallet balance, create a budget limit, mark a minimum-living (fixed-price) budget, record the first transaction. Two more tasks appear once unlocked: first investment, first liability. Completing the 6 LV1 tasks is a condition for LV2; only those 6 count, so the investment task (open early to VIP) cannot stand in for a missing LV1 task. The tutorial can be restarted from Profile.
- **Wallet Declaration**: Users define wallets (Cash, Bank, e-Wallet).
- **Initial Balance**: Set the starting amount for each wallet.
- **Budgeting**: Define monthly spending limits for specific categories (e.g., Food, Shopping).
- **Year of Birth Selection**: Drives age-based defaults for categories and suggestions.
- **Category Personalization**: Enable/disable categories. Defaults follow the age group derived from birth year (under 23, 23–30, 31–45, over 45). Family/children categories (milk, diapers, baby toys) default on from age 30 by age alone. Once the user customizes categories manually, age-based defaults no longer override their choices.

### B. Daily Transaction Management
- **Immediate Entry**: Encourage users to record transactions within 5 seconds of occurrence.
- **Transaction Types** (as stored):
    - **Income (Thu)** and **Expense (Chi)**: expense is linked to a Category and, when one exists, a Budget.
    - **Transfer (Điều chuyển)**: two linked legs (out/in) between wallets. Started from the wallet area's transfer sheet or Assistant (sheet shortcut or chat request). Available at every level; excluded from income/expense reports.
    - **Investment (Đầu tư)**: *Chi ra* (capital contribution, two linked legs from a liquid wallet to the investment position) and *Thu vào* (return/profit).
    - **Debt/Loan (Vay/Nợ)**: Borrow, Lend, Repay, Collect — each tagged with its liability record.
      See the [manual Borrow/Lend settlement rule](wallets-investments-debt.md#manual-borrow-and-lend-allow-settlements-above-the-outstanding-balance).
    - **Emergency Fund**: not a transaction type. The Emergency Fund is a wallet; using it is an ordinary expense or transfer from that wallet.
- **Correcting entries**: income, expense, debt/loan and investment entries can be edited only within **30 days** of their date. Transfers cannot be edited. Deletes are soft deletes.
  - **Soft delete, synced.** A deleted transaction keeps a `deletedAt` stamp and is marked pending, so the delete
    reaches the cloud like any edit — also when made offline — and a later pull cannot bring it back.
  - **A Chi ra is one entry with two legs** (`investmentOut` on the liquid wallet, `investmentIn` on the position,
    same `transferId`). Deleting or editing it in the Report always applies to **both legs** (`TransactionLegs`):
    a delete refunds the liquid wallet **and** removes the contribution from the position and ROI; an edit
    rewrites the mirror leg's amount (converted to its currency), date, category and note. The lock below is
    checked on both legs. Edits keep the entry's link to its position (`investmentWalletId`).
  - Debug trace: `[DeleteTransaction]` / `[UpdateTransaction]` log every leg with its `RECONCILED` / `open` state.
  - **Reconciled entries are closed.** A transaction dated at or before the latest reconciliation is part of the balances that reconciliation confirmed, so it can no longer be edited or deleted (in edit mode the Report shows an **info** button instead of the edit/delete buttons; tapping it opens a bottom sheet "Already reconciled" with bullets (`ReconciledTransactionSheet`, styled like the reconciliation guide): why it is locked, which balances a change would break, and to add an offsetting transaction — `transaction.reconciled_title` / `transaction.reconciled_info_*`; the save/delete is refused in the use cases too). Only unreconciled transactions — dated after the latest reconciliation — can be edited or deleted, still within the 30-day window.
  - **To correct a reconciled entry, add a new transaction** that offsets it, with a matching reason in its note (e.g. an income "Hoàn lại — nhập nhầm chi 50k ngày 20/11"). This does not conflict with the lock: the closed period stays as it was confirmed, and the correction is recorded, and later reconciled, in the open period.
  - **The lock follows the transaction's date, not when it was entered.** A new entry back-dated into a reconciled period is locked as soon as it is saved, so check it before saving; a later mistake in it is again corrected with another offsetting entry. Entries dated today (the default) stay editable: an entry for today is stamped with the moment it is saved (`EntryDate.recordedAt`), not the time its form was opened, so it is never dated before a reconciliation made earlier that day. A form left open overnight moves its untouched date on to today when the keypad opens.
  - Undoing the latest reconciliation ([§4.C](reconciliation.md#c-reconciliation--audit-weekly)) re-opens its transactions for editing, back to the previous reconciliation. This is an **allowed** way to fix an entry in the last closed period: undo, edit, then reconcile again. It reaches only that one period, and it has a cost: if the cycle is already over, the new reconciliation falls in the current cycle, so the old cycle loses its reconciliation and the streak ([§8](access-levels.md#8-level-progression-system)) can break.

- **Sticky wallet choice.** The liquid wallet used for an entry stays selected after saving, is preselected in
  every entry form (Expense, Income, Investment, Liability, Lend) and is remembered across app launches. If that
  wallet no longer exists, the first one is selected. Editing an old entry keeps that entry's wallet and does not
  change the remembered one. Stored on the device, cleared when another account or a guest takes it over.

**Transaction Entry Flow (Normal):**
1. User opens App → lands on the Transaction tab → enters amount in "Chi tiền"
2. Number keypad doesn't auto-open; user picks a quick-amount chip or types on the in-app money keypad
3. Quick amounts are per currency (VND: 10k … 2tr; USD/EUR: 1 … 100; JPY, KRW, CNY have their own sets)
4. Press "Lưu" (Local save)
5. App remains open
