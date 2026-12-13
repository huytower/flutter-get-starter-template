# Budgeting and financial runway

Budget limits, warnings, fixed costs, runway calculations and the planned Financial Freedom Index.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Available balances](wallets-investments-debt.md)
- [Categories](categories.md)
- [Charts and daily entries](reporting.md)

## 6. Key Modules & Features

### Financial Runway (Survival Indicator)
- **Formula**: `Total Available Balance / Monthly Burn`
  - **Total Available Balance**: book balance of every wallet except investment positions (the Emergency Fund counts).
  - **Monthly Burn**: the sum of all active **fixed-price** budget limits (the user's mandatory monthly costs). If none are marked fixed-price, the average monthly expense is used: total expenses from the 1st of the month 3 months ago up to today, divided by the number of calendar months from the month of the earliest transaction in that window to the current month, inclusive (1 to 4). The current month counts as a full month even when it has just started.
  - **Reconciliation adjustments count** in the average-spend fallback like any other expense (a shortfall found
    when reconciling is money that was really spent). [Done]
  - **Known limitation** ([§2](product-roadmap.md#2-roadmap)): because the current month counts as a full month, on the first days of a month the
    average spend is low and the runway looks longer than it really is. [Planned] count only completed months, or
    pro-rate the current one.
- **Display**: "With current money, you can sustain your life for X months and Y days." (days = fractional month × 30)
- **Status**: ≥ 12 months excellent · ≥ 6 good · ≥ 3 safe · below 3 caution · no expense data → "insufficient data"
- **Goal**: Provide a clear "Safety Index" to reduce stress and improve decision-making.

### Smart Budgeting
**Budget Warning System ("Cảnh báo vượt rào")**

**Concept:**
Users set a monthly spending limit per category (e.g., "Only 1M for shopping this month"). A budget is perpetual: it has no start/end date and its spend is computed per calendar month.

**Logic:**
- **Budget Setup**: maximum spend per category per month. When creating a budget the app suggests a limit from that category's average spend over the last 3 months.
- **Fixed-price flag (bolt icon)**: marks a budget as a mandatory recurring cost (rent, electricity…). Fixed-price budgets feed the Financial Runway and the LV3 requirement.
- **Real-time Tracking**: "you have X remaining for this category"
- **Card status**: safe (< 80%) · near limit (≥ 80%, not over) · over (spend > limit; spending exactly the limit is still safe)

**Budget Change Rules:**
- The **limit** (the amount set) cannot be edited in two cases:
  - **after day 7 of the month.** It can only be changed during days 1–7, so that users set their budgets at
    the start of the month. [Done]
  - **once the budget has recorded spending.** Budget spend is counted per calendar month, so the limit is
    locked as soon as an expense in the budget's category is recorded this month (any date in the month,
    deleted entries excluded). [Done]

  The budget form replaces the limit input with a notice giving the reason. The rule is also enforced when
  saving (`BudgetLimitEditPolicy`, used by `UpdateBudgetLimitUseCase`).
- **The lock is a commitment reminder, not a hard barrier.** It limits casual editing so that a budget means
  something: the user sets limits at the start of the month and sticks to them, which is the habit of serious
  money management the app teaches. It is deliberately not airtight:
  - **Delete and recreate is allowed.** The user may delete a budget and create a new one for the same category
    with a different limit, at any time of the month. That takes a conscious extra step (and the new budget
    starts its own over-limit history), which is the point of the reminder.
  - Deleting a budget removes **every budget with the same category or the same name** (case-insensitive), and
    the delete reaches the cloud ([§5 Deletes](app-architecture.md#mobile-app-architecture)), so a recreated budget never sits next to the old one.
    **This is intended**, including the case of two budgets in *different* categories that share a name: a
    budget name stands for one spending goal, so same-name budgets are treated as one. Users should give
    budgets for different categories different names. [Planned] the delete confirmation should name every budget
    it will remove, so the user is not surprised.
- **What the user may do instead: move money (luân chuyển) between wallets.** Budget limits stay fixed, but
  money can be moved from one wallet to another at any time with the existing wallet **Transfer** (Điều chuyển,
  [§4.B](transactions.md#b-daily-transaction-management)), started from the liquid wallet list. [Done]
- The **name** and the fixed-price flag can be changed at any time
- Budgets can be archived (hidden, kept in storage) and reordered

**Notifications (local):** fired once, on the exact expense that crosses a threshold:
- **80%**: "near limit"
- **100%**: "over limit"

**Insights on the Budget Allocation page** (shown only when something needs attention):
- **Pacing**: at 80% and above, days remaining in the month and a suggested daily spend from what is left (0 once exhausted)
- **Over-budget tiers**: 120%, 150%, 200% — shown on the budget card and in insights. By design they do **not** deduct level points: a level never decreases (see [§8](access-levels.md#8-level-progression-system)); the tiers are a warning only.
- **Over-limit counter color**: 1–5 times green · 6–10 amber · 11+ red
- **Deficit Warning**: expenses > income this month. Every income and expense of the month counts, reconciliation
  adjustments included (a shortfall adjustment is an expense, a surplus an income), because they bring the book
  in line with the real money. [Done]
- **Anomalies**: budgets whose spend this month spikes against the previous 3 months' average for that category
- **Debt-driven cash flow**: flags when borrowing makes up a large share of inflow, or repayments a large share of outflow

**AI Actions for Budget Issues (VIP + AI data-sharing consent):** the Reports page can generate an AI advice narrative from cash flow, budget insights, anomalies and runway, in the user's language and currency. Results are cached and reused until the underlying transactions change.

## Financial Freedom Index
- [Undone] **Not implemented, and not specified yet.** Intended idea: compare passive income with the minimum
  living expense (50%: on the path · 100%: financial freedom · 200%: encourage quality of life). No code exists.
- Open before it can be built: **"passive income" is not defined.** It must say which income counts (e.g. the
  "investment income" category group, investment returns, rent…), over which period (one month, a 3-month
  average…), and whether "minimum living expense" is the runway's Monthly Burn (fixed-price budgets).
