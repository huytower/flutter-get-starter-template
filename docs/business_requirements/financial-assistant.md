# Financial Assistant

Chat inputs and guides, text evidence, duplicate and date checks, automatic recording and planned platform extensions.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Execution sequence](financial-assistant-sequence.md#sequence-diagram)
- [Website and Android/iOS home-screen widgets](financial-assistant-platforms.md)
- [Current entry flows](smart-entry.md)
- [Existing transaction rules](transactions.md)
- [Report ranges and record navigation](reporting.md)
- [Investment and debt forms](wallets-investments-debt.md)
- [Level and VIP access](access-levels.md)

## Mobile implementation status

**[Partial] Mobile development checkpoint, 2026-12-16:** On branch
`feat/financial-assistant`, inspected at `840f426a`, the mobile route is registered and the
launcher is present on the Transaction tab while the bottom bar is visible. The 2026-12-15
disable notice is historical. The merge from `qltc` is `c92cc497`. This records the current
branch implementation; it does not assert a production release. Website and home-screen
widget extensions remain planned. See the [development memory](financial-assistant-memory.md)
for the checkpoint, accepted composer behavior and verification limits.

The implemented mobile Assistant accepts a task in chat, checks the current book and records
eligible income, expenses, wallet transfers, investment contributions/returns and borrow/repay/lend/collect entries through the existing form use cases. A clear request to record a
transaction authorizes that write. The Assistant asks when material information is missing, the result
could duplicate a transaction, or the requested date must change. Other requests stay read-only.
Smart Entry continues to support form autofill and its existing preview flows.

### Implementation plan

1. **Build the chat and guidance.** Open a standalone Assistant page on the app's Light or Dark surface
   through a typed route. Use the Assistant artwork for the Profile's selected Standard or Pop style in
   the launcher. Conversation messages have no avatar. Use the app typography and shared input and suggestion components.
   Support multi-turn text, mic dictation into an editable composer, and conversation screenshots
   from camera or gallery. Tapping an input suggestion fills a template for the user to edit and send.
   Reuse the launcher, chat page, suggestion rail, media composer and guide asset in `cc_micro_features`.
   The finance adapter supplies wording, suggestions, evidence and actions for the current book. Show localized examples as wrapping Flutter text so the full sentence stays visible on
   narrow screens and at large text sizes. Use the same currency catalog and amount formatter as Smart Entry
   for the examples, with the selected book currency and a localized wallet name. The ⓘ action opens a solid bottom sheet with page indicators
   and circular paging in both directions, using 80% of the available screen height. Exactly three pages
   appear: text entry with the Assistant income walkthrough (`assets/lottie/assistant_income_guide.json`),
   Voice, and transaction lookup with `assets/lottie/assistant_lookup_guide.json`. Voice retains text guidance until its Lottie asset is supplied. Fit the full animation
   inside its page, honor reduced motion and pause it offscreen. Closing it preserves the draft, attachments, chat scroll
   position and active task. While a task runs, show a centered processing label and progress in the fixed composer
   toolbar for the actual step, such as reading an image, checking history or recording. Swap in the result as soon as it is ready.

2. **Convert inputs to text and check evidence.** Use the editable transcript for voice/audio and extract
   text from camera captures and gallery images. Evidence shown in chat is a short text excerpt from
   these inputs. Convert the user request into a typed, bounded action within the current book and
   resolve the amount, currency, date and time precision, wallet, category and note where available.
   Use the explicit user request as authority for a write. When consent permits, send only the input
   needed for interpretation to the model. Share Smart Entry's app language mapping, book currency and
   regional cloud policy. Assistant conversation and image interpretation require Gemini. The on-device
   VND parser is available in Smart Entry for Vietnamese and English. Show the evidence excerpt and the result of comparing it
   with history as text messages. Ask for clarification if transcription or extraction is uncertain or
   the source only mentions a future payment. Build known prompts, progress labels, lookup results and
   save notices locally from structured fields.

3. **Validate dates locally.** Use the start of the current `ReportRange.yearly` window through today
   in the book's local calendar as the Assistant's posting window. The Year range covers 12 calendar
   months including the current month. Keep the manual forms' existing date behaviour. When a request
   is older than the start, propose the earliest allowed day and retain the supplied time, amount,
   wallet and note. Show the reason, the revised transaction and a question asking whether to use the
   new date. Build these messages locally after parsing. If the user agrees, run the checks on the revised
   transaction. Reject a future date and ask for a valid date. For today's entries, use the existing
   `EntryDate.recordedAt` policy when comparing the expected persisted timestamp with the saved record.

4. **Check for suspected duplicates and ask for a decision.** Query non-deleted transactions
   in the same local calendar day. Require the same operation, amount in the wallet currency,
   wallet, currency, category and selected investment/loan. When an explicit time is supplied,
   require the same hour and minute; do not use the former 5/15-minute heuristics.
   Locally normalized equal notes (including two omitted notes) can flag a suspected duplicate;
   a missing note does not match an unrelated nonempty note. Semantic comparison of different
   notes is pending explicit authorization to share historical note contents with Gemini;
   it is not enabled by this change.
   Show the existing record with a red **Nghi trùng** badge. Keep notes in the details page.
   Below the card ask whether to record an additional entry, with content-sized **Vẫn ghi**
   and **Hủy bỏ** actions. Confirm re-loads catalog, dates, balances and matching records, then
   uses the existing recording/progress/Stop/read-back flow. Approval covers only unchanged
   records shown in that decision: a new or modified match requires a new confirmation.
   Cancel removes the suspect card, question and actions without changing stored transactions.
   Errors block writes and offer retry. Read-only lookup uses the same card without a duplicate decision.

5. **Record once and verify the stored result.** For a valid request with no match, record automatically.
   For a suspected duplicate, proceed only after explicit **Vẫn ghi** confirmation and the final checks.
   Recheck account scope, date, duplicate status, wallet, category, currency and balance before writing.
   Use `CreateTransactionUseCase` for income/expense, `CreateInvestmentTransactionUseCase` for contributions/returns, and `RecordLiabilityPaymentUseCase` for borrow/repay/lend/collect. Preserve the normal post-save refresh, guideline and expense budget effects. Generate
   a stable, account-scoped request ID for the write and make a retry recover the same transaction.
   Read the result back by transaction ID and compare the stored fields against the expected persisted
   values, including any normal date or currency conversion. A retry must check for its own prior write
   before treating a matching record as a duplicate. Confirm success in chat only after verification.
   When verification is unavailable, report that state and retry verification with the same ID.

6. **Open the verified transaction in Reports.** Scroll to the matching row, set its text to w600 and
   give it a theme-aware black shadow at 30% opacity. Expand only its day group and initially collapse
   every other day. A missing transaction ID keeps the normal recent-day expansion.  Make **Xem giao dịch** pass the verified transaction ID to
   the typed Report route. Keep the selected range and period if they include that transaction. Otherwise
   load the smallest eligible range among **28 days**, **3 months** and **Year**, using the Report range
   calculations. Ensure the relevant wallet and type filters allow the target to be shown for this
   navigation. After `ReportDailyList` loads, scroll to the transaction by ID. Reuse `EditTransactionSheet`
   and `QuickEditTransactionSheet` when the existing edit and reconciliation rules permit editing.

7. **Support Assistant on the website [Planned].** Add chat to the signed-in dashboard and adapt typing,
   microphone dictation, image upload and camera capture to browser capabilities. Apply the same date, duplicate,
   automatic recording and read-back rules. Resolve web/mobile book access, authoritative writes and sync before
   enabling website recording. Follow the [website implementation plan](financial-assistant-platforms.md#website).

8. **Support Android and iOS home-screen widgets [Planned].** Add an **Open Assistant** action that routes into
   the existing mobile page. Capture and send requests from the foreground chat. Follow the
   [widget implementation plan](financial-assistant-platforms.md#android-and-ios-home-screen-widgets).

### Accepted composer baseline (I05)

Use the previous rounded card style without chat tails. Preserve the existing page and card colors, without adding avatars. During every active request stage, show a transient three-dot Assistant card in the conversation alongside the composer stage label. Remove it when the request completes, stops or fails. The three dots pulse from 0.6× to 1.2× and back over a repeating 1200 ms cycle, staggered with intervals 0–0.6, 0.2–0.8 and 0.4–1.0. Use the same three gradient colors as the composer toolbar, including its Dark-mode adjustment, with responsive 12 dp dots and SM spacing. Other hosts without a composer gradient fall back to theme error/warning/success colors. Keep card layout fixed while scaling the dots; disable animation when reduced motion is enabled.

From first open, show the greeting as lightweight Assistant text without an avatar and the guided
composer with three unfilled required fields. Load the local wallet and category suggestions independently of any save.
After an entry is read back and verified, show a compact result card. Existing transactions returned by duplicate checks or read-only lookup use the same amount/category/wallet card and icon-only navigation action. A suspected match has a red badge at the card's upper right, with its confirmation question and compact actions below the card. Use the existing SM vertical padding token and XS gaps between its rows, while preserving the transaction action touch target. Use 92.4% of the available chat width for transaction cards, aligned to the start edge. Put an icon-only chevron action at the right of the amount on the same row, retaining the localized View transaction tooltip and accessibility label. Omit the “recorded and verified” heading. In the second row, align the category or selected asset to the left, and the wallet followed by date/time to the right. Keep all metadata on one row, scaling down together only when the available width is insufficient. Use the existing muted gray at 75% opacity for this row and the transaction link. Use the theme-aware expense/income accent for the amount. Hide the calendar icon and date/time for transactions on today's local calendar day; show localized date and time for other days. Keep notes and secondary details in the transaction detail view. Keep the conversation in view while the user drafts the next message. Floating Back
and Info buttons float independently inside the safe area. The Assistant route supports a left-edge
swipe to go back, using the route's interactive Cupertino transition without taking gestures from
horizontal suggestions or the Info pager. Back, Info and the composer Send/Stop action have transparent backgrounds and retain 30% of the theme's soft shadow. Category and wallet chips build natural draft sentences, such as “Nhận 200K Tiền trợ cấp vào ví Tiền mặt” or “Chi 50K Ăn uống bằng ví Tiền mặt”, while retaining the original typed text and accepting older labelled drafts. Reserve initial message spacing with
scroll padding, so scrolled messages pass beneath the transparent controls area without a fixed header strip.

The composer shows a compact status strip above the editor. It counts only the three required
fields: amount, category and wallet. The label asks one question on one line, in amount → category → wallet order.
Amount accepts the Vietnamese “số tiền là” prefix and k notation. Category and wallet tags append
the selection to the same draft without sending. Selecting any suggestion or quick-value tag fills the editor without focusing it and dismisses the soft keyboard. Only a deliberate tap on the editor opens the keyboard for typing. Show the Change wallet, Change date and Add note
row only after all three required fields are complete. While asking for the amount, use the same
reserved row for CcQuickValueChips, labelled by QuickAmountValues with the draft currency and the
expense form age-based suggestions. Render the abbreviated amount without a currency symbol and
insert exactly the chosen chip label (for example 100K) into the existing draft without sending. Hide it again if a required field is removed.
Change wallet opens an adaptive bottom sheet with the shared picker frame. Each wallet row uses
CcOptionTile, matching currency selection: style-aware wallet icon in the leading circle, wallet
name in the center and current balance in the wallet currency at the right. Insufficient expense
wallets remain disabled and visually muted.
Wallet tags have an independent expand/collapse control for the current balance in the wallet currency.
Use GetWalletBookBalanceUseCase rather than the opening balance. For expenses, disable choices whose
known balance, converted to the draft currency, is below the amount. Equality remains selectable.
If exactly two wallets exist, both balances are known and only one covers the expense, fill that wallet
in the draft automatically. Do not submit automatically or replace an explicitly selected wallet.
Income choices are unaffected by balance. Unknown balances or conversion failures never trigger autofill.
Refresh balances after a verified save; final recording still rechecks the live wallet balance. Wallet recognition also accepts “bằng tiền mặt”
and “bằng tài khoản <name>”. The amount question displays the current currency code (VND, USD, etc.) read-only at the right
edge of its two-row question/progress area, using the same book setting as currency selection.
Note is optional. An omitted date defaults to today, while an explicit date still follows the date checks. The same strip reports
the current processing step after sending, centered vertically and aligned with the draft label and indicator. The mobile finance chat has no Camera/Gallery action or photo guide; it accepts typed text and microphone dictation. Quick Entry and transaction forms retain their image inputs. The reusable chat component still supports images for other hosts. This replaces the earlier mobile photo-entry baseline. Dictation sits beside the shared Send/Stop position. While the microphone is actively listening, replace the draft question with the localized Listening label and adjacent pulsing dots; keep the required-field indicator updating from each transcript. Fill the editor with partial and final speech without opening the keyboard or submitting. After dictation stops, restore the draft question/ready label. Only an explicit Send starts the AI request. Stop can end dictation or cancel a request before recording begins. The editor
starts at one line and smoothly grows to two lines when its text wraps, then scrolls internally, and suggestion tags update the visible draft before the user sends.
The toolbar stays in one row and the tools scale down to fit narrow widths. Reserve the suggestion
rail height even when it is empty. Selection changes keep the editor and Send/Stop stable unless the input itself wraps to another line.
The editor has no input outline in any state. When text is present, show Clear then Copy controls inside the input using existing design-system buttons. Clear resets the draft and its required-field progress; Copy writes the complete text to the clipboard. Both stay disabled while input is locked, listening or processing. Expense and income suggestion pills reuse the existing blue and green accents with a 0.5 logical-pixel outline at 50% opacity. Tools use
the same bouncing icon-button primitive as transaction forms. Explicit labelled wallet, date and note
values are preserved before validation. Missing-field replies list only unresolved required values,
without directing the user to the Info button.

The guided composer has no outer left, right or bottom margin. Keep internal padding and safe-area protection, including when the keyboard is open. Short clarification replies use lightweight text rather than a transaction result card. Preserve the submitted natural-language sentence in the user's bubble. The draft and Assistant reply carry the interpreted fields. Vietnamese income drafts also recognize “Nhận 200K tiền trợ cấp vào ví Ngân hàng.”

Verify I05 first with an empty conversation, then with a recorded entry and a new two-line draft. Check the floating buttons, theme artwork,
progress and tag edits in Light/Dark × Standard/Pop. Open the confirmed entry in Reports by its ID.
The I05 visual baseline and shared amount/category/wallet progression have been approved in development.
Further page-specific redesigns require a separate review. Device appearance still needs manual verification.

### Investment and debt entry

The composer adds six direction tags using the translated labels from InvestmentForm, BorrowForm and LendForm. Selecting a tag edits the draft without sending it. Guide amount, investment position or liability, and liquid wallet. Reuse the forms' investment/liability quick amounts and show the current balance or outstanding amount on the selection rail.

Investment requires LV2 or VIP. Borrow and lend operations require LV3 or VIP. Hide unavailable direction tags, omit their selectable assets from the prompt, and recheck the live gate before writing. Income/expense retain their existing access.

Select an existing investment position or liability, including the synthetic liability groups supplied by GetLiabilityBalancesUseCase. Creating a position or loan still uses its existing form. Ask for a selection when a name is missing or ambiguous. Borrow/repay use borrow-direction liabilities. Lend/collect use lend-direction liabilities. Settled liabilities cannot be repaid or collected again, but may receive another borrow/lend leg.

Contribute records the linked liquid out-leg and position in-leg. Return uses the existing Thu vào type and ROI semantics, including its current principal-withdrawal limitation. Borrow and collect credit the liquid wallet. Repay and lend debit it. Preserve the forms' currency conversion and wallet-balance checks. Reload outstanding before a settlement and reject an amount above it. Abort on unavailable conversion instead of persisting an unconverted amount in another currency.

Retries reuse the request transaction ID. Verify the contribution's companion leg, position link and converted amounts before reporting success. Never duplicate a surviving leg when verification is incomplete. Cancellation before a write leaves balances unchanged, and cancellation between contribution legs rolls back the first leg. Duplicate checks distinguish the selected position or loan. Lookup excludes the mirror investment leg.

### Reuse in other Flutter projects

**[Done] Shared chat UI.** The public `cc_micro_features` export provides `CcAssistantPage`,
`CcAssistantViewState`, `CcAssistantMessage`, `CcAssistantComposerOptions` and
`CcAssistantLauncher`. The shared page owns the editable draft, focus and scrolling. It
renders messages and actions supplied by the host and forwards explicit Send through `onSend`.
Hosts choose their supported inputs. The finance route currently enables text and dictation.
Image input is available to hosts that enable it.

`FinancialAssistantPage` adapts `AssistantConversation` to this API. The conversation belongs to
`domain_features` because it manages the current book and account, interprets financial requests
and coordinates validation, duplicate checks, recording and read-back. Finance also provides
its own record cards, labels and Report navigation. The
[execution sequence](financial-assistant-sequence.md#sequence-diagram) describes that host's workflow.

**[Planned] Verify integration in a second project.**

1. Include `cc_micro_features` and its shared workspace dependencies in the consuming Flutter
   project. Import `package:cc_micro_features/export_micro_features.dart` and initialize the
   host's localization with `CcMfTranslations`.
2. Wire the host's speech capability and `onSend`, and map its in-memory conversation and actions
   to `CcAssistantViewState`. Supply domain-specific prompts, error actions and navigation in that
   host. Use the existing parcel-tracking widget test as the smallest example.
3. In the consuming project, verify draft editing, explicit Send, progress and reply rendering,
   retry as supplied by the host, and a fresh conversation after closing and reopening the route.
   Verify that the dependency graph excludes the finance app modules. For changes to the shared
   API, rerun the shared Assistant tests and the finance conversation and page regressions.

Extract additional conversation logic only when a second implementation identifies behavior
common to both hosts and expressible through the shared package's project-blind types.

### Conversation lifetime

Keep messages, drafts, evidence and pending questions in memory in the current app or browser session.
Assistant opens an empty conversation after the app restarts or the website page reloads or reopens,
whether the last task was finished or unfinished. A widget follows the mobile session rules. Saved
transactions remain available in Reports. Records needed for deduplication follow the transaction lifecycle.

### Acceptance checks

- Exercise all six asset directions through tags, typed requests and follow-up selections. Verify that the liquid wallet and selected position/loan IDs persist through date corrections.
- Test LV1, LV2, LV3 and VIP. A request with valid model-supplied IDs must still fail if the operation is locked.
  Locked suggestion chips stay visible with the same dimmed content and centered lock overlay as the Transaction header. Tapping them must leave the draft unchanged; unlocking restores the normal chip.
- Verify contribution pairing, currency amounts on both legs, a failed mirror write, retry after a partial result, cancellation, and unambiguous selection.
- Verify live outstanding for repay/collect, insufficient funds for contribute/repay/lend, and failure without a financial write when currency conversion is unavailable.


- With an empty editor, verify one line. Type past its wrap point and verify a smooth expansion to two lines, then clear it and verify it shrinks. Repeat with reduced motion.
- Verify one camera button, camera/gallery source selection, cancellation without losing the draft, and no separate gallery toolbar button.
- Send a natural sentence and verify its original text is preserved. A short missing-field question remains lightweight.
- Verify the result has no verification heading, its action shares the amount row and opens the correct transaction, and only non-today dates are visible.
- Verify expense/income tag outlines use the existing blue/green colors at 0.5 logical pixels and 50% opacity.

- On this development branch, verify the launcher and registered route against the current availability
  notice. Do not apply the historical disabled-state expectation to the resumed implementation.
- With no note or date, supply amount, a valid category and a valid wallet. Expect an eligible request
  to use today and an empty note, without asking for either optional field.
- Select a 100K chip. Expect exactly 100K in the existing input and the next single-line question
  “Danh mục?”. Selecting category then wallet completes the same draft without sending it.
- Verify the AA row stays hidden until all three required fields are recognized. Missing amount shows
  quick-value chips in the reserved row; missing category or wallet shows the corresponding choices.
- Toggle each wallet balance without selecting the wallet or shifting the composer. For an expense,
  insufficient wallets are disabled, exact balance is allowed, and unknown balances do not cause autofill.
  With exactly two wallets and only one known eligible choice, autofill that choice without sending.
  Income wallet choices are unaffected by expense-balance filtering.
- During processing, keep the label and indicator centered at the same left inset as the draft status.
  Scroll messages under the transparent Back/Info area without a fixed header strip clipping them.

- On bottom-bar windows, dock the launcher over the upper trailing edge of the navigation bar.
  Include its protruding half in the navigation inset so transaction forms can scroll clear of it.
  Verify separate taps on Assistant, navigation destinations and the Borrow form's More details ticket.
  Hide the launcher with the navigation bar or keyboard. Rail windows retain the page launcher.
- Switch Standard/Pop and Light/Dark independently in Profile. Verify the launcher and chat artwork,
  readable messages, and the shared input and suggestion layouts at larger text sizes.
- In Vietnamese, English, Korean, Japanese and Chinese, verify that the chat and guide are localized and
  that an explicit request can record a transaction. A history question must stay read-only in each language.
  Switch the book among VND, USD, EUR, JPY, KRW and CNY and verify the guide examples and recorded amount.
- Send a clear expense or income by typing, dictation and image attachment. Verify one saved record and the
  same ID in the chat result and the Report row. A request to check history alone must leave the book unchanged.
- With the book date fixed at **13/12/2026**, submit `Chi 85.000 đ lúc 12:15 ngày 12/12/2020, ví Tiền mặt,
  ghi chú đi ăn trưa`. Expect a local proposal for **12:15 on 01/01/2026**. Declining leaves the book unchanged.
  Accepting checks the revised date for duplicates and records it if eligible, with no second model call.
- Test duplicate candidates from typed text and voice dictation. Verify the 92.4%-width result card,
  red suspected-duplicate badge, category at the left and wallet/date-time at the right, without a note.
  **Record anyway** must recheck the current candidates, show the existing progress/Stop state and write
  once after confirmation. A new or changed candidate requires confirmation again. **Cancel** removes
  the pending card, question and both actions without writing. Stopping during recheck must not write.
- With draft text present, verify Clear resets the text and required-field progress, and Copy places the
  complete text on the clipboard. Neither action requests keyboard focus. Both are unavailable while
  the editor is locked for listening or processing.
- Test rapid retries, a session change during the task and interruption after the write but before read-back.
  Verify that no retry creates an extra record and that the chat status matches what has been verified.
- Open a saved transaction in each Report range, including a previously selected reporting period that
  excludes it. Check that editable rows open the existing editor and reconciled records keep their edit lock.
- Open the ⓘ guide while the composer has text and an attachment. Swipe in both directions across the
  wrap point, verify no text clipping and close the sheet without losing the draft or interrupting the task.

- Exit and relaunch after both a completed and an unfinished conversation. Verify the chat opens empty
  and that any previously saved transaction still appears in Reports.
- For the planned extensions, run the [platform acceptance checks](financial-assistant-platforms.md#acceptance-checks)
  for browser capability fallback, authenticated book access, cross-client deduplication and widget routing.

This milestone covers user-initiated tasks in the foreground Assistant. Routine scheduling, long-term memory,
external-app actions and real payments are outside this milestone.

Lookup uses the existing guided composer for Date → Transaction type → Category. Date choices include Today, Yesterday, a date picker and Whole book. Category includes an explicit All categories option. Suggestions never submit automatically. Explicit amount and wallet constraints remain optional to support the two requested examples. Lookup ignores note semantics and time-window filtering. The chat retains at most five transaction result cards. The Info lookup page plays `assets/lottie/assistant_lookup_guide.json`, showing both Today/Expense/85,000/Cash and Whole-book/Income/200/VCB salary examples.
