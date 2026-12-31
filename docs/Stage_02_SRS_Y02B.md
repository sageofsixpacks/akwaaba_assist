# Stage 02: Software Requirements Specification (Y02-B)
**Project:** Akwaaba Assist (UPSA Final-Year Project)
**Author:** Samuel (Deliverable: Y02-B)
**Status:** Ready for Gate G02 Sign-Off

---

## 1. Purpose & Bounded Scope
This document specifies the testable functional, non-functional, and security requirements for **Akwaaba Assist**, tracing every requirement back to the `S02` user stories and screens.

* **Target Platform:** Android smartphones (minimum SDK 23) built with Flutter/Dart.
* **Supported Languages:** Bilingual English (`eng`) and Twi (`twi`).
* **Bounded Content Matrix:** Strictly limited to **6 public agencies** (`NHIS`, `Ghana Card`, `Passport`, `DVLA`, `ECG`, `SSNIT`) across **4 intents** (`procedures`, `documents`, `fees`, `centres`), totaling 24 verified entries.
* **Strict Out-of-Scope Boundaries:** The app provides verified informational guidance only; it does not process payments, submit government forms, or answer queries outside the 6 agencies.

---

## 2. Functional Requirements & Acceptance Criteria

### FR-01: Bilingual Voice Capture & Transcription
* **Traces To:** `US-01`, `US-02` | **Screens:** `SCR-01`, `SCR-02`
* **Requirement:** The system shall record spoken queries via the device microphone and transcribe them in English or Twi using the Khaya AI speech service.
* **Acceptance Criteria:**
  * Tapping the central microphone button starts audio capture within 500 ms and displays a live recording indicator.
  * Tapping **Stop** sends the audio to the transcription service and returns text within 4 seconds on a standard 4G connection.

### FR-02: Bounded Intent Classification
* **Traces To:** `US-01`, `US-02` | **Screens:** `SCR-03`, `SCR-05`
* **Requirement:** The system shall map transcribed text or manual selections to one of the 6 supported services and 4 intents.
* **Acceptance Criteria:**
  * Valid queries resolve to an exact `(service_id, intent_id)` pair out of the 24 bounded entries.
  * Unrecognized or out-of-scope queries route cleanly to `SCR-05` without fabricating answers.

### FR-03: Mandatory Confirmation Gate
* **Traces To:** `US-05` | **Screens:** `SCR-03`
* **Requirement:** Every voice-initiated query must pass through an explicit confirmation screen before loading guidance.
* **Acceptance Criteria:**
  * `SCR-03` displays the recognized query text, detected service, and detected intent alongside *"Is this what you asked?"*.
  * Selecting **Yes, Continue** opens `SCR-04`; selecting **No, Try Again** returns to voice capture without loading wrong guidance.

### FR-04: Manual Language Switching & Touch Navigation
* **Traces To:** `US-03`, `US-06` | **Screens:** `SCR-01`, `SCR-04`
* **Requirement:** Users shall be able to switch between English and Twi manually and navigate all 24 entries via touch without using voice.
* **Acceptance Criteria:**
  * Toggling `ENG / TWI` updates all labels and guidance text immediately and persists the choice locally.
  * Tapping any service card on `SCR-01` opens `SCR-04` directly, allowing switching across all 4 intent tabs.

### FR-05: Bilingual Audio Playback (TTS) & Trust Anchors
* **Traces To:** `US-04`, `US-07` | **Screens:** `SCR-04`
* **Requirement:** Each guidance screen shall provide audio playback in the active language and display verified source metadata.
* **Acceptance Criteria:**
  * Tapping **Listen** reads the active tab's content aloud in English or Twi; tapping **Stop** halts audio immediately.
  * Every `SCR-04` view renders the official government URL, USSD code (where applicable), `last_verified_date`, and non-government disclaimer.

### FR-06: Offline Seed Bundling & Local Caching
* **Traces To:** `US-08` | **Screens:** `SCR-01`, `SCR-04`
* **Requirement:** The app shall ship with all 24 bilingual entries bundled locally and sync updates from Cloud Firestore when online.
* **Acceptance Criteria:**
  * In airplane mode on a fresh install, all 6 services and 4 tabs load from local Hive/seed storage in under 1 second.
  * When internet returns, updated records sync in the background without overwriting user language preferences.

---

## 3. Non-Functional & Security Requirements

### NFR-01: Privacy Sanitization & Ephemeral Audio (Ghana Data Protection Act 843)
* **Traces To:** `US-09` | **Code Reference:** `privacy_sanitizer.dart`, `voice_audio_service.dart`
* **Requirement:** Personal identifiers must be redacted prior to external processing, and temporary audio files must be destroyed after use.
* **Acceptance Criteria:**
  * Input strings matching Ghana Card PIN patterns (`GHA-XXXXXXXXX-X`), passport numbers, or phone numbers are masked 100% before logging or API transmission.
  * Temporary `.wav` recording files are deleted from device storage immediately after transcription or cancellation.

### NFR-02: Secret Management
* **Requirement:** API keys (such as the Khaya AI key) must never be hardcoded in source files or committed to GitHub.
* **Acceptance Criteria:** Keys are injected at build/run time via environment variables (`--dart-define`) and excluded via `.gitignore`.

### NFR-03: Usability & Accessibility
* **Traces To:** `S02` Readability Checklist
* **Requirement:** Interface controls must remain legible outdoors and easy to tap on entry-level Android screens.
* **Acceptance Criteria:** Body text is at least `16sp`, interactive buttons are at least `48dp × 48dp`, and all `S02` readability checks pass during Stage 08 verification.

---

## 4. Requirements Traceability Matrix (RTM)

* **US-01 / US-02 (Voice Queries)** -> `FR-01`, `FR-02` -> `SCR-01`, `SCR-02`, `SCR-03` -> Verified in `Stage 06` & `Stage 08`
* **US-03 (Language Toggle)** -> `FR-04` -> `SCR-01`, `SCR-04` -> Verified in `Stage 04` & `Stage 08`
* **US-04 (TTS Audio)** -> `FR-05` -> `SCR-04` -> Verified in `Stage 06` & `Stage 08`
* **US-05 (Confirmation Gate)** -> `FR-03` -> `SCR-03` -> Verified in `Stage 04` & `Stage 07`
* **US-06 (Touch Fallback)** -> `FR-04` -> `SCR-01`, `SCR-04` -> Verified in `Stage 04` & `Stage 07`
* **US-07 (Official Sources)** -> `FR-05` -> `SCR-04` -> Verified in `Stage 05` & `Stage 08`
* **US-08 (Offline Access)** -> `FR-06` -> `SCR-01`, `SCR-04` -> Verified in `Stage 05` & `Stage 08`
* **US-09 (Data Privacy)** -> `NFR-01`, `NFR-02` -> System-wide -> Verified in `Stage 05`, `Stage 07`, `Stage 08`
