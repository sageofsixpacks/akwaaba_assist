# Stage 01: TELOS Feasibility Study & Source Verification
**Project:** Akwaaba Assist (UPSA Final-Year Interdisciplinary Project)
**Author:** Samuel (Stage 01 Deliverable: S01 & Y01-B)
**Status:** Ready for Gate G01 Review

---

## 1. Official Public Service Sources & Process Notes (S01)
Akwaaba Assist is strictly bounded to **6 Ghanaian public services** across **4 canonical intents** (`procedures`, `documents`, `fees`, `centres`):

1. **NHIS (National Health Insurance Scheme)**
   * **Official Channels:** `nhis.gov.gh`, USSD `*929#`, MyNHIS Mobile App.
   * **Process Notes:** Covers first-time registration, annual renewal, Ghana Card linkage, and district office verification.
2. **Ghana Card (National Identification Authority)**
   * **Official Channels:** `nia.gov.gh` and regional/premium registration centres.
   * **Process Notes:** Covers first-time registration, card replacement, updating personal records, and citizen vouching rules.
3. **Passport Services (Ministry of Foreign Affairs)**
   * **Official Channels:** `passport.mfa.gov.gh` and Passport Application Centres (PACs).
   * **Process Notes:** Covers online form submission, biometric capture booking, standard vs. expedited processing, and collection.
4. **DVLA (Driver and Vehicle Licensing Authority)**
   * **Official Channels:** `dvla.gov.gh` and DVLA regional offices/private testing centres.
   * **Process Notes:** Covers learner's permits, full licence applications, renewals, and annual roadworthy certificates.
5. **ECG (Electricity Company of Ghana)**
   * **Official Channels:** `ecg.com.gh`, USSD `*226#`, ECG PowerApp.
   * **Process Notes:** Covers prepaid credit top-ups, new meter applications (wiring certificates), fault reporting, and PURC tariff inquiries.
6. **SSNIT (Social Security and National Insurance Trust)**
   * **Official Channels:** `ssnit.org.gh`, USSD `*711*9#`, SSNIT Mobile App.
   * **Process Notes:** Covers SSNIT-Ghana Card number merger, Tier-1 pension contribution statements, and self-employed enrollment (SEED).

---

## 2. Draft User & Stakeholder Research Questions (S01)
These questions will guide informal field interviews with UPSA students and everyday residents in Accra:

1. Which Ghanaian public service (NHIS, Ghana Card, Passport, DVLA, ECG, or SSNIT) do you find most confusing to navigate?
2. How do you currently check official fees and required documents before visiting a government office?
3. Have you ever been turned away from a service centre because a document was missing or a fee changed?
4. Would you prefer listening to step-by-step instructions in Twi or reading them in English?
5. How comfortable are you speaking voice commands into a mobile app for public service help?
6. Would displaying the official government website link and "last verified" date make you trust the app's answers more?
7. How often do you experience slow or dropped mobile data when trying to look up official information?
8. Would offline access to saved service guides be useful when you are inside a crowded service centre?

---

## 3. TELOS Feasibility Assessment (Y01-B)

### T — Technical Feasibility
* **Assessment:** **Feasible.**
* **Justification:** The system uses mature, well-supported mobile and cloud tools: Flutter/Dart (Android SDK 23+) for the cross-platform mobile interface, Hive for local offline caching, Cloud Firestore for content syncing, and the Khaya AI API for English and Twi speech recognition/synthesis. Bounding the app to 24 verified entries (6 services × 4 intents) keeps the logic lightweight and reliable on entry-level Android smartphones.

### E — Economic Feasibility
* **Assessment:** **Feasible.**
* **Justification:** Development and prototype testing incur minimal financial cost because core tools (Flutter, VS Code, GitHub, and Firebase Spark tier) are free. Estimated student project expenses are limited to:
  * **Khaya AI API testing credits:** ~GHS 150 – GHS 300
  * **Mobile data bundles for Accra field testing:** ~GHS 100 – GHS 200
  * **Hardware costs:** GHS 0 (team laptops and personal Android devices are used).

### L — Legal & Regulatory Feasibility
* **Assessment:** **Feasible (with strict safeguards).**
* **Justification:** The design complies with Ghana's **Data Protection Act, 2012 (Act 843)** through data minimization:
  * A built-in privacy sanitizer automatically strips sensitive IDs (such as Ghana Card PINs and Passport numbers) before any query is processed.
  * Temporary voice recordings are deleted immediately after transcription.
  * Every guidance screen displays a clear disclaimer and official government URL so users understand Akwaaba Assist is an informational guide, not a government portal.

### O — Operational Feasibility
* **Assessment:** **Feasible.**
* **Justification:** Many citizens face barriers with dense English text on government websites. A voice-first interface supporting both Twi and English, paired with a mandatory *"Is this what you asked?"* confirmation gate, reduces user error and makes official procedures accessible to everyday users. Offline caching ensures the app still functions when mobile internet is unstable.

### S — Schedule Feasibility
* **Assessment:** **Feasible.**
* **Justification:** Dividing the build into 11 structured stages (`Stage 00` to `Stage 10`) with clear maker-checker milestones between Yahya and Samuel allows steady progress alongside coursework within the 2026/2027 UPSA final-year project timeline.

---

## 4. Validation Experiments, Risks & Work Breakdown (Y01-B)

### Planned Feasibility Experiments
1. **Offline Cache Speed Test:** Measure load time for all 24 guidance entries in airplane mode using Hive local storage (Target: < 1 second).
2. **Twi Speech Comprehension Check:** Test 10 spoken Twi queries across noisy and quiet environments in Accra to measure intent classification accuracy and confirmation gate recovery.
3. **Privacy Sanitizer Verification:** Input sample text containing mock Ghana Card numbers (`GHA-XXXXXXXXX-X`) to verify 100% redaction before external API calls.

### Key Project Risks & Mitigations
* **Risk 1: Twi speech-to-text misinterpretation in noisy areas.**
  * *Mitigation:* Enforce a mandatory confirmation screen before displaying guidance and provide manual tap cards on the home screen.
* **Risk 2: Government agencies updating fees or procedures.**
  * *Mitigation:* Store `last_verified_date` and `official_source_url` on every entry and sync updates via Cloud Firestore.
* **Risk 3: Poor or dropped internet connectivity during user use.**
  * *Mitigation:* Bundle all 24 baseline entries inside `seed_guidance.json` and cache updates locally in Hive.

### High-Level Work Breakdown Structure (WBS)
* **Stages 00–03 (Planning & Design):** Repo setup, TELOS feasibility, SRS requirements, wireframes, and system architecture.
* **Stages 04–06 (Core Build):** Flutter UI widgets, offline/Firestore retrieval, and Khaya AI bilingual voice integration.
* **Stages 07–10 (Testing & Defense):** System integration, field verification metrics, Android APK pilot release, and final Chapters 1–5 project report.
