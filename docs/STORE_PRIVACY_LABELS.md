# Store privacy declarations — answers to enter

What to fill in **App Store Connect → App Privacy** and **Google Play Console → App content → Data safety**
for Sổ Sách Xịn. These forms live in the store consoles, not in the repository: this file is the source of truth
for the answers, kept in step with `assets/legal/privacy_policy.html` and [the account and privacy requirements](business_requirements/accounts-privacy.md).
Update all three together whenever the app starts or stops collecting something.

Last checked against checkout `da642758`: 1 January 2027. **The corrections and open checks below
override the legacy tables where they differ.** This is a repository guide; neither store privacy
form nor the public policy page was submitted by this documentation update.

## Current-code corrections and release checks

- **Coarse / Approximate Location: collected.** Currency detection alone keeps its country code
  locally, but Google Analytics derives general geography from IP addresses independently of GPS
  permission. Include Analytics; include App Functionality where SDK regional configuration uses it.
  Account-linked analytics requires linked disclosure. Do not copy the legacy No answers below.
- **Precise Location: collected, optional, linked, App Functionality.** FINE + COARSE remain in the
  Android source manifest; no BACKGROUND permission. `findNearbyExpenseMatch` returns one nearest
  historical expense within 150 m. Coordinates attached to expenses are stored in Hive and synced to
  signed-in Firestore. This is local matching and does not send GPS to Gemini. No reviewed custom
  event establishes GPS use for Analytics. The match radius does not guarantee 150 m GPS accuracy.
- **Voice: provider review required before the final Audio Data answer.**
  `CcSpeechToTextRecognizer` uses the platform recognizer without forcing `onDevice: true`.
  The app handles transcripts and has no recording-file upload pipeline here; OS/provider recognition
  can still process audio remotely. Do not claim that audio never leaves the device. Resolve provider
  collection/retention and Apple's collection definition before choosing Yes/No. iOS purpose strings
  currently promise on-device processing and must be reconciled before the next release.
- **Analytics purposes must describe data actually used.** `QuickEntryAnalytics` logs source,
  outcome, row count, language and currency. Voice-use events are App Interactions, not evidence of
  Audio Data Analytics. Row counts are not evidence of financial-content Analytics. Login sets a
  Firebase Analytics User ID; no custom email/phone Analytics use was established. Apple's supplied
  screenshots show Analytics for email/phone, financial info, precise location and audio; verify those
  purposes rather than copying them to Google. Commit `da642758` changes reconciliation/report UI;
  its title "add tracking" does not establish new analytics.
- **AI text/photos: collected when sent; do not assume ephemeral or unlinked.** Prompts carry selected
  receipt/bank-transfer/statement images or text/transcripts plus categories, wallet names, currency,
  language and date. They omit explicit GPS/account identity fields, but user content can contain
  identity and financial details. Review enabled Firebase AI monitoring and provider retention:
  applicable monitoring can collect sampled prompts/output. The app not storing an image is not
  sufficient evidence for the ephemeral exception. Feedback linkage likewise depends on its content
  and metadata. Screenshot scanning does not imply a direct bank-account connection.
- **Cleanup diagnostics leave the device.** `AccountCleanupDiagnostics` sends technical step names,
  timings, error types and sanitized non-fatal errors/stacks through `CcCrashReporter`. It excludes
  original exception messages and account/financial values. Replace the old device-only claim.
  Review SDK identifiers/breadcrumbs before declaring every diagnostic unlinked.
- **Required vs optional:** guest ledgers can remain local; sign-in/sync and cloud AI are optional
  collection flows. Automatic analytics is not optional merely because GPS permission is optional.
  Verify actual SDK consent/collection controls before entering this field.
- **Tracking/sharing:** no cross-app advertising tracking is intended. Review Google signals, Ads
  links, data sharing and the signed artifact before final answers. Apply Google's service-provider
  and user-initiated-transfer exceptions per flow; do not assert blanket "none" without checking
  provider terms/integrations. Source manifests alone do not prove absence of Advertising ID/AdSupport.
- **Manifest/publishing:** `ios/Runner/PrivacyInfo.xcprivacy` lacks Coarse Location; reconcile the
  app/SDK manifests with final Apple answers. Inspect the uploaded AAB/IPA, SDK versions, public
  deletion route and live policy URL. This doc update does not modify signed manifests or publish policy.

Provider references: [Analytics disclosure and IP-derived geography](https://support.google.com/analytics/answer/10285841?hl=en),
[Firebase Apple collection and conditional AI monitoring](https://firebase.google.com/docs/ios/app-store-data-collection),
[Firebase Android Data safety guidance](https://firebase.google.com/docs/android/play-data-disclosure),
[Apple collection definitions](https://developer.apple.com/app-store/app-privacy-details/).

### Foreground FINE_LOCATION declaration

Select **Cá nhân hóa / Personalization** for automatic suggestions from the user's own expense history.
Select automatic geotagging only if its form definition covers attaching coordinates to expenses.
Do not select live tracking, navigation, nearby devices or geofencing for a distance-matching algorithm.

Suggested explanation, limited to implemented behavior:

> Khi người dùng đã mở khóa gợi ý thông minh và cho phép vị trí trong khi sử dụng ứng dụng, màn hình
> nhập khoản chi tự động đối chiếu vị trí hiện tại với các khoản chi trước đây và hiển thị một gợi ý
> gần nhất trong bán kính 150 m. Vị trí gần đúng không đủ đáng tin cậy để phân biệt các địa điểm ở gần
> nhau, ví dụ nhà và quán cà phê cách nhau khoảng 200 m. Nút vị trí yêu cầu người dùng chủ động bấm
> trước mỗi lần lấy vị trí, nên không hỗ trợ đầy đủ luồng gợi ý tự động khi mở màn hình nhập khoản chi.
> Sau khi người dùng cấp quyền, ứng dụng cần lấy vị trí khi màn hình đang được sử dụng để đưa ra gợi ý
> mà không thêm bước bấm nút. Ứng dụng không dùng quyền vị trí nền hay theo dõi hành trình. Tọa độ có
> thể được lưu cùng khoản chi và sao lưu vào tài khoản Firestore khi đăng nhập; không gửi tọa độ cho
> Gemini. Người dùng có thể từ chối quyền và tiếp tục ghi chép thủ công.

Convenience does not guarantee approval. Demonstrate permission, the automatic single suggestion,
a second nearby location and denial behavior. Do not claim automatic electric/water bill rotation
by day: the location matcher chooses nearest distance; the experimental monthly ranking was reverted.

## Declaration coverage to reconcile before submission

| Apple category / Google equivalent | Current answer basis |
|---|---|
| Name, Email, Phone / Personal info | Collected when supplied by optional sign-in; linked; Functionality / Account management |
| Precise Location | Collected with optional cloud expense coordinates; linked; Functionality; not ephemeral |
| Coarse / Approximate Location | Collected by SDK geography; Analytics and applicable regional functionality; linked for account-linked events |
| Other Financial Info | Optional sync/AI flows collect it for Functionality; synced records linked and retained; guest-only ledger stays local |
| Photos / Photos | Optional selected images for AI; Functionality; provider retention/linkage review pending |
| Other User Content / Other user-generated content | Optional AI text/transcripts; Functionality; provider retention/linkage review pending |
| Customer Support / Other user-generated content | Submitted feedback retained for Functionality; review content/metadata linkage |
| Audio Data / Voice or sound recordings | Provider collection/retention review pending; do not assume No; optional dictation functionality |
| User ID / User IDs | Collected; linked; Functionality, Analytics and account management as applicable |
| Device ID / Device or other IDs | SDK collection; Functionality and Analytics; identifier linkage/controls to verify |
| Product Interaction / App interactions | Automatic collection; linked for signed-in analytics; Analytics; not ephemeral |
| Crash, Performance, Other Diagnostics / Crash logs, Diagnostics | Collected for Functionality including cleanup reports; not ephemeral; SDK linkage review pending |

Data collected: **Yes**. First-party service endpoints use encrypted transport. Account deletion is
available in Profile and at https://app-qltc.vercel.app/delete-account (verify the public route before
submission). Privacy policy URL must serve the same revision as `assets/legal/privacy_policy.html`.
No store form should be finalized with the provider-dependent fields above unresolved.
