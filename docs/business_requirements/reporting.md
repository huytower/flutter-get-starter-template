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
