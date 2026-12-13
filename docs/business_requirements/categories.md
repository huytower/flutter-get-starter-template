# Transaction categories

Category types and groups, age-based defaults and the transaction entry selector.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Onboarding defaults](transactions.md#a-initialization--setup)
- [Budget limits by category](budgeting-runway.md)
- [Categories in AI input](smart-entry.md)

## 7. Category System

Four category types: **expense**, **income**, **investment**, **debt/loan**. Users can enable/disable, create, edit and delete categories.

### Expense groups (13)
Food & Drink · Transport · Utilities · Shopping · Housing · Health · Personal Care · Entertainment · Gifts/Charity · Education · Insurance · Service/Bank Fees · Family/Children

Notes carried from the original requirement:
- **Health/Medical**: often a top-3 unexpected expense; tracked separately for emergency fund planning
- **Entertainment** is separate from dining out so spending habits are not misread
- **Service/Bank Fees**: small but accumulates; many apps miss it
- **Family/Children** (milk, diapers, baby toys): default on from age 30

### Other types
- **Income**: 3 groups — active income, investment income, other
- **Investment**: one default group (stocks, personal business, … , other)
- **Debt/Loan**: 2 groups — borrow (e.g. bank loan, mortgage) and lend (e.g. personal loan)

### Category Personalization
- **Location**: Profile → Category settings
- **Logic**: enable/disable by life stage; defaults come from the age group (see [§4.A](transactions.md#a-initialization--setup))

### Transaction Entry UI
- **Tab Navigation (Stacked Card Reveal)**:
    - **Primary Card (Daily)**: Expense (Chi tiêu), Income (Thu nhập).
    - **Secondary Card (Advanced/Locked)**: Investment (Đầu tư), Liability (Vay nợ), Lend (Cho vay).
    - **UX Pattern**: **Progressive Disclosure**. Advanced tabs are stacked behind the primary ones; tapping the card edge or toggle chip swaps depth with a slide animation. Locked tabs show a level-lock placeholder.
- **Dynamic Header Behavior**: The page header (Wallet balance, Report shortcut, Submit action) collapses when the keypad is open.
- **Amount Frame**: quick-amount chips plus the money keypad
- **Bottom sheets**: one look everywhere: a floating card with a soft warm wash, faint dots and a highlighted
  icon over the title and its explanation. Long forms and lists use a small icon beside the title; destructive
  confirmations use a red wash.
- **Date Frame**: quick date row (today, yesterday); the calendar icon opens the date wheels: month, day and year rows swiped horizontally, the centred value selected, confirmed with "Select". Entry dates reach from six months back to today; loan and lend due dates from today forward. A value outside the range moves to the nearest limit and says so. The birth year in Profile uses the same single wheel (ages 10–70, opening on 25 years ago until one is set), and so does the weekly audit day (Monday to Sunday, opening on the current choice), Both are floating highlighted sheets: warm orange wash, an icon (cake, calendar), title and explanation, the selected value in deep orange.
