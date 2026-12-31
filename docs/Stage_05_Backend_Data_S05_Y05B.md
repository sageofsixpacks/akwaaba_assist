# Stage 05: Backend Retrieval, Bilingual Seed Data Audit & Security Verification (S05 & Y05-B)
**Project:** Akwaaba Assist (UPSA Final-Year Interdisciplinary Project)
**Author:** Samuel (Deliverables: S05 & Y05-B)
**Status:** Verified & Audited — Ready for Gate G05 Review

---

## 1. Bilingual Seed Dataset Audit (`S05` — `assets/data/seed_guidance.json`)
Audited the bundled offline dataset across the **6 bounded Ghanaian public services** and **4 canonical intents** (`procedures`, `documents`, `fees`, `centres`):

* **Schema & Completeness:** Every service object enforces `service_id`, `code`, `ussd_code`, localized `name` (`eng` / `twi`), `agency` (`eng` / `twi`), `official_source_url`, `last_verified_date`, and localized `disclaimer` (`eng` / `twi`).
* **Intent Structure:** Each of the 4 intents includes localized `title`, `summary`, numbered `steps`, `tts_script` (phonetically adapted for clear English and Twi speech synthesis, e.g., *"star 9 2 9 hash"*), and bilingual `keywords`.
* **Official Source & USSD Verification:**
  * **NHIS (`nhis`):** `*929#`, `https://www.nhis.gov.gh` — verified mobile renewal, Ghana Card linkage (Option 4), statutory exemptions, and Ridge Head Office / district details.
  * **Ghana Card (`ghana_card`):** `*924*200#`, `https://nia.gov.gh` — verified free first-time district enrollment, vouching rules, Police Extract requirement for lost cards, and Shiashie Headquarters details.
  * **Passport (`passport`):** `https://passport.mfa.gov.gh` — verified online-only portal workflow, 32/48-page standard vs. expedited options, Ghana.GOV payment gateway, and PAC biometric capture.
  * **DVLA (`dvla`):** `https://dvla.gov.gh` — verified learner's permit, licence renewal, and roadworthy inspection guidance.
  * **ECG (`ecg`):** `*226#`, `https://ecg.com.gh` — verified prepaid power top-up, ECG PowerApp, and wiring certificate guidance.
  * **SSNIT (`ssnit`):** `*711*9#`, `https://ssnit.org.gh` — verified SSNIT-Ghana Card merger and Tier-1/SEED contribution guidance.
* **Tone & Readability Feedback:** Twi translations use clear, natural Akan phrasing with explicit anti-middleman warnings (*"Nnye kwantempɔn so nnipa ('goro boys') nsɛm nni"*) and localized UPSA prototype disclaimers.

---

## 2. Cloud Firestore Security Rules Audit (`Y05-B` — `firestore.rules`)
Reviewed `firestore.rules` (Rules Version 2) against `AGENTS.md` Rules 2 & 3 and Ghana's **Data Protection Act, 2012 (Act 843)**:

* **Zero Citizen Authentication (`AGENTS.md` Rule 2):** Public clients can read `service_guidance`, `guidance_entries`, and `service_centres` (`allow read: if true;`) anonymously without mandatory login barriers.
* **Strict Service Boundary (`AGENTS.md` Rule 3):** Reads on `/services/{serviceId}` are explicitly constrained to `['nhis', 'ghana_card', 'passport', 'dvla', 'ecg', 'ssnit']`.
* **Admin-Only Content Modification:** All write operations on guidance collections are locked strictly to the verified project administrator (`request.auth != null && request.auth.token.email == 'Yahyayakub006@gmail.com'`).
* **Controlled Anonymous Feedback:** Citizens can submit ratings constrained to `1 <= rating <= 5` under `/user_feedback/{feedbackId}`, while reading, updating, or deleting feedback is restricted to the administrator.
* **Default Deny-All Catch-All:** `match /{document=**} { allow read, write: if false; }` blocks all undeclared paths.
* **Recommended Hardening Note:** Ensure `PrivacySanitizer` runs on all optional text fields before submitting to `/user_feedback` and require `request.auth.token.email_verified == true` on admin write rules before production deployment.

---

## 3. Offline Retrieval & Local Caching Verification (`Y05-B` — `GuidanceRepository`)
* **Offline-First Architecture:** `GuidanceRepository` loads `assets/data/seed_guidance.json` on first launch into local Hive storage (`guidance_cache_box`), guaranteeing instant (< 1s) access to all 24 bilingual entries in airplane mode or low-connectivity service centres.
* **Background Cloud Sync:** When connectivity is active (`connectivity_plus`), updated entries sync from Cloud Firestore without disrupting offline availability or overwriting user `ENG / TWI` language settings.
* **Automated Test Verification:** Executed `flutter test` across all repository, JSON parsing, offline cache, and security suites (`01:04 +31: All tests passed!`).
