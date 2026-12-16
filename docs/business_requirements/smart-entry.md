# Smart Entry and suggestions

Current parsing, consent, autofill, previews, suggestions and AI entry limits.

[Business requirements index](../BUSINESS_REQUIREMENT.md)

**Related requirements**

- [Eligibility](access-levels.md)
- [Location privacy](accounts-privacy.md#privacy-location-data)
- [Chat-based recording and its current development status](financial-assistant.md)

## AI Integration

**Availability:** AI Smart Entry requires LV3 or VIP. AI advice in Reports requires VIP. Both require opt-in
consent to share data with Gemini. Smart Entry also supports on-device text parsing for supported inputs.
- **Consent** is opt-in (default off). The user agrees in the AI consent sheet, shown when enabling "Unlock Invest,
  Liability, AI (experiment)", from the Profile "Share data with AI" switch, or by tapping a locked AI feature;
  the user can withdraw it in Profile at any time.
- **Without consent the AI features are locked** under `CcLockOverlay`. Tapping a consent lock opens the
  consent sheet. The Smart Entry control stays locked until the user opts in, even where local parsing is available.
- **Daily limit:** Gemini calls share a default cap of **15 per device per day** across Smart Entry, Report advice
  and the Financial Assistant in release builds. Remote Config
  can change the cap. Debug builds are uncapped. The counter is stored on the device and resets on reinstall.
- **Currency and language:** After the onboarding guideline is complete, the input is offered where cloud parsing
  is enabled or the on-device parser supports the book currency and app language. On-device parsing uses
  Vietnamese/VND conventions, available for Vietnamese and English with a VND book. Other language and
  currency combinations use Gemini when cloud parsing is available. See [rollout and kill switch](../AI_QUICK_ENTRY_ROLLOUT.md).

**Smart Entry (Tăng tốc bằng AI & Logic):**
- **Text**: e.g. "50k cafe" → amount 50,000 and category Cafe. On submit, intent detection can switch to the
  matching tab. The app runs the on-device parser when supported and calls Gemini when consent, remote policy
  and quota permit, subject to the cloud device check. It supplies eligible categories and liquid wallets
  so Gemini can suggest IDs, which the app validates against those lists. When cloud parsing is disabled or
  the quota has been reached, a usable local result can still fill the form.
- **Voice**: OS dictation feeds the same text pipeline. Listening ends after 2 s of silence or 15 s at most.
  When dictation finishes, the recognized text is submitted to the parser.
- **Receipt image**: from camera or gallery, sent directly to Gemini. Up to 5 images per batch; up to 20 transactions per parse.
- **Clear result → editable form**: one entry with a positive amount, a compatible type and a category the form
  accepts fills the form. The user can review and change the fields before tapping **Save**. A missing wallet ID
  leaves the current wallet selection in place.
- **Unclear result or multiple entries → preview**: a preview sheet lets the user correct the amount, category,
  wallet and date. Confirming saves directly on Expense and Income and fills the form on the asset tabs.
- **Time limit**: a cloud call gives up after 30 s (60 s for receipts), so the entry box never stays locked.
- **Safety**: amounts above 500,000,000 are rejected as likely phone or serial numbers; phone numbers and invoice numbers are stripped before parsing.

**Smart Suggestions (no AI call):**
- **Time-based**: 06–10 → coffee/breakfast · 11–14 → eating out · 18–21 → food & drink
- **Location-based**: if the user is within 150 m of a previous expense that has a GPS fix, suggest that expense (LV3 or VIP; what is stored and synced: [§5 Privacy: Location Data](accounts-privacy.md#privacy-location-data))
- **Merchant match (autofill)**: fuzzy match of the typed text (diacritics and punctuation ignored) against past transactions to prefill amount and category
- **Recurring monthly bill**: suggests last month's entry when today is within 3 days of the day it was paid and nothing in that category has been recorded yet this month

**Age-Based Customization:** see [§4.A Category Personalization](transactions.md#a-initialization--setup).

**Smart Budget Setup:**
- [Done] **Expense Estimation**: suggested budget limit = average of the last 3 months' spend in that category
- [Planned] **Income Estimation** by location

**Quick Templates:**
- [Planned] User-defined "fixed cost" templates ("Đổ xăng 50k", "Ăn cơm trưa 35k")
