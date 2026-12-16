# AI quick entry — global rollout

AI quick entry (the text / voice / receipt box on the Transaction page) used to show only for Vietnamese or English
with VND as the primary currency. It now shows in every region the remote policy opens it to.

## Who sees the box

After the onboarding guideline is complete, the box is offered when either condition holds:

1. the cloud AI is on for this device (`ai_quick_entry_enabled`, below), or
2. the on-device parser can read the input: app language `vi` / `en` **and** primary currency VND
   (`QuickEntryLocaleRegistry.supportsLocalParsing`).

The box unlocks for users at LV3 or with VIP (`canUseAiSmartEntry`) after they consent to AI data sharing.

The on-device parser is a Vietnamese/VND dataset (amount shorthand such as `50k`, `.`/`,` as thousands separators,
VN phone numbers). It is deliberately **not** run for other languages or currencies, where it would misread
amounts: there, every entry goes to the cloud model, which already reads any language and currency
(`AiPrompts.smartEntryText`). With the cloud off in such a region, the box is hidden instead of offering a parser
that cannot read the input.

## Remote Config keys (Firebase console)

| Key | Type | Default in the app | Meaning |
|---|---|---|---|
| `ai_quick_entry_enabled` | Boolean | `true` | Cloud AI parsing on / off for this device. |
| `ai_quick_entry_daily_limit` | Number | `15` | Shared cloud AI calls per device per day (Smart Entry, Report advice and Financial Assistant). |

A key that is not defined in the console keeps the app default, so **shipping this build opens the cloud AI to
every region**. To roll out in stages instead, create the keys *before* the build reaches users:

1. `ai_quick_entry_enabled` = `false` as the default value.
2. Add conditions that turn it on, for example:
   - `Country/Region` in Vietnam → `true` (current users keep the feature);
   - `Country/Region` in Korea, Japan, … → `true` as each region is ready;
   - `User in random percentile` <= 10 → `true` for a gradual worldwide rollout.
3. Raise / lower `ai_quick_entry_daily_limit` per condition to control Gemini cost.

**Kill switch:** set `ai_quick_entry_enabled` to `false` (no condition) and publish. Running apps pick it up at
their next launch (the app fetches once per session, 10 s timeout). Where local text parsing is supported, a
usable local result can still fill the form without spending cloud quota. A cloud-only setup hides the box
when cloud parsing is disabled. Receipt parsing requires cloud access.

When Remote Config cannot be reached the app keeps the defaults above.

## Per-language behaviour

| | vi | en | ko | ja | zh |
|---|---|---|---|---|---|
| UI strings | ✓ | ✓ | ✓ | ✓ | ✓ |
| Voice recognizer locale | vi_VN | en_US | ko_KR | ja_JP | zh_CN |
| Hint example amount | in the user's primary currency (`CurrencyDefinition.sampleAmount`) | | | | |
| On-device parser (no cloud) | VND only | VND only | — | — | — |
| Cloud prompt | asks the model to expect the app language | | | | |

The voice locale falls back to another variant of the same language the device offers (`en_GB`), then to the
device default (`QuickEntrySpeechLocale`).

## What happens after parsing

For text and dictation, the app detects intent and can switch to the matching transaction tab, then runs
local parsing where supported. Gemini receives the available category and liquid-wallet IDs and their labels.
A clear single result prefills the editable form. A missing wallet ID leaves the current selection in place.
Unclear or multiple results open a preview. For Expense and Income, confirming that preview can save the entries.
See [Smart Entry requirements](business_requirements/smart-entry.md). The
[Financial Assistant](business_requirements/financial-assistant.md) has a mobile development implementation that
checks history after explicit Send before recording an eligible entry and verifies the saved record in chat.
Its availability is tracked in the [development memory](business_requirements/financial-assistant-memory.md). The
[platform plan](business_requirements/financial-assistant-platforms.md) covers applying the consent
and regional policy to the website and to the app when launched from a home-screen widget.

## Analytics (Firebase Analytics)

Every event carries `language` (app language) and `currency` (primary currency), so each region can be followed.

| Event | Parameters | When |
|---|---|---|
| `ai_quick_entry_parse` | `source` (`text` / `image` / `images`), `outcome` (`success`, `empty`, or the failure reason: `daily_limit_reached`, `cloud_disabled`, `gemini_disabled`, …), `rows` | Each cloud parse attempt. |
| `ai_quick_entry_voice` | `outcome` (`started`, `permission_denied`, `unavailable`) | Each dictation attempt. |

Useful checks after opening a region: success rate per `language`, `empty` rate (the model found nothing — prompt
or locale problem), share of `daily_limit_reached` (limit too low), `unavailable` voice rate (device lacks the
recognizer language).

## Before opening a new region (checklist)

- [ ] Privacy policy and App Store / Play data-safety labels mention that entries and receipt photos are sent to
      Google's Gemini model (see `STORE_PRIVACY_LABELS.md`), in that region's store language if required.
- [ ] Gemini API (Firebase AI Logic) is available and allowed in that country.
- [ ] Local rules on sending financial data abroad (e.g. data-localisation laws) have been checked.
- [ ] Gemini budget alert covers the expected extra calls (`users × daily limit`).
- [ ] Try a few real entries in the language on TestFlight / Play alpha: amounts with the local currency, a
      receipt photo, a dictated entry.
