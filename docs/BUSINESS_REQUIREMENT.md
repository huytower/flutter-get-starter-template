# Business Requirement - Personal Finance Management (Sổ Sách Xịn)

> **How to read this document.** It describes what the app does today, verified against the code, plus what is
> still planned. Each roadmap item carries a status:
> **[Done]** implemented · **[Partial]** implemented with gaps described inline · **[Undone]** required but not
> implemented yet (a known gap to close) · **[Planned]** a future feature, no code yet.
> When behaviour in the app and this document disagree, treat it as a bug in one of them and fix it.

## Context for AI agents

1. Open the full topic that matches the task. Use summaries to choose files.
2. Follow **Related requirements** and inline rule links when the change crosses a feature boundary.
   Check relevant constraints, exceptions and acceptance cases before editing.
3. Record the selected file paths when handing work off. If a linked file is unavailable, request its
   content before relying on its rules.

For Assistant work, open the [implementation plan](business_requirements/financial-assistant.md) and
[sequence diagram](business_requirements/financial-assistant-sequence.md) together. For the website or
Android/iOS home-screen widgets, also open the [platform implementation plan](business_requirements/financial-assistant-platforms.md).
Changes to saving or opening a recorded transaction also use the [transaction rules](business_requirements/transactions.md)
and [reporting ranges](business_requirements/reporting.md).

## Requirements by topic

| Topic | Summary | Original sections |
|---|---|---|
| [Application security](business_requirements/application-security.md) | OWASP-based Android/iOS controls and verification, with Flutter Web requirements planned for later. | Security integration |
| [Product overview and roadmap](business_requirements/product-roadmap.md) | App scope, delivery phases, release blockers and accepted limitations. | §§1–2 |
| [Access and level progression](business_requirements/access-levels.md) | Feature gates, VIP and guest access, onboarding requirements and LV1–LV3 progression. | §§3, 8 |
| [Onboarding and transactions](business_requirements/transactions.md) | Initial setup, transaction types, entry, edits, soft deletion and closed-period rules. | §4.A–B |
| [Reconciliation and audit](business_requirements/reconciliation.md) | Weekly audit cycles, actual balances, adjustment slips, reminders and undo. | §4.C |
| [Reporting and chart ranges](business_requirements/reporting.md) | 28-day, three-month and yearly charts, report filters, daily entries and edit access. | §4.D |
| [App architecture, data and presentation](business_requirements/app-architecture.md) | Packages, local storage and sync, interface conventions, themes, localization and data schema. | §§5 (technical), 10 |
| [Accounts, authentication and privacy](business_requirements/accounts-privacy.md) | Profile, sign-in, location data, privacy declarations, account deletion and legal actions. | §5 (accounts and privacy) |
| [Budgeting and financial runway](business_requirements/budgeting-runway.md) | Budget limits, warnings, fixed costs, runway calculations and the planned Financial Freedom Index. | §6 (budgets and runway) |
| [Wallets, investments and debt](business_requirements/wallets-investments-debt.md) | Wallet types and lifecycle, debt and lending, investment ROI and Emergency Fund access. | §§6 (assets and liabilities), 9 |
| [Transaction categories](business_requirements/categories.md) | Category types and groups, age-based defaults and the transaction entry selector. | §7 |

[Chat Assistant development memory](business_requirements/financial-assistant-memory.md) records the
historical 2026-12-15 pause, the resumed 2026-12-16 branch checkpoint and requirements to retain.

## AI Integration

[Smart Entry and suggestions](business_requirements/smart-entry.md) covers current parsing, autofill, previews and AI limits.

### Financial Assistant mobile [Partial]

- [Shared implementation plan and acceptance checks](business_requirements/financial-assistant.md) cover chat inputs,
  evidence, required-field guidance, duplicate checks, dates, recording after explicit Send and
  verified Report navigation. Mobile code is present on the current development branch; see the topic
  for availability and device-verification status.
- [Website and Android/iOS home-screen widgets](business_requirements/financial-assistant-platforms.md) **[Planned]**
  adds browser chat in the signed-in dashboard and a widget entry point into the mobile Assistant.

#### Sequence diagram

[Financial Assistant sequence](business_requirements/financial-assistant-sequence.md) traces the mobile flow through verification and Report navigation, with planned website/widget entry branches.
