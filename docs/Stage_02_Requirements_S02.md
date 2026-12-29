# Stage 02: Requirements Foundation (S02)
**Project:** Akwaaba Assist (UPSA Final-Year Interdisciplinary Project)
**Author:** Samuel (Stage 02 Deliverable: S02)
**Status:** Draft Ready for Y02-B Traceability & Gate G02 Review

---

## 1. User Stories
These user stories define the core functional, usability, offline, and privacy needs of everyday Ghanaian citizens using Akwaaba Assist across the **6 bounded public services** (`NHIS`, `Ghana Card`, `Passport`, `DVLA`, `ECG`, `SSNIT`) and **4 canonical intents** (`procedures`, `documents`, `fees`, `centres`):

### Voice & Bilingual Interaction
* **US-01 (Twi Voice Query):** As a Twi-speaking citizen, I want to ask a question using my voice in Twi, so that I can understand public service steps without struggling with dense English websites.
* **US-02 (English Voice Query):** As an English-speaking user, I want to speak my request naturally in English, so that I can quickly find official requirements hands-free.
* **US-03 (Manual Language Switch):** As a bilingual user, I want a visible `ENG / TWI` toggle button on the screen, so that I can switch languages at any time without restarting the app.
* **US-04 (Audio Playback / TTS):** As a user with low reading literacy or visual strain, I want to tap a "Listen" button to hear the verified guidance read aloud in my selected language, so that I can follow every step accurately.

### Accuracy, Confirmation & Trust
* **US-05 (Mandatory Confirmation Gate):** As a voice user in a noisy environment (e.g., trotro station or market), I want the app to ask *"Is this what you asked?"* before showing results, so that misheard speech does not send me to the wrong government office.
* **US-06 (Manual Touch Fallback):** As a user in a crowded place where speaking aloud is inconvenient, I want to tap directly on any of the 6 service cards and 4 intent tabs, so that I can still access all guidance silently.
* **US-07 (Official Source Verification):** As a cautious citizen, I want every guidance screen to display the official government URL, USSD code, and "last verified" date, so that I can trust the fees and procedures are accurate and up to date.

### Offline Resilience & Privacy
* **US-08 (Offline Access):** As a citizen standing inside a service centre with poor mobile data, I want previously cached and bundled guidance to load instantly offline, so that I am never stuck without information.
* **US-09 (Personal Data Protection):** As a privacy-conscious citizen, I want the app to automatically scrub sensitive numbers (like my Ghana Card PIN or Passport number) and delete temporary voice recordings immediately, so that my personal identity cannot be leaked.

---

## 2. Screen Inventory
This inventory maps every user-facing screen and state to the bounded architecture in `lib/screens/` and `lib/widgets/`:

| Screen ID | Screen Name | Code Reference | Purpose | Key UI Elements & Controls |
| :--- | :--- | :--- | :--- | :--- |
| **SCR-01** | **Home Screen** | `home_screen.dart` | Main voice-first dashboard and manual service selector. | • `ENG / TWI` language toggle (`LanguageSwitcherButton`)<br>• Central microphone button (Tap to Speak)<br>• Grid of 6 public service cards with USSD badges (`ServiceCardWidget`)<br>• Offline/Online status indicator |
| **SCR-02** | **Voice Listening Overlay** | `home_screen.dart` / `akwaaba_provider.dart` | Captures spoken user query and provides live visual feedback. | • Animated audio waveform/recording timer<br>• Spoken prompt hint (e.g., *"Ask about NHIS renewal or Passport fees"*)<br>• **Stop** and **Cancel** buttons |
| **SCR-03** | **Confirmation Gate Screen** | `confirmation_gate_screen.dart` | Mandatory verification step to prevent wrong intent routing. | • Recognized query text + detected Service & Intent<br>• *"Is this what you asked?"* prompt<br>• **Yes, Continue** button (routes to `SCR-04`)<br>• **No, Try Again** button (returns to `SCR-01` / `SCR-02`) |
| **SCR-04** | **Service Guidance Screen** | `service_guidance_screen.dart` | Displays verified step-by-step guidance for the chosen service. | • Service header & official USSD code badge<br>• 4 intent tabs: **Procedures**, **Documents**, **Fees**, **Centres**<br>• **Play / Stop Audio (TTS)** button<br>• `TrustDisclaimerCard` (`official_source_url`, `last_verified_date`, disclaimer) |
| **SCR-05** | **Out-of-Scope / Fallback State** | `confirmation_gate_screen.dart` / dialog | Handles unrecognized speech or requests outside the 6 bounded services. | • Polite bilingual message explaining supported services<br>• Quick-tap buttons for the 6 valid services<br>• **Try Speaking Again** button |

---

## 3. Readability & Accessibility Checklist
All content in `seed_guidance.json` and all UI components in `lib/screens/` must pass these checks before Gate `G02` approval:

### Language & Content Clarity
* [ ] **Plain Everyday Vocabulary:** Instructions use short, clear sentences in both English and Twi, avoiding unnecessary legal or bureaucratic jargon.
* [ ] **Action-Oriented Steps:** Every `procedures` entry is formatted as numbered, step-by-step actions (e.g., *Step 1, Step 2, Step 3*) rather than long walls of text.
* [ ] **Explicit Currency & Codes:** All statutory fees clearly state **GHS (GH₵)** amounts, and all USSD codes (e.g., `*929#`, `*226#`, `*711*9#`) are highlighted clearly.
* [ ] **Cultural & Linguistic Accuracy:** Twi translations use natural, widely understood Akan phrasing verified for public service contexts, without awkward machine-translated idioms.

### Visual & Interaction Accessibility
* [ ] **High-Contrast Typography:** Body text uses a minimum font size of `16sp` with strong contrast against backgrounds for outdoor readability in bright sunlight.
* [ ] **Large Touch Targets:** All interactive buttons (Microphone, `ENG / TWI` toggle, Service Cards, Confirmation buttons, TTS Play/Stop) meet at least `48dp × 48dp` minimum tap area.
* [ ] **Clear Visual Hierarchy:** Each guidance screen separates **Steps**, **Required Documents**, **Fees**, and **Centres** into distinct tabs so users are never overwhelmed on a single screen.
* [ ] **Visible Trust Anchor:** The `TrustDisclaimerCard` is readable without hidden menus on every guidance screen, clearly showing the official source link and verification date.
* [ ] **Audio-Visual Sync:** When Text-to-Speech (TTS) audio is playing, a clear visual indicator and **Stop** control remain visible on screen.
