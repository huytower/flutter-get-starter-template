# Financial Assistant development memory

Saved on 2026-12-15 at the user's request. Development is paused for later continuation.

## Current checkpoint

- Latest inspected commit is `083620b0` (`done/feat/financial-assistant`).
- Current branch at this checkpoint is `qltc`. Inspect the live branch and worktree before resuming.
- The mobile Assistant is temporarily disabled. Its launcher is hidden and its route registration is
  removed. Preserve that disabled state until the user asks to resume or re-enable the feature.
- Implementation remains in the repository. The requirements still use a planned heading, with an
  explicit temporary-disable notice. Use that notice and the code to understand current availability.
- There are uncommitted edits to navigation, Assistant requirements and sequence, Smart Entry docs
  and `AiQuickEntryConfig`. Preserve them when resuming.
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

- Standalone chat page opened by a floating button above and clear of the bottom navigation bar.
- Text conversation, mic dictation into an editable input, camera capture and gallery input.
- Evidence displayed in chat is a concise text excerpt for all input sources.
- A clear user request to record income or expense authorizes automatic recording after validation
  and history checks. Missing information or ambiguous evidence triggers clarification.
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
- Chat welcome centers the artwork, then uses a faint watermark behind messages. Reuse SDK typography,
  spacing, `CcInputBarLayout`, `CcFormLabel` and horizontal fade suggestions.
- Transaction content scrolls behind the navigation and launcher. Reserve space inside the forms'
  scroll padding. A pinned keypad still reserves the safe area at its viewport edge.

## Verification and next session

Earlier session checks passed 65 language/transaction/Smart Entry tests, 38 layout and voice checks,
and 6 Assistant widget checks including Standard/Pop with Light/Dark at 160% text scale.
These are historical results. Recheck relevant behavior against the current working tree when resuming.
Device appearance and live regional Firebase configuration remain unverified.

On resume, inspect current requirements, diffs and route registration, then confirm the user's next
development goal. Follow repository instructions for static checks and manual device testing.
