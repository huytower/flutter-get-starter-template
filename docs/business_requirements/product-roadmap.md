# Product overview and roadmap

App scope, delivery phases, release blockers and accepted limitations.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Eligibility](access-levels.md)
- [AI on the roadmap](smart-entry.md)
- [Assistant implementation and platform plan](financial-assistant.md)

## 1. Overview
The Sổ Sách Xịn (Quản Lý Tài Chính) application is a modular personal finance management system designed with the philosophy: **"Smart, Effective, and Disciplined Spending"**. It helps users track income/expenses, manage multiple wallets, maintain a financial "survival" runway, and use AI for fast data entry and advice.

**Reference:** https://app-qltc.vercel.app/dashboard

**App shape:** three bottom tabs — **Budget Allocation** (wallets, investments, debts, budgets, insights) · **＋ Transaction** (centre, default tab) · **Profile**. Reports open from the Transaction tab header.

## 2. Roadmap

> **Phases are delivery order, not access levels.** A phase says *when* a feature was (or will be) built. Who
> can use it is decided only by the access rules in [§3](access-levels.md#3-access-model-levels-vip-and-guests) (level **or** VIP, plus AI consent where relevant), noted
> in brackets after each item. Many features built in a later phase are open to everyone (LV1).
>
> **[Undone]** marks work that is required but has not been implemented yet; **release blocker** marks what must
> be done before the next store release.

### Release blockers (must be done before the next store release)
- [Undone] **Emergency Fund ebook** — the "read the guide" link (`emergencyFundEbookUrl`) is still a placeholder
  (`https://example.com/terms-of-service`). The real guide must be written, hosted and linked; until then
  opening it is a fake step in the Emergency Fund unlock ([§6](wallets-investments-debt.md#emergency-fund-lv3-and-ebook-viewed-or-vip)).
- [Partial] **Store privacy declarations** — every answer is written in [`docs/STORE_PRIVACY_LABELS.md`](../STORE_PRIVACY_LABELS.md). Still to
  do by hand: enter them in App Store Connect (App Privacy) and Play Console (Data safety), with the
  account-deletion web link https://app-qltc.vercel.app/delete-account ([§5 Privacy](accounts-privacy.md#privacy-location-data)). The iOS privacy manifest
  (`PrivacyInfo.xcprivacy`) and the Android permission clean-up are [Done].
- [Done] **iOS location purpose strings** — `Info.plist` and the `en` / `vi` `InfoPlist.strings` now say the place of
  each expense is saved and backed up; the unused "Always" key is removed ([§5 Privacy](accounts-privacy.md#privacy-location-data)).

### Phase 1 — MVP
- [Done] Core transaction management: Income, Expense, Transfer *(everyone)*
- [Done] Wallet management: Cash, Bank, e-Wallet *(everyone)*
- [Done] Basic reporting: weekly / 3-month charts *(everyone)*
- [Done] Category management with personalization *(everyone)*
- [Partial] "Frequently Used" quick access — delivered as quick-amount chips and smart suggestions (see [§6 AI
  Integration](smart-entry.md#ai-integration)); there is no separate "frequently used" section *(everyone)*
- [Done] Weekly audit/reconciliation system *(everyone)*
- [Done] Level progression system ([§8](access-levels.md#8-level-progression-system))

### Phase 2
- [Done] Smart Budgeting with warning system *(everyone)*
- [Done] Smart Suggestions: time-based, merchant match, recurring monthly bill *(everyone)*; location-based
  *(LV3 or VIP)*
- [Done] Enhanced reporting with yearly views *(everyone)*
- [Done] Financial Runway *(everyone)*
- [Partial] Spending optimization recommendations — local budget insights *(everyone)*; AI advice narrative
  *(VIP + AI consent)*
- [Done] AI-powered Smart Entry (text parsing and autofill) for eligible users (see [§3](access-levels.md#3-access-model-levels-vip-and-guests) and [§6 AI Integration](smart-entry.md#ai-integration)).
  User-defined quick templates are [Planned].
- [Partial] Emergency Fund wallet *((LV3 and ebook viewed) or VIP)* — the ebook is a release blocker (above)
- [Done] Investment tracking *(LV2 or VIP)*
- [Undone] Financial Freedom Index — no code; "passive income" is not defined yet ([§6](budgeting-runway.md#financial-freedom-index))

### Phase 3
- [Done] Debt & Loan Management: separate Lend and Liability tabs *(LV3 or VIP)*
- [Done] Advanced AI: receipt image from camera/gallery, voice input *(LV3 or VIP, + AI consent)*
- [Done] Budget estimation: suggested limit from the last 3 months' average spend *(everyone)*
- [Partial] AI-powered warnings and actions — warnings computed locally *(everyone)*; AI advice
  *(VIP + AI consent)*
- [Done] Multi-currency: VND, USD, JPY, EUR, KRW, CNY, one book currency with exchange-rate conversion
  *(everyone)*. Smart Entry supports these book currencies through Gemini where cloud parsing is enabled.
- [Planned] Extend on-device Smart Entry parsing beyond Vietnamese/English with a VND book ([§6 AI Integration](smart-entry.md#ai-integration)).
- [Planned] Enhanced animations as a dedicated theme style

### Phase 4
- [Partial] App Store deployment — CI ships to Google Play alpha and TestFlight (see [`docs/CICD_SETUP.md`](../CICD_SETUP.md));
  blocked by the release blockers above
- [Planned] Paid VIP (in-app purchase) to shorten the level path — the Profile "Unlock Invest, Liability, AI
  (experiment)" switch will then be hidden (see [§3](access-levels.md#3-access-model-levels-vip-and-guests))
- [Planned] Google Ads banner integration
- [Planned] Gaming theme layout option
- [Planned] Online ebook with AI language translation

### Phase 5
- [Planned] Community chat tab (when monthly active users reach 1000)

### Future feature (delivery phase to be decided)
- [Partial] **Financial Assistant mobile** — the current development branch includes task input by text,
  voice or image, book checks, eligible income/expense recording after explicit Send, and verified
  Report navigation. Device acceptance is pending. Website and home-screen widget support remain
  [Planned]. Validate the in-app flow before extending it to the signed-in website and an **Open Assistant** action
  in the Android/iOS home-screen widgets. [Shared plan](financial-assistant.md#implementation-plan) ·
  [Platform plan](financial-assistant-platforms.md)

### Known limitations (accepted for now, improvement planned)
- [Planned] **Runway early in the month** — the average-spend fallback counts the current month as a full month,
  so on the first days of a month the runway looks longer than it is ([§6 Financial Runway](budgeting-runway.md#financial-runway-survival-indicator)).
- [Planned] **Weekly chart vs. audit cycle** — the "Weekly" chart uses rolling 7-day buckets over the last 28 days,
  not the user's 7-day audit cycles ([§4.C](reconciliation.md#c-reconciliation--audit-weekly), [§4.D](reporting.md#d-chart--reporting-specifications)), so a chart "week" and a reconciled cycle can cover different
  days.
- [Planned] **Simple ROI** — ROI is total returns ÷ total contributed capital ([§6 Investment Tracking](wallets-investments-debt.md#investment-tracking-lv2-or-vip)): no market
  value, no time weighting, and capital taken back is recorded as a return, which inflates ROI.
