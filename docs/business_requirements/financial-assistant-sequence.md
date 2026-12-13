# Financial Assistant sequence

Mermaid sequence from input and clarification through automatic recording, verification and Report navigation.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Implementation plan and acceptance checks](financial-assistant.md)
- [Report ranges](reporting.md)
- [Transaction lifecycle](transactions.md)

## Sequence diagram

```mermaid
sequenceDiagram
    actor U as User
    participant C as Assistant chat
    participant A as Assistant
    participant G as Gemini
    participant R as Book repository
    participant T as CreateTransactionUseCase
    participant P as Report page

    U->>C: Open Assistant after app launch
    C-->>U: Start an empty in-memory conversation

    alt Typed message
        U->>C: Type the task
    else Voice or audio
        U->>C: Speak into the composer
        C-->>U: Show editable transcript
    else Conversation image
        U->>C: Attach camera or gallery image and add instruction
    end
    U->>C: Send
    C->>A: Submit task for the current book
    opt Model interpretation is needed and consent permits it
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
        opt Existing or possible duplicate
            A-->>C: Show the existing record and horizontal edit suggestions
            loop User sends revisions while the match is unresolved
                U->>C: Choose a suggestion and complete the text
                C->>A: Submit the revision
                A->>R: Validate and repeat the lookup
                R-->>A: Return current match status
                A-->>C: Keep Continue disabled or enable it when eligible
            end
            U->>C: Tap Continue when enabled
            C->>A: Resume the revised write request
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
        A-->>C: Show verified result and Xem giao dịch
        U->>C: Tap Xem giao dịch
        C->>P: Open Report with verified transaction ID
        P->>P: Use a range containing the transaction and scroll to its row
        opt Editing is allowed
            U->>P: Open the existing transaction editor
        end
    else Verification is pending or the values differ
        A-->>C: Show verification status and keep the same request ID
    end

    Note over U,R: On app exit, discard chat state. Saved transactions remain in the book.
```
