# Financial Assistant development memory

Updated on 2026-12-16 after the user pulled `qltc` into the feature branch and requested
documentation synchronization before further feature updates. The earlier pause is retained below
as history. Read the live branch and code before using any checkpoint as a current state.

## Asset integration on feature/chat-assistant

The chat now exposes the forms' six investment/debt directions. It selects existing positions and liabilities, including synthetic liability groups, and uses the original form use cases. Contribution pairing, current outstanding, currency checks, stable request IDs and verification remain in the write path. Access follows UserLevelStatusEntity, and unavailable operations have no prompt assets or direction tags. Position/loan creation remains in its existing form. Investment returns preserve the existing Thu vào and ROI behavior.

## Chat presentation update on feature/chat-assistant

The user approved the reviewed chat layout and requested implementation on `feature/chat-assistant`. The remote had no branch with that name, so this branch starts at `qltc` commit `b132caae`. SDK files and the parent SDK pointer are unchanged.

The composer has one camera entry opening the existing source sheet, one-to-two-line animated input, internal safe-area padding and no outside side/bottom margins. Conversation messages have no avatar. Short clarifications are lightweight text. Result cards omit the verification heading and today, place the transaction action beside the amount, and retain non-today dates. Expense/income suggestion outlines reuse finance colors. Natural Vietnamese income drafts recognize “Nhận 200K…” and submitted bubbles preserve the original text.

## Current checkpoint (2026-12-16)

- Inspected branch is `feat/financial-assistant`, commit `840f426a` (`refactor UI`).
  The pull/merge from `qltc` is `c92cc497`. The worktree was clean before this documentation sync.
- The mobile route is registered in `app_router.dart`. The Transaction-tab launcher is present in
  `navigation_bar.dart` and follows the bottom bar visibility. The historical disabled notice no
  longer describes this branch. This synchronization changes documentation only.
- Mobile implementation is **[Partial]**, with device acceptance still pending. Website and home-screen
  widget support remain **[Planned]**. A development route does not establish release availability.
- Core SDK checkout and parent pointer agree at `1d4ae999` on `main`. No SDK update is part of this sync.
- Cloud allowance remains 15 calls per device per day, shared by Smart Entry, Report advice and
  Assistant in release builds, with Remote Config override. Debug is uncapped.
- The current work is to reconcile requirements, sequence, roadmap and this memory. The user has
  not requested a new feature change in this step.

## Historical pause checkpoint (2026-12-15)

The statements in this section describe the earlier paused checkout, not the resumed branch above.

- The inspected commit at the pause was `083620b0` (`done/feat/financial-assistant`).
- The branch at the pause was `qltc`; the resumed branch is recorded in the current checkpoint above.
- At the pause, the mobile Assistant was disabled: its launcher was hidden and its route registration
  removed. The user subsequently resumed development, as reflected by the current route and launcher.
- The implementation was retained while requirements used a planned heading and a temporary-disable
  notice. Those historical labels have now been reconciled with the resumed development branch.
- At the pause, uncommitted edits covered navigation, Assistant requirements and sequence, Smart Entry
  docs and `AiQuickEntryConfig`. Check live Git status rather than assuming those edits are still uncommitted.
- Current default cloud allowance is 15 calls per device per day, shared by Smart Entry, Report advice
  and Financial Assistant. Remote Config can override it. Read the current rollout document first.

## Read on resume

- [Requirements index](../BUSINESS_REQUIREMENT.md)
- [Implementation plan](financial-assistant.md)
- [Sequence diagram](financial-assistant-sequence.md)
- [Website and widget plan](financial-assistant-platforms.md)
- [Smart Entry behavior](smart-entry.md)
- [AI rollout and quota](../AI_QUICK_ENTRY_ROLLOUT.md)
- [Transaction rules](transactions.md)
- [Report ranges](reporting.md)

## Agreed behavior

- Standalone chat page opened by a button over the upper trailing edge of the bottom navigation bar.
  The navigation strip reserves its protruding half; transaction form actions remain clear of its touch
  target. Hide it with the bar or keyboard. Rail windows keep the page launcher.
- Text conversation, mic dictation into an editable input, camera capture and gallery input.
- Evidence displayed in chat is a concise text excerpt for all input sources.
- Choosing tags and autofilling a wallet update only the draft. Explicit Send submits the task.
  An explicit record request then proceeds through validation, history checks, creation and read-back.
  Missing required information or ambiguous evidence triggers clarification; lookups remain read-only.
- Duplicate warnings show the existing record once, followed by horizontal edit suggestions.
  Picking a suggestion fills the composer prefix and hides that suggestion row.
- Recheck edits. Continue stays disabled while invalid, unresolved, checking or lookup has failed.
  A request previously blocked by a duplicate proceeds after an eligible edit and Continue.
- Date validation uses the existing yearly Report window. Propose an allowed date locally and ask
  before changing a date. Accepting the proposal avoids another model call.
- Use the existing transaction business path with a stable request ID. Read back and verify stored
  fields before announcing success. View transaction focuses the saved ID in the appropriate Report
  range and reuses the existing edit flow.
- Conversation, draft and pending questions live only in memory. Restarting opens a new conversation.
  Financial write deduplication follows record storage independently of chat history.
- Guidance uses Lottie and wrapping localized text. The information button opens an infinitely
  paging guide bottom sheet while preserving the active chat.
- Follow the same app languages, selected book currencies, AI consent and regional cloud policy
  as Smart Entry. Local Smart Entry parsing currently supports Vietnamese/English with VND.
- Website chat and Android/iOS home-screen widget support are planned extensions. The widget plan
  opens foreground mobile chat. Website recording requires a defined shared book and write/sync path.

## Code and appearance

- Generic chat UI, launcher, suggestions, media input and guides live in
  `shared/cc_micro_features/lib/features/assistant/`.
- Financial interpretation, validation, history, save and verification live in
  `modules/domain_features/lib/features/financial_assistant/`.
- App wiring lives in `lib/presentation/main_navigation/navigation_bar.dart` and
  `lib/core/navigation/config/auto_route/app_router.dart`.
- `modules/theme/lib/presentation/style/prj_style_theme.dart` chooses Assistant artwork.
  Standard uses `assets/icon/ic_chat_assistant_standard.webp`. Pop uses
  `assets/icon/ic_chat_assistant_pop.webp`. Both follow Light/Dark theme.
- Financial chat starts with a greeting bubble and small avatar, using the I05 conversation baseline.
  The older centered hero artwork remains a generic fallback, not the finance page's current layout.
- Back and Info are separate floating controls with no titled AppBar or opaque header strip.
  Initial message space is scroll padding, so messages can scroll below the transparent controls.
- The composer has a fixed two-line editor with internal scrolling, a single-row gradient toolbar
  and a reserved suggestion rail. Changing a question, chip selection or AA visibility keeps its size.
  Tools can shrink to fit narrow widths. Send and Stop share the same position.
- Center the processing label and progress at the draft status inset. Ask one missing-field question
  on one line in amount → category → wallet order. The segmented indicator has three fields and
  half the former width. Do not show a numeric count as the status label.
- Required values are amount, category and wallet. Note is optional. Omitted date defaults to today.
  Explicit dates still follow the Report window, future-date and confirmation rules.
- Missing amount shows CcQuickValueChips using QuickAmountValues and the form's age-based suggestions.
  Insert the selected abbreviated label exactly, such as 100K, preserving the draft.
- Show the currency code read-only at the right of the question/progress area. It uses the same
  book currency setting as currency selection. The Assistant does not open a currency picker here.
- Missing category shows enabled matching categories; missing wallet shows wallet choices.
  The AA row (Change wallet, Change date, Add note) appears only when all required values are filled.
- Each wallet tag can independently expand/collapse its balance without selecting it or changing
  composer height. Load balances through GetWalletBookBalanceUseCase and compare converted amounts.
  For expenses, disable known insufficient balances and allow equality. Income is not filtered by balance.
- Autofill an expense wallet only when exactly two wallets exist, both balances/conversions are known,
  only one is eligible and the wallet is still missing. Never send automatically or replace an
  explicit choice. Unknown balances and conversion failures cannot trigger this autofill.
- Refresh catalog balances after a verified save. Final creation still rechecks live balances.
- Empty notes must not block recording. Missing-field replies preserve known values, ask only for
  unresolved required values and omit the former instruction to look for an example in the Info button.
- A dedicated conditional “check, then record if absent” workflow is outside the approved work.
  Do not treat this as a claim that the lexical intent detector no longer recognizes record words.
- Standard/Pop and Light/Dark apply throughout, using SDK typography, icon packs and app theme tokens.
  Shared composer behavior is approved; separate page-specific I01–I04 redesigns still need review.
- Transaction content scrolls behind the navigation and launcher. Reserve space inside the forms'
  scroll padding. A pinned keypad still reserves the safe area at its viewport edge.

## Verification and next session

Earlier session checks passed 65 language/transaction/Smart Entry tests, 38 layout and voice checks,
and 6 Assistant widget checks including Standard/Pop with Light/Dark at 160% text scale.
These are historical results. Recheck relevant behavior against the current working tree when resuming.
A later development session reported 37 passing Assistant tests and clean analysis of
`domain_features` and `cc_micro_features`, with DI regenerated after adding wallet balance dependencies.
These are also historical results, not a test run against the post-pull tree in this documentation step.
Device appearance and live regional Firebase configuration remain unverified.

On resume, inspect current requirements, diffs and route registration, then follow the user's current
authorized goal. Do not restore the historical disabled state just because the older checkpoint is present.
For further code changes, run the relevant static checks and tests. The user performs manual device testing.
