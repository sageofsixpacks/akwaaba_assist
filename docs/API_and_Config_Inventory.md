# Akwaaba Assist — API, Cloud Firestore & Android Configuration Inventory

**Project Title:** Akwaaba Assist — A Multilingual Voice-First Mobile Assistant for Navigating Public Services in Ghana  
**Institution:** University of Professional Studies, Accra (UPSA) — Final-Year Interdisciplinary Project  
**Document ID:** `UPSA-API-AKWAABA-2026-V1`  
**Security Classification:** Public Technical Inventory (**Contains ZERO API Keys, Tokens, or Secrets**)  
**Last Verified Date:** `2026-11-19`

---

## 1. Secret Management & Zero-Credential-Exposure Policy

In strict compliance with **`AGENTS.md` Rule 5 (Speech & Translation)** and **Rule 6 (Privacy & Trust)**:
- **Zero Hardcoded Secrets:** No API keys, Bearer tokens, or private credentials exist in source code, assets, tests, or documentation.
- **Compile-Time Environment Injection:** The Khaya AI API credential is read exclusively at compile time via Dart's environment constant mechanism in `lib/services/khaya_ai_service.dart`:
  ```dart
  static const String _envApiKey = String.fromEnvironment('KHAYA_API_KEY');
  ```
- **Build & Run Command Syntax (Placeholder Only):**
  ```bash
  flutter run --dart-define=KHAYA_API_KEY=<YOUR_KHAYA_API_KEY_PLACEHOLDER>
  flutter build apk --release --dart-define=KHAYA_API_KEY=<YOUR_KHAYA_API_KEY_PLACEHOLDER>
  ```
- **Graceful Degradation:** When `KHAYA_API_KEY` is omitted during offline or local testing (`isConfigured == false`), `KhayaAiService` fails fast with a clear user-facing message and seamlessly routes the citizen to the **Confirmation Gate text-edit fallback** so all 24 offline guidance entries remain 100% accessible.

---

## 2. Khaya AI Unified v1 API Inventory (`https://api.khaya.ai`)

All speech recognition, translation, and speech synthesis requests are handled by `KhayaAiService` (`lib/services/khaya_ai_service.dart`) over HTTPS (`TLS 1.2+`) against the base URL `https://api.khaya.ai`.

### 2.1 Master Endpoint Summary Table

| Endpoint ID | HTTP Method & Path | Full Endpoint URI | Content-Type | Timeout | Primary Purpose | Codebase Method |
| :--- | :--- | :--- | :--- | :---: | :--- | :--- |
| **KHAYA-ASR-01** | `POST /asr/v1/transcribe` (alias `/v1/asr`) | `https://api.khaya.ai/asr/v1/transcribe?language={lang}` | `audio/wav` (raw bytes) | `30s` | Enforces 25 MB check; transcribes spoken WAV audio (`eng` or `twi`) to text; deletes temp audio file in `finally` block. | `KhayaAiService.transcribeAudio()` |
| **KHAYA-TTS-01** | `POST /tts/v1/synthesize` (alias `/v1/tts`) | `https://api.khaya.ai/tts/v1/synthesize` | `application/json` | `30s` | Checks `<appDocsDir>/tts_<sha256>.mp3` first (0 credits offline); synthesizes MP3 speech (`speaker_id: female`, `format: mp3`, `stream: false`) on cache miss. | `KhayaAiService.synthesizeSpeech()` |
| **KHAYA-TRN-01** | `POST /translate/v1/translate` (alias `/v1/translate`) | `https://api.khaya.ai/translate/v1/translate` | `application/json` | `30s` | Optional fallback translating query text between English and Ghanaian languages (`eng` <-> `twi`). | `KhayaAiService.translateText()` |

### 2.2 Common HTTP Authentication & Transport Headers

| Header Name | Header Value Pattern | Secret Exposure Risk | Notes |
| :--- | :--- | :---: | :--- |
| `Authorization` | `Bearer <KHAYA_API_KEY_FROM_DART_DEFINE>` | **None (Injected at build time)** | Mandatory on all Khaya AI v1 calls (`AGENTS.md` Rule 5). |
| `Accept` | `application/json` (or `audio/mpeg, audio/mp3, application/octet-stream, application/json` for TTS) | None | Negotiates JSON transcript or binary MP3 stream response. |
| `Content-Type` | `audio/wav` (`/asr/v1/transcribe`) or `application/json` (`/tts/v1/synthesize`, `/translate/v1/translate`) | None | Set per endpoint specification. |

### 2.3 Detailed Endpoint Contract Specifications

#### A. Speech-to-Text (ASR) — `POST https://api.khaya.ai/asr/v1/transcribe?language=$languageCode`
- **Pre-Upload Validation:** Enforces a strict **25 MB** (`26,214,400` bytes) file-size check before reading or uploading bytes.
- **Query Parameter:** `language=$languageCode` (`eng`, `twi`, extensible to `gaa`, `ewe`, `hau`).
- **Request Body:** Raw binary audio bytes (`Content-Type: audio/wav`, `30s` timeout).
- **Expected Response (`200 OK`, `application/json`):**
  ```json
  {
    "text": "Me pɛ sɛ meyɛ me NHIS krataa foforɔ",
    "language": "twi"
  }
  ```
- **Mandatory Privacy Cleanup (`AGENTS.md` Rule 6):**
  The `finally` block in `KhayaAiService.transcribeAudio()` unconditionally deletes `audioFile` from the device filesystem immediately after the HTTP response completes or throws.

#### B. Text-to-Speech (TTS) with Local SHA-256 MP3 Cache — `POST https://api.khaya.ai/tts/v1/synthesize`
- **Offline-First SHA-256 Cache Lookup:**
  Computes `SHA-256("$languageCode|$speakerId|$text")` and checks `<appDocsDir>/tts_<hash>.mp3` first. If the cached MP3 exists and is non-empty, it returns immediately (**0 API credits consumed, works 100% offline**).
- **Request Format on Cache Miss (`application/json`, `30s` timeout):**
  ```json
  {
    "text": "To renew your NHIS membership or link your Ghana Card, dial star 9 2 9 hash...",
    "language": "eng",
    "speaker_id": "female",
    "format": "mp3",
    "stream": false
  }
  ```
- **Expected Response (`200 OK`):**
  Binary MP3 audio stream saved to `<appDocsDir>/tts_<hash>.mp3` and returned as a `File`.

#### C. Neural Machine Translation — `POST https://api.khaya.ai/translate/v1/translate`
- **Request Format (`application/json`, `30s` timeout):**
  ```json
  {
    "text": "How much is a standard 32-page Ghana passport?",
    "in": "How much is a standard 32-page Ghana passport?",
    "source_language": "eng",
    "target_language": "twi",
    "lang": "eng-twi"
  }
  ```
- **Expected Response (`200 OK`, `application/json`):**
  ```json
  {
    "translation": "Ghana passport krataafa 32 no boɔ yɛ sɛn?"
  }
  ```

### 2.4 `KhayaApiException` Error Handling Matrix

| Condition / HTTP Status | Factory / Handler | User-Friendly Error Message Behaviour |
| :--- | :--- | :--- |
| **HTTP 401 / 403** (Missing/Invalid Key) | `KhayaApiException.unauthorized()` | Prompts user to verify `KHAYA_API_KEY` configuration or continue using text input. |
| **HTTP 402** (Credits Exhausted) | `KhayaApiException.creditsExhausted()` | Explains that voice credits are exhausted while offline text guidance and cached MP3 audio remain available. |
| **HTTP 413 / > 25 MB** (File Too Large) | `KhayaApiException.fileTooLarge()` | Rejects audio uploads exceeding 25 MB before network transmission and prompts for a shorter recording. |
| **HTTP 429** (Rate Limited) | `KhayaApiException.rateLimited()` | Informs the user that too many requests were sent and asks them to wait a few seconds. |
| **30s Timeout** (`TimeoutException`) | `KhayaApiException.timeout()` | Warns of a slow network connection after 30 seconds and offers the Confirmation Gate text-edit fallback. |
| **No Internet** (`SocketException`) | `KhayaApiException.noInternet()` | Notifies user of offline state while preserving full offline access to all 24 guides and cached TTS MP3s. |

---

## 3. Firebase Cloud Firestore & Local Storage Inventory

**Akwaaba Assist** uses an **offline-first hybrid repository** (`GuidanceRepository` in `lib/services/guidance_repository.dart`). The app boots immediately from bundled `assets/data/seed_guidance.json` and local Hive cache (`guidance_cache_box`), and optionally performs a read-only synchronization with Cloud Firestore (`services` collection) when online.

- **Linked Firebase Administrator Account:** `Yahyayakub006@gmail.com` (`FirebaseConfig.adminEmail` in `lib/config/firebase_config.dart`, `.firebaserc`, `firebase.json`, and `firestore.rules`).
- **End-User Mobile Posture (`AGENTS.md` Rule 2):** The mobile app itself has **zero citizen authentication** (`firebase_auth` is never included); citizens read public guidance anonymously while administrative content publishing in the Firebase Console is restricted to `Yahyayakub006@gmail.com`.

### 3.1 Cloud Firestore Collections Inventory

| Collection Name | Entity Mapping | Cardinality | Access Mode (Client) | Primary Key Format | Purpose |
| :--- | :--- | :---: | :---: | :--- | :--- |
| `services` | `SERVICE_DOCUMENT` (`ServiceGuidance`) | **6 Documents** | **Read-Only** (`get`) | `nhis`, `ghana_card`, `passport`, `dvla`, `ecg`, `ssnit` | Primary service metadata synced by `GuidanceRepository.syncFromFirestore()`. |
| `service_guidance` | `CURATED_GUIDANCE` (`CuratedGuidanceDocument`) | **24 Documents** (`6 × 4`) | **Read-Only** (`get`) | `{service_id}_{intent_category}` (e.g., `nhis_procedures`) | Full curated Firestore schema (`title_twi`, `title_en`, `steps_twi`, `steps_en`, `documents_twi`, `documents_en`, `indicative_fees.is_verified`, `centres`, `official_source_url`, `last_verified_date`, `audio_twi_asset`). |
| `guidance_entries` | `INTENT_GUIDANCE` (`GuidanceEntry`) | **24 Documents** (`6 × 4`) | **Read-Only** (`get`) | `{service_id}_{intent}` (e.g., `nhis_procedures`, `ecg_fees`) | Verified bilingual (`eng`/`twi`) procedures, documents, fees, and centres guidance structured as `Map<String, String>` / `Map<String, List<String>>`. |
| `service_centres` | `SERVICE_CENTRE` | **Regional Directory** | **Read-Only** (`get`) | `{service_id}_{region}_{branch}` | Structured branch addresses, landmarks, helplines, and operating hours for the 6 institutions. |
| `user_feedback` | `ANONYMOUS_FEEDBACK` (`AnonymousFeedbackEntry`) | Append-Only | **Create-Only** (`add`) | Auto-ID | Optional anonymous 1–5 clarity rating + `PrivacySanitizer`-scrubbed comment (zero name, phone, or government IDs). Queued in Hive when offline. |

### 2.5 Google Gemini Flash API & Offline `GhanaNLP/stable-twi-tts` Audio Inventory

| Component | Endpoint / Asset Path | Secret / Config Source | Purpose & Budget Protection |
| :--- | :--- | :--- | :--- |
| **Gemini Flash Multimodal ASR + Intent** | `POST https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent` | `GEMINI_API_KEY` via `.env` (`flutter_dotenv`) or `--dart-define=GEMINI_API_KEY` (zero hardcoded keys) | Strict 5-field JSON-only output (`transcript`, `detected_language`, `service_id`, `intent_category`, `confidence_score`); zero freeform government advice; protected by local Hive quota guard (`maxDailyApiCalls = 100`, `maxSessionApiCalls = 30`). |
| **Offline Twi TTS Assets (`GhanaNLP/stable-twi-tts`)** | `assets/audio/twi/{service_id}_{intent_category}_twi.mp3` (24 bundled files) | Generated offline via `tools/twi_tts/generate_twi_audio.py` (`--language mixed --voice twi-1`) | Zero runtime API cost; instant offline Twi playback via `audioplayers` for all 6 services × 4 intents. |
| **On-Device English TTS** | Native Android TTS (`flutter_tts`, `en-GH`) | On-device (no API key) | Free on-device English speech playback on `GuidanceDetailScreen`. |

> **Zero User Collections (`AGENTS.md` Rule 2 & Rule 6):** There are **NO** `users`, `sessions`, `queries`, `voice_logs`, or `analytics` collections in Firestore. The client never writes user queries or personal data to Firebase.

### 3.2 Cloud Firestore Security Rules (`firestore.rules` — Linked to `Yahyayakub006@gmail.com`)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Public read-only access for verified public service guidance (Zero Citizen Auth)
    // Content admin writes restricted to Yahyayakub006@gmail.com
    match /services/{serviceId} {
      allow read: if serviceId in ['nhis', 'ghana_card', 'passport', 'dvla', 'ecg', 'ssnit'];
      allow write: if request.auth != null && request.auth.token.email == 'Yahyayakub006@gmail.com';
    }
    match /guidance_entries/{entryId} {
      allow read: if true;
      allow write: if request.auth != null && request.auth.token.email == 'Yahyayakub006@gmail.com';
    }
    match /service_centres/{centreId} {
      allow read: if true;
      allow write: if request.auth != null && request.auth.token.email == 'Yahyayakub006@gmail.com';
    }
    // Deny all other collections by default
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

### 3.3 On-Device Local Persistence & Cache Inventory

| Storage Store | Technology | Identifier / Path | Persistence Lifecycle | Security & Privacy Notes |
| :--- | :--- | :--- | :--- | :--- |
| **Bundled Seed Asset** | Flutter AssetBundle JSON | `assets/data/seed_guidance.json` | Read-only (compiled into APK) | Seeds Hive on first launch with all 6 services × 4 intents (24 bilingual entries). |
| **Offline Guidance & Language Cache** | Hive Key-Value Box | `guidance_cache_box` (keys: `nhis`..`ssnit`, `__preferred_language__`) | Persistent across app restarts | Powers synchronous `getAllOffline()` & `getById()` plus persisted `eng`/`twi` language state. |
| **Ephemeral Voice Recording** | OS Temp Directory (`path_provider`) | `${tempDir}/akwaaba_query_<timestamp>.wav` | **Ephemeral (`< 30 seconds`)** | Deleted immediately inside `KhayaAiService.transcribeAudio()` `finally` block (`AGENTS.md` Rule 6). |
| **Offline TTS MP3 Cache** | App Documents Directory | `<appDocsDir>/tts_<sha256>.mp3` | Persistent offline audio cache | Keyed by `SHA-256(languageCode, speakerId, text)`; replays offline using 0 Khaya API credits. |

---

## 4. Android Configuration & Permissions Inventory

### 4.1 Android Build & Platform Parameters (`android/app/build.gradle`)

| Parameter | Configured Value | Architectural Rationale |
| :--- | :--- | :--- |
| `namespace` / `applicationId` | `com.upsa.akwaaba_assist` | Unique UPSA academic prototype package identifier. |
| `minSdkVersion` | `23` (Android 6.0 Marshmallow) | Ensures compatibility with budget Android devices widely used across Ghana (`NFR-03`). |
| `compileSdk` / `targetSdkVersion` | `34` (Android 14) | Complies with modern Android runtime permission and package visibility standards. |
| `android:usesCleartextTraffic` | `"false"` | Blocks unencrypted HTTP connections; enforces HTTPS/TLS across all network calls (`NFR-04`). |

### 4.2 Declared Android Manifest Permissions (`android/app/src/main/AndroidManifest.xml`)

| Permission Constant | Protection Level | Runtime Prompt Required? | Justification & Usage Scope |
| :--- | :--- | :---: | :--- |
| `android.permission.INTERNET` | Normal | No | Required for HTTPS calls to `https://api.khaya.ai` (`/v1/asr`, `/v1/translate`, `/v1/tts`), optional Firestore read sync, and opening `official_source_url` links. |
| `android.permission.ACCESS_NETWORK_STATE` | Normal | No | Allows graceful detection of offline state so the app falls back to `akwaaba_guidance_cache_v1` / `seed_guidance.json` without hanging. |
| `android.permission.RECORD_AUDIO` | **Dangerous** | **Yes** (`Permission.microphone.request()`) | Required exclusively when the citizen taps the Microphone button to record a voice query. If denied, the citizen can still use text search and full touch navigation. |

### 4.3 Android 11+ (`API 30+`) Package Visibility `<queries>` Declaration

To allow citizens to tap and verify the `official_source_url` chip on `TrustDisclaimerCard` via `url_launcher`, `AndroidManifest.xml` declares:

```xml
<queries>
    <intent>
        <action android:name="android.intent.action.VIEW" />
        <data android:scheme="https" />
    </intent>
</queries>
```

### 4.4 Explicitly Omitted Permissions (Privacy-by-Design Verification)

To guarantee citizen trust and strict adherence to **`AGENTS.md` Rule 2 & Rule 6**, the following permissions are **strictly excluded** from `AndroidManifest.xml`:

| Omitted Permission Category | Excluded Android Permission Constants | Privacy Rationale |
| :--- | :--- | :--- |
| **Location / GPS** | `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | Service centres are browsed by region/district without tracking citizen movement. |
| **Contacts & Accounts** | `READ_CONTACTS`, `GET_ACCOUNTS` | Zero authentication (`Rule 2`) and zero social graph access. |
| **External Shared Storage** | `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` | Voice recordings use isolated app cache (`getTemporaryDirectory()`) and are deleted immediately (`Rule 6`). |
| **Camera & Biometrics** | `CAMERA`, `USE_BIOMETRIC` | Akwaaba Assist is an informational guide and never captures ID cards, faces, or fingerprints. |
| **Phone & SMS State** | `READ_PHONE_STATE`, `SEND_SMS`, `CALL_PHONE` | USSD shortcodes (`*929#`, `*226#`, `*711*9#`) are displayed as informational badges only; the app never reads SIM/IMEI identifiers. |
