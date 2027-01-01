# Reporting and chart ranges

28-day, three-month and yearly charts, report filters, daily entries and edit access.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Audit cycles](reconciliation.md)
- [Daily-entry rules](transactions.md#b-daily-transaction-management)
- [Assistant navigation](financial-assistant.md#implementation-plan)

## D. Chart & Reporting Specifications

**Income vs Expense Comparison Chart** (tabs: Weekly · 3 Months · Year)

| View Type | Data Points | Time Labels | Navigation |
|-----------|-------------|-------------|------------|
| **Weekly** | 4 points (last 28 days, 7-day buckets) | "Week 1" … "Week 4" | None (always current) |
| **3 Months** | 3 points (calendar months) | `M/yy` (e.g. 5/26, 6/26, 7/26) | Steps of 3 months, up to 4 steps back (12 months) |
| **Year** | 12 points (calendar months) | `M/yy` | Steps of 12 months, 1 step back |

**Known limitation** ([§2](product-roadmap.md#2-roadmap)): a "Week" in the chart is a rolling 7-day bucket counted back from today, not the user's
audit cycle ([§4.C](reconciliation.md#c-reconciliation--audit-weekly)). [Planned] align the weekly buckets with the audit cycles, so a chart week matches a reconciled
cycle.

**Other report content**: category spending breakdown, daily transaction list with filters and quick edit/delete (unreconciled transactions only, see [§4.B](transactions.md#b-daily-transaction-management)), Financial Runway card, investment trend, loan and liability trends, AI financial advice (VIP **and** AI data-sharing consent; locked under `CcLockOverlay` without consent, [§6](smart-entry.md#ai-integration)).

### Wallet filter presentation

The report filter uses the same wallet identity as the Transaction form's `WalletStripCard`:
`WalletDisplayName.displayName(context)` for the localized name, `WalletPopIcons.of(wallet.type)` for
Pop artwork, and the stored `iconCode` for the Standard icon. Built-in Cash and unnamed Bank wallets
have empty stored names by design; render their localized labels instead of `wallet.name`. Preserve
user-defined bank names. Category icon mappings do not define wallet artwork.

Keep each filter option's icon and label visible within the sheet width. Selecting a wallet changes only
the wallet filter; selecting a transaction type changes only the type filter. Done returns both selections,
including null for All wallets. This correction changes presentation, not report calculations or wallet data.

On landscape windows with a shortest side of at least 600 dp, the filter sheet widens and uses
`CcTwoColumn`: transaction types on the left, wallets on the right. Small 7-inch tablets and unfolded
windows with a vertical hinge use equal columns. Phones and portrait tablets retain the stacked layout.
Acceptance: open the actual modal on the reference window matrix in Standard and Pop, including a
Duo-sized window with a hinge; verify aligned section headings in two-column mode, readable options,
no overflow, and independent selections returned by Done.

Regression: `flutter test test/report/report_filter_picker_sheet_test.dart` from the repository root checks
default and custom wallet labels, icon parity with forms across `CcReferenceWindows` and Standard/Pop,
and independent wallet/type selection. Verify Vietnamese and English labels and a default unnamed Bank.

### Focus a transaction from Assistant

The typed daily-detail route receives the transaction ID and date. Retain the current report window when
it contains that date; otherwise select a window that includes it and clear wallet/type filters. Once the
transaction is loaded, expand its day group, collapse every other day and scroll its row into view.
Use w600 for that row's text and the themed shadow recipe with black at 30% opacity. A later target ID
updates both the open day and scroll position; a missing target preserves normal recent-day expansion.
This is a read-only visual focus: reconciliation and edit/delete locks remain enforced.

Acceptance: focus an older day below the fold; verify only that day opens and the row is visible.
Change focus to another day without replacing the list, then test a missing ID. Repeat on phone and
landscape tablet. Opening Reports normally still expands recent days.

Assistant focus waits for route transition completion, then scrolls for 500 ms (zero with reduced motion). Daily groups are presented in batches of 20, starting with the focused day's batch. Each expanded day pages 20 transactions, opening the page containing the focused ID. Adjacent batches/pages remain accessible using the existing directional controls.
