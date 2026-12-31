# Financial Assistant sequence

Mermaid sequence for mobile chat and planned website and widget entry, through recording and Report navigation.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Implementation plan and acceptance checks](financial-assistant.md)
- [Website and widget platform plan](financial-assistant-platforms.md)
- [Report ranges](reporting.md)
- [Transaction lifecycle](transactions.md)

## Asset recording

Use the same investment and liability commands as the manual forms. Immediately before an asset write, recheck level/VIP access and reload outstanding for a settlement. A contribution creates its linked pair, then verification reads both records. Retry reads the stable request ID and never repeats a completed financial write. A return or debt direction creates its single liquid-wallet leg and verifies its selected position/loan link.

## Chat presentation

On `feature/chat-assistant`, the user submits a natural-language sentence unchanged. The mobile finance composer accepts text and microphone dictation, with no Camera/Gallery action or photo guide; image branches below describe future or other-host capability. Draft parsing can describe the recognized fields without replacing the user's conversation bubble. Results use rounded cards without tails; greetings and clarifications stay lightweight text. While a request is active, show a transient bot card with three staggered pulsing dots (static for reduced motion) and remove it when the request completes, stops or fails. Suggestion selections update the draft without opening the soft keyboard; tapping the editor opens it. Saved results, duplicate matches and read-only lookup matches share the same detailed transaction card; duplicate warnings stay separate and never imply a new write. The card uses 92.4% of the available chat width, with the amount and icon-only transaction action on the same row. The metadata rail places category/asset at the left and wallet then date/time at the right, keeping the metadata on one row and scaling it down together when necessary. Hide the calendar icon and date/time for today's local calendar day; display them for other dates. Notes remain in the details page. The link still navigates by verified transaction ID and date.

The Info sheet uses 80% of the available screen height and exactly three pages: Text (the Assistant
income Lottie walkthrough), Voice, and transaction lookup (the Assistant lookup Lottie walkthrough).
Voice uses text guidance until its Lottie file is supplied. Opening a verified transaction scrolls Reports to its row, marks that row with
w600 text and a 30% black theme shadow, and expands only the matching day group.
Paging wraps in either direction. The animation fits within the page, respects reduced motion and pauses
when its page is inactive. Dismissing the sheet preserves the composer draft and current request.

## Sequence diagram

The mobile route and Transaction-tab launcher are present on `feat/financial-assistant` at
`840f426a` (2026-12-16). The 2026-12-15 disablement is historical. This sequence describes the
current development implementation; the website and home-screen widget entry branches remain planned.
See the [development memory](financial-assistant-memory.md) before continuing work.

```mermaid
sequenceDiagram
    actor U as User
    participant W as Android/iOS widget
    participant E as Platform entry
    participant C as Assistant chat
    participant A as Assistant
    participant G as Gemini
    participant R as Book repository
    participant T as Transaction form use cases
    participant P as Report page

    alt Android or iOS app
        U->>E: Tap Assistant at the bottom navigation edge (page launcher beside a rail)
    else Signed-in website (planned)
        U->>E: Open Assistant from the dashboard
    else Android or iOS home-screen widget (planned)
        U->>W: Tap Open Assistant
        W->>E: Open the mobile Assistant route
    end
    E->>E: Resolve current session and book access
    break Access needs to be resolved
        E-->>U: Show the applicable access or sign-in flow
    end
    E->>C: Open the Assistant page
    opt New app session or browser page
        C-->>U: Show greeting bubble and fixed composer with three required fields
        C->>R: Load allowed wallets, categories, investment positions and liabilities
        R-->>C: Update suggestions for the current account
    end

    Note over C,A: Require amount, liquid wallet and category or selected position/loan; enforce form level/VIP gates
    loop Complete the unsent draft
        C-->>U: Ask only the next missing field on one line
        U->>C: Type or select amount, category/asset/loan or liquid wallet
        C-->>U: Keep the selected abbreviation and update indicator in place
        Note over U,C: Locked suggestions use the Transaction header's dimmed lock overlay and cannot change the draft
    end
    Note over U,C: Amount shows quick chips and read-only currency; AA edits appear only when complete
    opt Choosing an expense wallet
        C->>R: Read current wallet balances and convert for comparison
        R-->>C: Known balances or unavailable values
        C-->>U: Expand/collapse balances; disable known insufficient wallets
        opt Exactly two wallets, one eligible, both balances known
            C-->>U: Fill eligible wallet in draft, awaiting explicit Send
        end
    end
    alt Typed message
        U->>C: Type the task
    else Voice or audio
        U->>C: Speak into the composer
        C-->>U: Show Listening with pulsing dots
        C-->>U: Fill editable transcript and update required-field steps
        Note over U,C: Stopping or finishing dictation never submits; wait for explicit Send
    else Conversation image
        U->>C: Attach a capture or select an image and add instruction
    end
    U->>C: Send
    C->>A: Submit task for the current book
    Note over A,R: Mobile uses its book repository. Web recording requires the authorized shared book service.
    opt Model interpretation is needed and consent and policy permit it
        A->>G: Interpret the request and transcribe or extract relevant text if needed
        G-->>A: Structured intent and text excerpt
    end
    opt Text evidence is available from voice/audio, camera or gallery
        A-->>C: Show a short excerpt as a text message
    end
    opt Required details or evidence are unclear
        A-->>C: Ask for the missing detail
        U->>C: Clarify
        C->>A: Continue the same task
    end
    break Details remain unresolved or the task is cancelled
        A-->>C: Keep the book unchanged
    end
    alt Requested date is earlier than the Year range
        A->>A: Calculate the earliest allowed date locally
        A-->>C: Explain and ask whether to use the proposed date
        U->>C: Accept the proposed date or provide a different date
        C->>A: Update the request
    else Requested date is in the future
        A-->>C: Ask for a valid date
        U->>C: Provide a revised date
        C->>A: Update the request
    end
    break Write date is still invalid or the user declines
        A-->>C: Leave the transaction unsaved
    end

    opt Resuming an attempt with a request ID
        A->>R: Find any record already written for this request
        R-->>A: Existing transaction ID or no earlier write
    end
    alt No earlier write for this request
        A->>R: Check transaction history for the resolved date
        R-->>A: Return lookup outcome
        break Lookup failed
            A-->>C: Offer retry without writing
        end
        break Read-only request
            A-->>C: Show the result and matching record if found
        end
        opt Suspected duplicate with matching structured fields and notes
            A-->>C: Show 80%-width card with red badge, question and compact actions
            alt User taps Cancel
                U->>C: Cancel
                C->>C: Remove suspect card, question and actions
                C->>A: Discard pending request without a write
            else User taps Record anyway
                U->>C: Confirm additional record
                C->>A: Resume using existing progress and Stop flow
                A->>R: Reload and validate the proposal and matching record snapshots
                R-->>A: Current matches
                Note over A,C: A new or modified match needs a new user confirmation
            end
        end
        break User cancels or the proposal remains blocked
            A-->>C: Leave the transaction unsaved
        end
        A->>T: Recheck and create once with the stable request ID
        T->>R: Persist through the existing transaction path
        R-->>T: Return write result
        T-->>A: Return transaction ID or failure
    else Retry after an earlier write
        A->>A: Reuse its transaction ID for verification
    end
    break Write was rejected
        A-->>C: Show the reason without a success message
    end
    A->>R: Read the saved transaction by ID
    R-->>A: Return saved values or a verification failure
    alt Saved values match
        A-->>C: Show verified result as a chat message with Xem giao dịch
        opt Draft another request in I05
            C-->>U: Show the compact composer below the conversation
            U->>C: Type or choose a suggestion
            C-->>U: Update draft text and field progress in place
            Note over U,C: Only Send submits the new draft
        end
        U->>C: Tap Xem giao dịch
        C->>P: Open Report with verified transaction ID
        P->>P: Use a range containing the transaction and scroll to its row
        opt Editing is allowed
            U->>P: Open the existing transaction editor
        end
    else Verification is pending or the values differ
        A-->>C: Show verification status and keep the same request ID
    end

    Note over U,R: On app exit or browser page reload or close, discard chat state. Saved transactions remain in the book.
```

Lookup uses the existing guided composer for Date → Transaction type → Category. Date choices include Today, Yesterday, a date picker and Whole book. Category includes an explicit All categories option. Suggestions never submit automatically. Explicit amount and wallet constraints remain optional to support the two requested examples. Lookup ignores note semantics and time-window filtering. The chat retains at most five transaction result cards. The Info lookup page plays `assets/lottie/assistant_lookup_guide.json`, showing both Today/Expense/85,000/Cash and Whole-book/Income/200/VCB salary examples.
