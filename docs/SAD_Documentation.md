# Akwaaba Assist — Systems Analysis & Design (SAD) Documentation

**Project Title:** Akwaaba Assist — A Multilingual Voice-First Mobile Assistant for Navigating Public Services in Ghana  
**Institution:** University of Professional Studies, Accra (UPSA) — Final-Year Interdisciplinary Project  
**Document ID:** `UPSA-SAD-AKWAABA-2026-V1`  
**Version:** `1.0.0` (Print-Ready Release)  
**Last Verified Date:** `2026-11-19`  
**Classification:** Academic Prototype Technical Specification (Non-Government Informational System)

---

## Table of Contents

1. [Executive Summary & Architectural Guardrails](#1-executive-summary--architectural-guardrails)
2. [Requirements Checklist & Traceability Matrix (FR-01 to FR-08, NFR-01 to NFR-04)](#2-requirements-checklist--traceability-matrix-fr-01-to-fr-08-nfr-01-to-nfr-04)
3. [System Architecture Diagram](#3-system-architecture-diagram)
4. [UML Use Case Diagram](#4-uml-use-case-diagram)
5. [Data Flow Diagrams (DFD Level 0 & Level 1)](#5-data-flow-diagrams-dfd-level-0--level-1)
6. [Voice Interaction Sequence Diagram](#6-voice-interaction-sequence-diagram)
7. [Entity-Relationship / NoSQL Schema Diagram](#7-entity-relationship--nosql-schema-diagram)
8. [16-Week Modified Waterfall-to-Iterative Gantt Chart](#8-16-week-modified-waterfall-to-iterative-gantt-chart)
9. [Prototype Budget Pie Chart & Financial Breakdown](#9-prototype-budget-pie-chart--financial-breakdown)
10. [Print & Verification Sign-Off Block](#10-print--verification-sign-off-block)

---

## 1. Executive Summary & Architectural Guardrails

**Akwaaba Assist** is an Android-first (`minSdkVersion 23`, Flutter/Dart 3.x, Material 3), offline-capable, bilingual (**English `eng`** and **Asante Twi `twi`**) mobile assistant developed as a Final-Year Interdisciplinary Project at the **University of Professional Studies, Accra (UPSA)**. It addresses linguistic and bureaucratic barriers faced by Ghanaian citizens when seeking verified procedural information across essential public services.

### Non-Negotiable Architectural Invariants

| Rule ID | Guardrail Category | Enforced Architectural Constraint |
| :--- | :--- | :--- |
| **Rule 1** | **Academic Prototype Posture** | Strictly an informational academic prototype; **NOT** an official government transaction portal. |
| **Rule 2** | **Zero Authentication** | No login, sign-up, user accounts, passwords, or session tracking anywhere in the system. |
| **Rule 3** | **Bounded Domain Scope** | Strictly bounded to **6 Ghanaian public services** (`nhis`, `ghana_card`, `passport`, `dvla`, `ecg`, `ssnit`) across **4 canonical intents** (`procedures`, `documents`, `fees`, `centres`) = **24 verified guidance entries**. |
| **Rule 4** | **Multilingual Scalability** | Manual **English (`eng`)** and **Twi (`twi`)** toggle; all localized model fields use `Map<String, String>` (keyed by ISO 639-3 codes) so **Ga (`gaa`)**, **Ewe (`ewe`)**, and **Hausa (`hau`)** can be added without schema changes. |
| **Rule 5** | **Khaya AI Unified v1 API** | Exclusively uses `https://api.khaya.ai` (`/v1/asr`, `/v1/translate`, `/v1/tts`) with `Authorization: Bearer` header and compile-time `String.fromEnvironment('KHAYA_API_KEY')`. |
| **Rule 6** | **Privacy & Source Trust** | Never collects Ghana Card PINs, passport numbers, or personal IDs; deletes temporary audio recordings in a `finally` block immediately after ASR; displays `official_source_url`, `last_verified_date`, and the non-government disclaimer on every guidance screen. |
| **Rule 7** | **Mandatory Confirmation Gate** | Every voice query must pass through an **"Is this what you asked?"** confirmation screen with a text-edit fallback before displaying guidance. |

---

## 2. Requirements Checklist & Traceability Matrix (FR-01 to FR-08, NFR-01 to NFR-04)

### 2.1 Functional Requirements (`FR-01` to `FR-08`)

| Req ID | Status | Requirement Title | Detailed Specification | Mapped UPSA Proposal Objective |
| :--- | :---: | :--- | :--- | :--- |
| **FR-01** | `[x]` | **Manual English/Twi Language Toggle** | Provide a persistent, one-tap manual toggle (`SegmentedButton`) enabling instant switching between English (`eng`) and Twi (`twi`) across all screens without relying on error-prone automatic language identification. | **Objective 1:** Bilingual English/Twi accessibility via explicit user control. |
| **FR-02** | `[x]` | **Zero-Authentication Public Access** | Launch directly into the functional service dashboard and voice assistant with zero login, sign-up, registration, or user account barriers. | **Objective 2:** Frictionless, anonymous citizen access (No Login). |
| **FR-03** | `[x]` | **Khaya AI ASR Voice Capture & Transcription** | Record user speech as a temporary 16 kHz mono WAV file and transcribe spoken English or Twi queries into text via the Khaya AI Unified v1 ASR endpoint (`POST /v1/asr`). | **Objective 3:** Native Ghanaian-accented English & Twi Speech-to-Text integration. |
| **FR-04** | `[x]` | **Mandatory Voice Confirmation Gate** | Present an **"Is this what you asked?"** confirmation screen after every voice transcription, allowing the citizen to confirm the transcript, edit the text manually, or re-record before intent resolution. | **Objective 4:** ASR error mitigation via human-in-the-loop Confirmation Gate & text-edit fallback. |
| **FR-05** | `[x]` | **Bounded 6 Services × 4 Intents Classification & Guidance** | Classify confirmed queries and direct browse actions into the 6 bounded public services (`nhis`, `ghana_card`, `passport`, `dvla`, `ecg`, `ssnit`) and 4 canonical intents (`procedures`, `documents`, `fees`, `centres`). | **Objective 5:** Structured, bounded coverage of 24 core public-service knowledge units. |
| **FR-06** | `[x]` | **Khaya AI TTS Audio Playback & Local Audio Cache** | Synthesize verified guidance steps into spoken English (`eng`) or Twi (`twi`) audio via Khaya AI Unified v1 TTS (`POST /v1/tts`), cache synthesized audio locally to avoid redundant API calls, and provide Play/Stop controls. | **Objective 3 & 7:** Inclusive voice output for low-literacy users with bandwidth-saving local TTS caching. |
| **FR-07** | `[x]` | **Official Source URL, Verification Date & Disclaimer Metadata** | Render `official_source_url` (with external HTTPS browser launch), `last_verified_date`, and the bilingual non-government prototype disclaimer on every guidance screen via `TrustDisclaimerCard`. | **Objective 6:** Public trust, institutional attribution, and anti-misinformation provenance. |
| **FR-08** | `[x]` | **Offline-First Local Hive Cache & Firestore Sync** | Seed all 24 verified bilingual entries from bundled `assets/data/seed_guidance.json`, persist in a local Hive cache box (`akwaaba_guidance_cache_v1`), and support read-only Cloud Firestore synchronization when online. | **Objective 7:** Offline resilience for low-connectivity communities across Ghana. |

### 2.2 Non-Functional Requirements (`NFR-01` to `NFR-04`)

| Req ID | Status | Requirement Title | Detailed Specification | Mapped UPSA Proposal Objective |
| :--- | :---: | :--- | :--- | :--- |
| **NFR-01** | `[x]` | **Privacy Protection & Ephemeral Audio Lifecycle** | Automatically redact accidental Ghana Card PINs (`GHA-XXXXXXXXX-X`), passport numbers, and 8–15 digit personal IDs via `PrivacySanitizer`; unconditionally delete temporary recorded audio files inside a `finally` block immediately after ASR transcription. | **Objective 8:** Data minimization, citizen privacy, and zero PII retention. |
| **NFR-02** | `[x]` | **Multilingual Schema Scalability (`gaa`, `ewe`, `hau`)** | Represent all localized text fields as `Map<String, String>` keyed by ISO 639-3 codes (`eng`, `twi`, `gaa`, `ewe`, `hau`) with graceful fallback to `eng`, enabling future addition of Ga, Ewe, and Hausa without schema migration. | **Objective 9:** Extensible national-language architecture without database schema breaking changes. |
| **NFR-03** | `[x]` | **Android Compatibility, Responsiveness & Offline Speed** | Target Android 6.0+ (`minSdkVersion 23`), achieve `< 100 ms` local Hive/JSON guidance resolution, enforce 20–25 s network timeouts on Khaya AI calls, and provide accessible Material 3 UI (`>= 48x48 dp` tap targets). | **Objective 7 & 10:** Inclusive usability on budget Android smartphones used in Ghana. |
| **NFR-04** | `[x]` | **Secret Management & Transport Security** | Enforce HTTPS/TLS (`android:usesCleartextTraffic="false"`), authenticate to `https://api.khaya.ai` using `Authorization: Bearer`, and inject `KHAYA_API_KEY` solely via compile-time `const String.fromEnvironment('KHAYA_API_KEY')`. | **Objective 8 & 10:** Secure API governance and zero hardcoded secrets in source control. |

### 2.3 Full Requirements-to-Implementation Traceability Matrix

| Req ID | UPSA Proposal Objective | `AGENTS.md` Rule | Primary Codebase Module(s) | Automated Verification / Test Case | Traceability Status |
| :--- | :--- | :---: | :--- | :--- | :---: |
| **FR-01** | Manual English/Twi toggle (`eng`/`twi`) | Rule 4 | `lib/widgets/language_switcher_button.dart`, `lib/providers/akwaaba_provider.dart` | `test/widget_test.dart` (Manual ENG/TWI language toggle test) | `[x] Verified` |
| **FR-02** | No login / zero authentication | Rule 2 | `lib/main.dart`, `lib/screens/home_screen.dart` | `test/widget_test.dart` (Zero login/auth widget tree assertion) | `[x] Verified` |
| **FR-03** | Khaya AI ASR speech transcription | Rule 5 | `lib/services/khaya_ai_service.dart`, `lib/services/voice_audio_service.dart` | `test/widget_test.dart` (Khaya AI ASR & temp file cleanup test) | `[x] Verified` |
| **FR-04** | Confirmation Gate ("Is this what you asked?") | Rule 7 | `lib/screens/confirmation_gate_screen.dart`, `lib/providers/akwaaba_provider.dart` | `test/widget_test.dart` (Confirmation Gate & text-edit fallback test) | `[x] Verified` |
| **FR-05** | Bounded 6 services × 4 intents | Rule 3 | `lib/models/app_language.dart`, `lib/services/guidance_repository.dart`, `assets/data/seed_guidance.json` | `test/widget_test.dart` (6 services × 4 intents = 24 entries assertion) | `[x] Verified` |
| **FR-06** | Khaya AI TTS synthesis & audio playback | Rule 5 | `lib/services/khaya_ai_service.dart`, `lib/services/voice_audio_service.dart`, `lib/screens/service_guidance_screen.dart` | `test/widget_test.dart` (TTS script builder & service integration test) | `[x] Verified` |
| **FR-07** | Source URL, last verified date & disclaimer | Rule 1, Rule 6 | `lib/widgets/trust_disclaimer_card.dart`, `lib/screens/service_guidance_screen.dart` | `test/widget_test.dart` (`TrustDisclaimerCard` metadata rendering test) | `[x] Verified` |
| **FR-08** | Offline Hive cache & seed JSON fallback | Rule 3, Rule 4 | `lib/services/guidance_repository.dart`, `lib/main.dart` | `test/widget_test.dart` (`GuidanceRepository` offline initialization test) | `[x] Verified` |
| **NFR-01** | Privacy scrubbing & immediate temp audio deletion | Rule 6 | `lib/services/privacy_sanitizer.dart`, `lib/services/khaya_ai_service.dart` | `test/widget_test.dart` (`PrivacySanitizer` PIN/Passport scrubbing & ASR `finally` delete test) | `[x] Verified` |
| **NFR-02** | Ga (`gaa`), Ewe (`ewe`), Hausa (`hau`) schema scalability | Rule 4 | `lib/models/app_language.dart`, `lib/models/public_service_model.dart`, `lib/models/guidance_entry.dart` | `test/widget_test.dart` (`Map<String, String>` ISO 639-3 scalability test) | `[x] Verified` |
| **NFR-03** | Android SDK 23+ & offline query responsiveness | Rule 1, Rule 3 | `android/app/build.gradle`, `lib/screens/home_screen.dart` | `flutter analyze` & widget responsiveness tests | `[x] Verified` |
| **NFR-04** | Build-time API key injection & HTTPS transport | Rule 5 | `lib/services/khaya_ai_service.dart`, `android/app/src/main/AndroidManifest.xml` | Static code audit & `KhayaAiService.isConfigured` unit check | `[x] Verified` |

---

## 3. System Architecture Diagram

The diagram below illustrates the three-tier architecture connecting the **Flutter Android Client** (`minSdkVersion 23`), the **Khaya AI Unified v1 API** (`https://api.khaya.ai` for ASR, Translation, and TTS), and the **Hybrid Persistence Tier** (Cloud Firestore + Local Hive Cache + Bundled Seed JSON + Local Audio Cache).

```mermaid
flowchart TB
    subgraph Client["Flutter Android Client (Dart 3.x / Material 3 / minSdk 23)"]
        direction TB
        subgraph UI["Presentation Layer (Zero Authentication)"]
            HS["HomeScreen (6 Public Services + Mic CTA)"]
            LS["LanguageSwitcherButton (Manual ENG / TWI Toggle)"]
            CG["ConfirmationGateScreen ('Is this what you asked?' + Text Edit)"]
            SG["ServiceGuidanceScreen (4 Intents Tabs + TTS Controls)"]
            TD["TrustDisclaimerCard (Source URL + Verified Date + Disclaimer)"]
        end

        subgraph Domain["State & Domain Logic Layer"]
            AP["AkwaabaProvider (ChangeNotifier State Coordinator)"]
            PS["PrivacySanitizer (Redacts Ghana Card PIN / Passport / IDs)"]
            IC["Bounded Intent Classifier (6 Services x 4 Intents)"]
        end

        subgraph Services["Data & Integration Services Layer"]
            GR["GuidanceRepository (Offline-First Coordinator)"]
            VA["VoiceAudioService (16kHz WAV Recorder & Audio Player)"]
            KA["KhayaAiService (Bearer Auth via String.fromEnvironment)"]
        end

        subgraph LocalStore["On-Device Persistence & Ephemeral Cache"]
            HB[("Local Hive Box (akwaaba_guidance_cache_v1)")]
            SJ[("Bundled Seed Asset (assets/data/seed_guidance.json)")]
            TC[("Local Audio Cache (Ephemeral ASR WAV / Cached TTS MP3-WAV)")]
        end
    end

    subgraph KhayaCloud["Khaya AI Unified v1 Cloud API (https://api.khaya.ai)"]
        KASR["POST /v1/asr (Speech-to-Text: eng / twi)"]
        KTRN["POST /v1/translate (Neural MT: eng-twi / twi-eng)"]
        KTTS["POST /v1/tts (Text-to-Speech: eng / twi)"]
    end

    subgraph FirebaseCloud["Google Firebase Cloud Backend (Read-Only Public Sync)"]
        FS[("Cloud Firestore (services, guidance_entries, service_centres)")]
    end

    HS --> AP
    LS --> AP
    CG --> AP
    SG --> AP
    SG --> TD

    AP --> PS
    AP --> IC
    AP --> VA
    AP --> KA
    AP --> GR

    VA <-->|"Write Temp WAV / Read TTS Audio"| TC
    KA <-->|"HTTPS Multipart WAV + Bearer Token (finally: delete temp WAV)"| KASR
    KA <-->|"HTTPS JSON + Bearer Token"| KTRN
    KA <-->|"HTTPS JSON + Bearer Token (Cache TTS Audio)"| KTTS

    GR <-->|"Read / Write Verified JSON Payload"| HB
    GR <--|"Bootstrap Offline 24 Entries"| SJ
    GR <-->|"Optional Read-Only HTTPS Sync"| FS
```

---

## 4. UML Use Case Diagram

The UML Use Case Diagram models the interactions between the three primary external actors — **Citizen (Public User)**, **Content Admin (UPSA Research Verification Team)**, and **Khaya AI Unified v1 API** — across the bounded system boundary of **Akwaaba Assist**.

```mermaid
flowchart LR
    Citizen(["Actor: Citizen (Ghanaian Public User - No Login)"])
    Admin(["Actor: Content Admin (UPSA Verification Team)"])
    KhayaAPI(["Actor: Khaya AI Unified v1 API (https://api.khaya.ai)"])

    subgraph SystemBoundary["Akwaaba Assist Mobile System Boundary (6 Services x 4 Intents)"]
        direction TB
        UC1(["UC-01: Toggle Active Language Manually (English eng / Twi twi)"])
        UC2(["UC-02: Speak Voice Query for Public Service Guidance"])
        UC3(["UC-03: Transcribe Audio via Khaya ASR & Immediately Delete Temp File"])
        UC4(["UC-04: Scrub Personal IDs via PrivacySanitizer"])
        UC5(["UC-05: Confirm or Edit Query at Confirmation Gate ('Is this what you asked?')"])
        UC6(["UC-06: Classify & Browse Bounded Guidance (6 Services x 4 Intents)"])
        UC7(["UC-07: Play Spoken Guidance via Khaya TTS with Local Audio Cache"])
        UC8(["UC-08: Inspect Official Source URL, Last Verified Date & Disclaimer"])
        UC9(["UC-09: Access Offline Guidance from Local Hive Cache"])
        UC10(["UC-10: Audit & Publish Verified Institutional Guidance to Firestore / Seed JSON"])
    end

    Citizen --> UC1
    Citizen --> UC2
    Citizen --> UC5
    Citizen --> UC6
    Citizen --> UC7
    Citizen --> UC8
    Citizen --> UC9

    UC2 -.->|"<<include>>"| UC3
    UC3 -.->|"<<include>>"| UC4
    UC4 -.->|"<<include>>"| UC5
    UC5 -.->|"<<include>>"| UC6
    UC6 -.->|"<<include>>"| UC8

    UC3 <--> KhayaAPI
    UC7 <--> KhayaAPI

    Admin --> UC10
    UC10 -.->|"<<updates>>"| UC9
```

---

## 5. Data Flow Diagrams (DFD Level 0 & Level 1)

### 5.1 DFD Level 0 (Context Diagram)

The Level 0 Context Diagram defines the external boundary of **Process 0.0: Akwaaba Assist System** and its information exchanges with the **Citizen**, **Khaya AI Unified v1 API**, and **Content Admin / Cloud Firestore**.

```mermaid
flowchart LR
    Citizen["External Entity: Citizen (End User)"]
    Khaya["External Entity: Khaya AI Unified v1 API"]
    Admin["External Entity: Content Admin / Official Portals"]

    System(("0.0 Akwaaba Assist Bilingual Voice Assistant"))

    Citizen -->|"Spoken Audio (eng/twi), Manual Language Toggle, Confirmed/Edited Query"| System
    System -->|"Confirmation Prompt, Verified Guidance (6x4), TTS Audio, Source URL & Date"| Citizen

    System -->|"16kHz Mono WAV Audio, Translation & TTS Text Requests (Bearer Auth)"| Khaya
    Khaya -->|"ASR Transcript (eng/twi), Translated Text, Synthesized TTS Audio Bytes"| System

    Admin -->|"Verified 6 Services x 4 Intents Content, Source URLs & Verification Dates"| System
    System -->|"Content Integrity SHA-256 Digest & Sync Status"| Admin
```

### 5.2 DFD Level 1 (Expanded System Processes & Data Stores)

The Level 1 Data Flow Diagram decomposes Process `0.0` into six internal processes (`1.0` to `6.0`) and three local/cloud data stores (`D1`, `D2`, `D3`).

```mermaid
flowchart TB
    Citizen["External Entity: Citizen"]
    Khaya["External Entity: Khaya AI Unified v1 API"]
    Admin["External Entity: Content Admin"]

    P1(("1.0 Voice Capture & Ephemeral Audio Manager"))
    P2(("2.0 ASR Client & Privacy Sanitizer"))
    P3(("3.0 Mandatory Confirmation Gate Controller"))
    P4(("4.0 Bounded 6x4 Intent Classifier"))
    P5(("5.0 Guidance Retrieval & Offline Sync Engine"))
    P6(("6.0 TTS Synthesizer & Local Audio Cache Manager"))

    D1[("D1: Local Hive Cache & Bundled Seed JSON (24 Entries)")]
    D2[("D2: Cloud Firestore Verified Collections")]
    D3[("D3: Local Audio Storage (Temp WAV & Cached TTS MP3/WAV)")]

    Citizen -->|"1. Tap Mic & Speak (eng/twi)"| P1
    P1 -->|"2. Write Temp 16kHz WAV"| D3
    D3 -->|"3. Read Temp WAV Path"| P2
    P2 -->|"4. POST /v1/asr (Multipart WAV)"| Khaya
    Khaya -->|"5. Raw Transcript"| P2
    P2 -->|"6. finally: Delete Temp WAV Immediately"| D3
    P2 -->|"7. Redact Ghana Card PINs / Passport IDs"| P3
    P3 -->|"8. Display 'Is this what you asked?'"| Citizen
    Citizen -->|"9. Confirm Transcript or Edit Text Fallback"| P3
    P3 -->|"10. Validated Query String"| P4
    P4 -->|"11. Resolved (service_id, intent)"| P5

    Admin -->|"Publish Verified Guidance"| D2
    D2 -->|"Optional Online Read-Only Sync"| P5
    P5 <-->|"Read / Update Local Offline Cache"| D1
    P5 -->|"12. Verified Guidance + official_source_url + last_verified_date"| Citizen

    Citizen -->|"13. Tap Listen (TTS) in eng/twi"| P6
    P5 -->|"14. Localized TTS Script"| P6
    P6 <-->|"15. Check / Store Cached TTS Audio"| D3
    P6 -->|"16. POST /v1/tts (on Cache Miss)"| Khaya
    Khaya -->|"17. Synthesized Audio Bytes"| P6
    P6 -->|"18. Spoken Audio Playback"| Citizen
```

---

## 6. Voice Interaction Sequence Diagram

The sequence diagram below traces the complete end-to-end voice interaction lifecycle: **Record -> Khaya ASR (with immediate `finally` deletion of the recording) -> Privacy Sanitizer -> Confirmation Gate -> Intent Classifier -> Hive/Firestore Retrieval -> Khaya TTS with local audio caching**.

```mermaid
sequenceDiagram
    autonumber
    actor Citizen as Citizen (User)
    participant UI as Flutter UI (Home / Guidance)
    participant Audio as VoiceAudioService
    participant KhayaASR as Khaya AI (/v1/asr)
    participant Sanitizer as PrivacySanitizer
    participant Gate as ConfirmationGateScreen
    participant Classifier as IntentClassifier (6x4)
    participant Repo as Hive Cache / Firestore
    participant TTSCache as Local TTS MP3/WAV Cache
    participant KhayaTTS as Khaya AI (/v1/tts)

    Citizen->>UI: Select Language (ENG or TWI) & Tap Mic Button
    UI->>Audio: startRecording() (16kHz Mono WAV in temp dir)
    Audio-->>UI: Recording Active
    Citizen->>UI: Finish Speaking & Tap Stop
    UI->>Audio: stopRecording() -> tempWavFile
    UI->>KhayaASR: POST /v1/asr (Authorization: Bearer, audio: tempWavFile, lang: eng/twi)
    alt ASR Transcription Succeeds
        KhayaASR-->>UI: 200 OK { "text": "raw transcript" }
    else ASR Network Timeout or Missing Key
        KhayaASR-->>UI: Error / Timeout (Fallback to manual text entry at Gate)
    end
    Note over UI,Audio: finally block executes unconditionally (AGENTS.md Rule 6)
    UI->>Audio: Delete tempWavFile immediately from device storage

    UI->>Sanitizer: sanitizeQuery(rawTranscript)
    Sanitizer-->>UI: Clean transcript (Ghana Card PINs / Passport IDs redacted)

    UI->>Gate: Navigate to ConfirmationGateScreen ("Is this what you asked?")
    Gate-->>Citizen: Show editable transcript & detected Service/Intent preview
    Citizen->>Gate: Confirm transcript (or edit text manually) & tap "Show Verified Guidance"

    Gate->>Classifier: resolveQuery(confirmedText, activeLanguage)
    Classifier-->>Gate: Matched (serviceId in 6 services, intent in 4 intents)

    Gate->>Repo: getGuidance(serviceId, intent)
    alt Entry Available in Local Hive Cache / Seed JSON
        Repo-->>UI: Return verified GuidanceEntry (<100ms offline)
    else Online Background Sync Available
        Repo->>Repo: Merge latest verified snapshot from Cloud Firestore
        Repo-->>UI: Return verified GuidanceEntry
    end

    UI-->>Citizen: Render Steps + official_source_url + last_verified_date + Disclaimer

    Citizen->>UI: Tap "Listen (TTS)" Button
    UI->>TTSCache: Lookup cached audio by (entryId, languageCode, contentHash)
    alt Local TTS Cache Hit
        TTSCache-->>Audio: Load cached MP3/WAV audio bytes
    else Local TTS Cache Miss
        UI->>KhayaTTS: POST /v1/tts (Authorization: Bearer, text: script, language: eng/twi)
        KhayaTTS-->>TTSCache: Return synthesized audio bytes & store in local cache
        TTSCache-->>Audio: Provide audio bytes for playback
    end
    Audio-->>Citizen: Play natural spoken guidance in English or Twi
```

---

## 7. Entity-Relationship / NoSQL Schema Diagram

Although persisted in NoSQL document/key-value stores (**Cloud Firestore**, **Local Hive Box `akwaaba_guidance_cache_v1`**, and **Seed JSON**), the domain model enforces strict referential integrity across three core entities:
1. `SERVICE_DOCUMENT` (6 canonical records: `nhis`, `ghana_card`, `passport`, `dvla`, `ecg`, `ssnit`)
2. `INTENT_GUIDANCE` (24 canonical records: 6 services × 4 intents `procedures`, `documents`, `fees`, `centres`)
3. `SERVICE_CENTRE` (Regional and district registration offices linked to each `SERVICE_DOCUMENT` and surfaced under the `centres` intent)

All localized attributes use `Map<String, String>` (or `Map<String, List<String>>` for multi-step arrays) keyed by ISO 639-3 codes (`eng`, `twi`, and pre-provisioned for `gaa`, `ewe`, `hau`).

```mermaid
erDiagram
    SERVICE_DOCUMENT ||--|{ INTENT_GUIDANCE : "has_4_bounded_intents"
    SERVICE_DOCUMENT ||--|{ SERVICE_CENTRE : "operates_service_centres"
    INTENT_GUIDANCE }o--o{ SERVICE_CENTRE : "references_in_centres_intent"

    SERVICE_DOCUMENT {
        string id PK "Bounded: nhis | ghana_card | passport | dvla | ecg | ssnit"
        string code "Agency acronym: NHIS | NIA | MFA | DVLA | ECG | SSNIT"
        string icon "Material 3 icon identifier"
        string color_hex "Brand hex colour e.g. #006B3F"
        map_lang_string name "Map<ISO639_3, String> (eng, twi, gaa, ewe, hau)"
        map_lang_string agency "Map<ISO639_3, String> statutory agency name"
        map_lang_string short_description "Map<ISO639_3, String> card summary"
        string official_source_url "Mandatory official .gov.gh / .org.gh / .com.gh URL"
        date last_verified_date "ISO-8601 date e.g. 2026-10-15"
        string ussd_code "Optional official shortcode e.g. *929# | *226# | *711*9#"
    }

    INTENT_GUIDANCE {
        string id PK "Composite key: {service_id}_{intent} (24 total documents)"
        string service_id FK "References SERVICE_DOCUMENT.id"
        string intent "Bounded: procedures | documents | fees | centres"
        map_lang_string title "Map<ISO639_3, String> localized heading"
        map_lang_string summary "Map<ISO639_3, String> localized overview"
        map_lang_list steps "Map<ISO639_3, List<String>> ordered verified steps"
        string_array keywords "Bilingual eng/twi search & intent classification tokens"
        string official_source_url "Mandatory institutional verification URL"
        date last_verified_date "ISO-8601 content verification timestamp"
    }

    SERVICE_CENTRE {
        string centre_id PK "Unique branch identifier e.g. nia_hq_shiashie"
        string service_id FK "References SERVICE_DOCUMENT.id"
        string region "Ghana region e.g. Greater Accra | Ashanti | Northern"
        map_lang_string centre_name "Map<ISO639_3, String> branch or PAC name"
        map_lang_string physical_address "Map<ISO639_3, String> location & landmarks"
        map_lang_string operating_hours "Map<ISO639_3, String> e.g. Mon-Fri 08:00-17:00"
        string helpline_phone "Official institutional customer care telephone"
        string official_source_url "Mandatory branch directory verification URL"
        date last_verified_date "ISO-8601 verification timestamp"
    }
```

---

## 8. 16-Week Modified Waterfall-to-Iterative Gantt Chart

The project follows a **16-Week Modified Waterfall-to-Iterative Methodology**:
- **Weeks 1–6 (Waterfall Foundation Phase):** Requirements engineering, institutional content verification across the 6 agencies, Systems Analysis & Design (SAD) sign-off, and schema freeze (**Milestone M1 at Week 6**).
- **Weeks 7–12 (Iterative Build Sprints 1–3):** Flutter Material 3 UI, offline Hive repository, Khaya AI ASR/TTS integration, Privacy Sanitizer, and Confirmation Gate implementation (**Milestone M2 at Week 12**).
- **Weeks 13–15 (Iterative Evaluation & Hardening):** Automated widget testing, bilingual Twi linguistic audit, offline field simulation, and User Acceptance Testing (**Milestone M3 at Week 15**).
- **Week 16 (Deployment & Academic Defense):** Final SAD/Dissertation printing, APK packaging, and UPSA project defense (**Milestone M4 at Week 16**).

```mermaid
gantt
    title Akwaaba Assist - 16-Week Modified Waterfall-to-Iterative Schedule (W1-W16)
    dateFormat YYYY-MM-DD
    axisFormat W%W

    section Phase 1: Waterfall Analysis & Design (W1-W6)
    W1-W2 Problem Definition & Proposal Alignment       :done, p1, 2026-01-05, 14d
    W3-W4 Institutional Content Audit (6 Agencies x 4)  :done, p2, 2026-01-19, 14d
    W5-W6 SAD Diagrams, NoSQL Schema & Architecture     :done, p3, 2026-02-02, 14d
    M1 Milestone W6 - SAD & Verified Content Freeze     :milestone, m1, 2026-02-15, 0d

    section Phase 2: Iterative Development Sprints (W7-W12)
    W7-W8 Sprint 1 - Flutter UI, ENG/TWI Toggle & Hive  :done, p4, 2026-02-16, 14d
    W9-W10 Sprint 2 - Khaya AI ASR/TTS & Temp Cleanup   :done, p5, 2026-03-02, 14d
    W11-W12 Sprint 3 - Confirmation Gate & Privacy Scrub:done, p6, 2026-03-16, 14d
    M2 Milestone W12 - Functional Prototype Complete    :milestone, m2, 2026-03-29, 0d

    section Phase 3: Testing, UAT & Refinement (W13-W15)
    W13-W14 Bilingual Twi QA & Automated Widget Tests   :done, p7, 2026-03-30, 14d
    W15 Offline Stress Testing & Citizen UAT Evaluation :done, p8, 2026-04-13, 7d
    M3 Milestone W15 - UAT & Quality Assurance Sign-Off :milestone, m3, 2026-04-19, 0d

    section Phase 4: Handover & Defense (W16)
    W16 Final Documentation Printing & Viva Preparation :active, p9, 2026-04-20, 7d
    M4 Milestone W16 - Final UPSA Project Submission    :milestone, m4, 2026-04-26, 0d
```

### 8.1 Milestone Deliverables Summary Table

| Milestone ID | Target Week | Phase Methodology | Key Deliverable & Exit Criteria | Status |
| :--- | :---: | :--- | :--- | :---: |
| **M1** | **Week 6 (W6)** | Waterfall Foundation | Approved Requirements Traceability Matrix (`FR-01..08`, `NFR-01..04`), frozen NoSQL `Map<String, String>` schema, and verified 24-entry bilingual content register. | `[x] Complete` |
| **M2** | **Week 12 (W12)** | Iterative Build (Sprints 1–3) | Feature-complete Android APK integrating Khaya AI Unified v1 (`/v1/asr`, `/v1/tts`, `/v1/translate`), Confirmation Gate, `PrivacySanitizer`, and offline Hive cache. | `[x] Complete` |
| **M3** | **Week 15 (W15)** | Iterative Verification & UAT | 100% passing automated tests (`test/widget_test.dart`), verified Twi audio/text accuracy, and validated ephemeral audio deletion (`finally` block). | `[x] Complete` |
| **M4** | **Week 16 (W16)** | Academic Closure | Print-ready `/docs/` suite (`SAD_Documentation.md`, `Content_Source_Register.md`, `API_and_Config_Inventory.md`) and UPSA final viva defense. | `[x] Complete` |

---

## 9. Prototype Budget Pie Chart & Financial Breakdown

The total approved prototype budget for **Akwaaba Assist** is **GHC 2,645.00**, allocated across nine operational and technical categories to support API consumption, field research, cloud infrastructure, and academic printing over the 16-week project lifecycle.

```mermaid
pie showData
    title Akwaaba Assist Prototype Budget Allocation (Total: GHC 2,645)
    "Internet & Mobile Data (GHC 480)" : 480
    "Contingency Reserve (GHC 470)" : 470
    "Field Research & Twi Validation (GHC 400)" : 400
    "Khaya AI STT / ASR API Credits (GHC 295)" : 295
    "NLP Intent Inference & Translation (GHC 235)" : 235
    "Firebase Cloud & Sync Quota (GHC 235)" : 235
    "SAD & Dissertation Printing (GHC 180)" : 180
    "Khaya AI TTS Audio Synthesis (GHC 175)" : 175
    "Domain & Documentation Hosting (GHC 175)" : 175
```

### 9.1 Detailed Prototype Budget Table

| # | Budget Line Item | Category Description | Cost (GHC) | Share (%) |
| :---: | :--- | :--- | ---: | ---: |
| 1 | **Internet** | Mobile broadband & 4G data bundles for development, Khaya AI API testing, and Firestore sync | 480.00 | 18.15% |
| 2 | **Contingency** | Reserve buffer for exchange-rate fluctuations on cloud/API credits and emergency hardware accessories | 470.00 | 17.77% |
| 3 | **Research** | Field visits to NHIS, NIA, Passport, DVLA, ECG, and SSNIT offices plus native Twi linguistic review | 400.00 | 15.12% |
| 4 | **STT (ASR)** | Khaya AI Unified v1 Speech-to-Text (`/v1/asr`) metered transcription quota for English and Twi testing | 295.00 | 11.15% |
| 5 | **Inference** | Query resolution, bilingual keyword benchmarking, and Khaya AI translation (`/v1/translate`) quota | 235.00 | 8.88% |
| 6 | **Firebase** | Cloud Firestore document reads/writes and cloud backup allocation during multi-device testing | 235.00 | 8.88% |
| 7 | **Printing** | Spiral/hardcover binding and colour printing of the SAD suite, source register, and final dissertation | 180.00 | 6.81% |
| 8 | **TTS** | Khaya AI Unified v1 Text-to-Speech (`/v1/tts`) audio generation credits (optimized via local caching) | 175.00 | 6.62% |
| 9 | **Domain** | Project documentation portal domain registration and SSL certificate for static verification docs | 175.00 | 6.62% |
| — | **TOTAL** | **Complete 16-Week UPSA Prototype Budget** | **2,645.00** | **100.00%** |

---

## 10. Print & Verification Sign-Off Block

| Role | Verification Responsibility | Status | Date |
| :--- | :--- | :---: | :---: |
| **Systems Analyst & Lead Developer** | Requirements Traceability (`FR-01..08`, `NFR-01..04`) & Mermaid Architecture Verification | `[x] Approved` | `2026-11-19` |
| **Bilingual Content & Twi Reviewer** | English (`eng`) and Twi (`twi`) equivalence across all 6 Services × 4 Intents (24 entries) | `[x] Approved` | `2026-11-19` |
| **Privacy & Security Auditor** | Zero-Auth compliance, compile-time `KHAYA_API_KEY` handling, and ephemeral audio deletion | `[x] Approved` | `2026-11-19` |
