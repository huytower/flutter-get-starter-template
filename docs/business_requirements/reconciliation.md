# Reconciliation and audit

Weekly audit cycles, actual balances, adjustment slips, reminders and undo.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Rules for closed-period edits](transactions.md#b-daily-transaction-management)
- [Effect on levels](access-levels.md#8-level-progression-system)
- [Reporting windows](reporting.md)

## Approved server authorization changes — local implementation, production cutover pending

D1–D5 were approved on 21 December 2026. Server confirmation must compute book
balances and atomically store the snapshot, generated adjustments and effective cutoff.
Undo must atomically revert the latest eligible reconciliation and only its adjustments;
it is limited to the current eligible cycle. Changing the audit weekday reopens the
scheduling window, without discarding the previous financial cutoff.

All ledger writes participate in the same account revision so a concurrent transaction
cannot bypass closing. An offline confirmation/undo is pending until accepted by the
server; a conflict preserves the user's proposal for resolution.

This is the target contract, not evidence of current server enforcement.
See the [approved plan](../FIRESTORE_BUSINESS_AUTHORIZATION_PLAN.md) and
[contract checkpoint](../FIRESTORE_BUSINESS_AUTHORIZATION_CONTRACT.md).

## C. Reconciliation & Audit (Weekly)
- **Financial Audit (Kiểm toán)**: Compare book balances with actual cash/bank balances.
- **Reconciliation layout [Done]**: resting wallet cards use the shared subtle border;
  editing and mismatches retain their themed emphasis. On landscape tablets and unfolded
  foldables, the totals through the confirm button are vertically centered beside the
  first wallet row (cash/bank on wider windows). The description and instruction precede
  that row; later wallets and history continue below in the same scroll.
  Acceptance: verify first-row centering, subtle resting borders, no overflow across
  `CcReferenceWindows.all`, and amount editing with the keypad open.
- **Scope**: all wallets except investment positions (an investment's book balance is contributed capital, nothing to count). The Emergency Fund is reconciled like any other wallet.
- **Adjustment Slips**: generated automatically for every mismatch when the reconciliation is confirmed.
- **Reconciliation record**: each reconciliation stores its date (which audit cycle it belongs to is worked out from that date and the audit day), an ISO year/week label, per-wallet book and actual balances, totals, the difference and the ids of the adjustment slips. This record is the weekly snapshot; there is no separate snapshot entity.
- **Weekly audit day**: the user picks a fixed weekday in Profile (default Sunday). Changing it resets level-streak counting (see [§8](access-levels.md#8-level-progression-system)).
- **Audit cycle**: the 7 days that **end on the audit day**, that day included. Audit day Sunday → Monday–Sunday; audit day Wednesday → Thursday–Wednesday. When the 7 days are over, a new cycle starts, whether or not the user reconciled.
- **One reconciliation per cycle**, on any day of the cycle. Reconciling early is allowed and keeps the books correct, because the next reconciliation still compares the real balances with the book.
  - Once the cycle is reconciled, the next one opens only the day after the audit day. Example with audit day Sunday: reconciled Saturday 28/11 → blocked on Sunday 29/11 → open again from Monday 30/11 for the cycle 30/11–6/12 → after reconciling in that cycle, open again only after Sunday 6/12.
  - When blocked, tapping "Kiểm toán" shows a bottom sheet instead of the page: the day the user reconciled, the next window ("from Monday 30/11 to Sunday 6/12") and the reason (one closing per cycle keeps each week's figures separate and the streak correct). The sheet offers "View history" and "Got it". "View history" opens the page showing **only the reconciliation history**: no wallet counting, totals or confirm button, so no second reconciliation can be started until the cycle ends. The page switches to the same history-only view as soon as a reconciliation is confirmed.
  - The history-only view has an **Undo** button on the latest record only. After a confirmation it deletes that reconciliation and its adjustment slips, re-opens the cycle (the full page comes back) and reloads balances, entries and the report. It is offered only while the cycle is closed, so a reconciliation from an earlier cycle cannot be undone.
  - **Changing the audit day re-opens reconciliation at once.** If the user picks a new audit day in Profile while the cycle is closed, they can reconcile immediately, and the waiting period starts over from the new day. A reconciliation made before the change no longer closes a cycle. We deliberately don't block someone who chose a new audit day (good UX); there is no streak to gain, because the change also restarts the streak.
  - Undoing the latest reconciliation re-opens its cycle.
- **Reminders** (local notifications, only if the "Reminder" switch in Profile is on):
  - At most 2 per cycle: 09:00 the day before the audit day and 09:00 on the audit day.
  - Both are cancelled as soon as the current cycle is reconciled (no repeat reminders). They are re-checked on app launch and right after each reconciliation or undo.

**Reconciliation Flow:**
1. User enters "Actual Balance" for each wallet (wallets left untouched are assumed to match)
2. System calculates the difference between "Book Balance" and "Actual Balance"
3. On confirm, for each mismatch an adjustment transaction is created on that wallet:
   - Book > Actual → **Expense** (note "Khớp sổ - Điều chỉnh hao hụt")
   - Actual > Book → **Income** (note "Khớp sổ - Điều chỉnh dôi dư")
   - Category label: "Điều chỉnh khớp sổ"
4. The reconciliation record is saved. If any step fails, the adjustments already created are rolled back.
5. **Undo**: the most recent reconciliation can be undone, which deletes its adjustment transactions and the record, and re-opens the transactions it had closed ([§4.B Correcting entries](transactions.md#b-daily-transaction-management)).
6. Navigation: For each wallet, icon button to review income/expense transactions filtered by wallet
