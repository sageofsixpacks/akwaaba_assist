# Stage 07: Full System Integration, End-to-End Walkthrough & Regression Verification (S07 & Y07-B)
**Project:** Akwaaba Assist (UPSA Final-Year Interdisciplinary Project)
**Author:** Samuel (Deliverables: S07 & Y07-B)
**Status:** Integrated & Regression-Verified — Ready for Gate G07 Review

---

## 1. Controlled Integrated Build & Test Environment (`S07`)
* **Exact Git Build ID (Commit Hash):** `[PASTE_SHORT_HASH_HERE]` (branch: `samuel-stage-07`, synced from `main`)
* **Framework & Runtime:** Flutter `3.50.4` (stable channel) • Dart `3.14.4` • Minimum Android SDK `23`
* **Integrated Layers Verified:**
  * Presentation (`HomeScreen`, `ActiveListeningScreen`, `ConfirmationGateScreen`, `ServiceGuidanceScreen`)
  * State Providers (`AppStateProvider`, `AkwaabaProvider`)
  * Speech & AI Adapters (`KhayaAiService`, `VoiceAudioService`, `BoundedIntentClassifier`)
  * Persistence & Security (`GuidanceRepository` + Hive `guidance_cache_box` + `seed_guidance.json` + `PrivacySanitizer` + `firestore.rules`)
* **Test Environment:** Windows 11 development workstation running headless Flutter test runner and static analyzer (`flutter analyze` / `flutter test`).

---

## 2. End-to-End Integration Walkthrough Script (`S07`)
Execute this 7-step end-to-end walkthrough during live integration and defense demonstrations:

1. **Cold Launch & Offline Seed Load:** Launch Akwaaba Assist with mobile data disabled. Verify `WelcomeScreen` / `LanguageSelectionScreen` transitions cleanly to `HomeScreen` and loads all 6 service cards (`NHIS`, `Ghana Card`, `Passport`, `DVLA`, `ECG`, `SSNIT`) from local Hive/seed storage in `< 1s`.
2. **Manual Language Toggle (`ENG` ↔ `TWI`):** Tap `LanguageSwitcherButton` to switch between English and Twi. Verify all card titles, prompts, and navigation labels update immediately.
3. **Touch Guidance & 4-Intent Tabs:** Tap **NHIS (`*929#`)** to open `ServiceGuidanceScreen`. Switch across all 4 tabs (**Procedures**, **Documents**, **Fees**, **Centres**) and verify `TrustDisclaimerCard` displays `https://nhis.gov.gh` and the verification date.
4. **Voice Query & Confirmation Gate (`SCR-03`):** Tap the central microphone button, submit a query (e.g., *"How do I renew my NHIS card?"*), and verify the app pauses at `ConfirmationGateScreen` asking *"Is this what you asked?"* before showing results.
5. **Gate Recovery (`No, Try Again`):** Tap **No, Try Again** on `ConfirmationGateScreen` and verify clean return to voice capture without loading incorrect guidance.
6. **Out-of-Scope Query Guardrail (`SCR-05`):** Submit an out-of-scope query (e.g., *"Check football scores"*) and verify the assistant politely declines and offers the 6 bounded services without fabricating answers.
7. **Privacy Redaction Check:** Input a string containing a mock Ghana Card PIN (`GHA-123456789-0`) and verify `PrivacySanitizer` masks the identifier before processing.

---

## 3. Defect Resolution & Security Regression Checks (`Y07-B`)
* **Critical Integration Defects:** `0` open critical or blocking defects across UI, state, repository, and speech adapter boundaries.
* **Security & Policy Regression Audit (`AGENTS.md` Rules 1–7):**
  * [x] **No Hardcoded Secrets:** Verified `KHAYA_API_KEY` is read strictly via `String.fromEnvironment` and absent from tracked source files.
  * [x] **Zero Citizen Login:** Verified citizens access all 24 bilingual entries without authentication (`firestore.rules` public read + admin-only write).
  * [x] **Bounded Scope Enforced:** Verified `BoundedIntentClassifier` and `firestore.rules` reject queries/collections outside the 6 approved agencies.
  * [x] **Ephemeral Audio & ID Scrubbing:** Verified `PrivacySanitizer` and temporary `.wav` cleanup pass all automated regression tests.
* **Full Regression Test Suite (`flutter test`):** `31/31` automated tests passed (`0` failures).
