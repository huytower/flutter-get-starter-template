# Store country and region availability

Verified 1 January 2027 for `vn.sosachxin.finance`. Apple reference: user-supplied App Store Connect
screenshots with 53 available countries/regions, with Vietnam explicitly confirmed by the user.
The 175-country price schedule is not the distribution selection.

Google Play Production was changed from 39 to **52 targeted entries** and saved. The Console confirmed
the edits were saved and displayed all 52 direct matches as targeted. Changes await the publishing/review
flow; this does not mean the app is publicly released. No production bundle was created or submitted here.

| Group | Apple count | Approved countries/regions (ISO codes) |
|---|---:|---|
| United States | 1 | United States (US) |
| Europe | 22 | Croatia (HR), Czech Republic / Séc (CZ), Denmark (DK), Estonia (EE), Finland (FI), France (FR), Germany (DE), Greece (GR), Ireland (IE), Italy (IT), Latvia (LV), Lithuania / Litva (LT), Malta (MT), Netherlands (NL), Norway (NO), Poland (PL), Portugal (PT), Slovakia (SK), Spain (ES), Sweden (SE), Switzerland (CH), United Kingdom (GB) |
| Middle East | 3 | Israel (IL), Qatar (QA), United Arab Emirates (AE) |
| Latin America and Caribbean | 11 | Argentina (AR), Brazil (BR), British Virgin Islands (VG), Chile (CL), Colombia (CO), Costa Rica (CR), Ecuador (EC), El Salvador (SV), Mexico (MX), Peru (PE), Turks and Caicos Islands (TC) |
| Asia Pacific | 16 | Australia (AU), Bhutan (BT), Cambodia (KH), Hong Kong (HK), Indonesia (ID), Japan (JP), South Korea (KR), Laos (LA), Macau / Macao (MO), Malaysia (MY), New Zealand (NZ), Philippines (PH), Singapore (SG), Taiwan (TW), Thailand (TH), Vietnam (VN) |

All entries except **Bhutan (BT)** were individually available and saved in Google Play. Bhutan had no
individual row in the current Production selector. **Rest of World / Các nơi khác trên thế giới was left
unselected** because it widens the scope beyond the approved list. Do not add an unrelated country just
to reach 53. Confirm Bhutan's distribution route with Google Play before widening scope; support for
developer/merchant registration does not establish a separately selectable distribution entry.

Removed four previously targeted entries absent from the supplied Apple selection: Belgium (BE), Iceland
(IS), Türkiye (TR), mainland China (CN). Added 17 missing direct matches: PL, CL, CO, CR, AE, EC, SV, LT,
MX, PE, TC, VG, SG, SK, TH, GB, AU. Thus 39 − 4 + 17 = 52.

Store targeting follows the user's store account region, independently of GPS. This does not change
permissions, currencies, translations or Remote Config AI eligibility.
See [Google Play targeting guidance](https://support.google.com/googleplay/android-developer/answer/7550024?hl=en).

Acceptance: Production displays 52 targeted entries; VN is included; BE/IS/TR/CN and Rest of World are
excluded; all other direct matches above are included. Recheck the publishing overview before submission
and inspect whether testing tracks inherit Production targeting.
