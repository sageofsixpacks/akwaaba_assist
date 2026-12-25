# Akwaaba Assist — System Architecture & Academic Prototype Documentation

## 1. Executive Summary & Project Context
**Akwaaba Assist** (`com.upsa.akwaaba_assist`) is an Android-first (`minSdkVersion 23`, Dart 3.x, Material 3), offline-first, multilingual voice assistant developed as a **Final-Year Interdisciplinary Project at the University of Professional Studies, Accra (UPSA)**.

> **Non-Government Disclaimer**: Akwaaba Assist is an informational academic prototype designed to reduce linguistic and bureaucratic barriers to public-service information in Ghana. It is **NOT** an official government transaction application, has **zero user authentication**, and **never collects Ghana Card PINs, passport numbers, personal IDs, or financial payments**.

---

## 2. Non-Negotiable Architecture Invariants (`AGENTS.md`)

| Rule | Invariant | Implementation Mechanism |
| :--- | :--- | :--- |
| **1. Project** | UPSA Final-Year informational prototype, NOT an official government transaction app | Enforced via `TrustDisclaimerCard`, `WelcomeScreen`, `SettingsScreen`, and `assets/data/seed_guidance.json`. |
| **2. Zero Auth** | Never add login, sign-up, or user accounts | Zero auth dependencies (`firebase_auth` excluded); 100% open and account-free across all screens. |
| **3. Bounded Scope** | Exactly 6 Ghanaian public services (`nhis`, `ghana_card`, `passport`, `dvla`, `ecg`, `ssnit`) × 4 intents (`procedures`, `documents`, `fees`, `centres`) = 24 canonical guidance entries | Strictly enforced by `PublicServiceId`, `GuidanceIntent`, `BoundedIntentClassifier`, and `GeminiVoiceIntentService` JSON schema (`unknown` fallback for out-of-scope queries). |
| **4. Languages** | Manual English (`eng`/`en`) and Twi (`twi`) switching; all localized fields structured as `Map<String, String>` / `Map<String, List<String>>` so Ga (`gaa`), Ewe (`ewe`), and Hausa (`hau`) can be added without schema changes | Implemented via `LanguageProvider` (`shared_preferences`), `AppStrings`, `LanguageSwitcherButton`, `ServiceGuidance`, and `CuratedGuidanceDocument`. |
| **5. Speech, AI & Offline Audio** | Zero hardcoded keys; `GeminiVoiceIntentService` (`.env` / `String.fromEnvironment('GEMINI_API_KEY')`) + `KhayaAiService` Unified v1 (`https://api.khaya.ai`, `String.fromEnvironment('KHAYA_API_KEY')`); offline Twi audio via `GhanaNLP/stable-twi-tts` (`assets/audio/twi/`) and free on-device English TTS (`flutter_tts`) | Implemented in `lib/services/gemini_voice_intent_service.dart`, `lib/services/khaya_ai_service.dart`, `lib/services/voice_audio_service.dart`, and `tools/twi_tts/generate_twi_audio.py`. |
| **6. Privacy & Trust** | Never collect personal IDs; delete temporary audio files immediately after transcription; display `official_source_url`, `last_verified_date`, and disclaimer on every guidance screen | `PrivacySanitizer` scrubs Ghana Card PINs (`GHA-...`), Passport numbers, and 8–15 digit IDs; `finally` block deletes temp WAV clips; `TrustDisclaimerCard` renders provenance chips. |
| **7. Confirmation Gate** | Every voice query must pass through an *"Is this what you asked?"* screen with a text-edit fallback before showing guidance | Implemented in `lib/screens/confirmation_gate_screen.dart` (`VoiceConfirmationScreen` / `ConfirmationGateScreen`). |

---

## 3. End-to-End Voice & Offline Guidance Pipeline

```text
[WelcomeScreen -> LanguageSelectionScreen -> HomeScreen (4-Tab Shell)]
        │
        ▼ (Tap "Tap to ask" Mic)
[VoiceListeningScreen / ActiveListeningScreen]
  └── VoiceAudioService (`record`) ──► Records temp 16kHz mono WAV
        │
        ▼ (Tap "Stop & Submit")
[GeminiVoiceIntentService] (with local free-tier quota guard & Khaya ASR fallback)
  ├── POST Gemini Flash (`gemini-2.5-flash`) with strict 5-field JSON-only schema
  │   (Zero freeform government advice; out-of-scope / <0.55 clamps to "unknown")
  └── finally { audioFile.delete() }  ◄── (Rule 6: Immediate temp WAV deletion)
        │
        ▼
[PrivacySanitizer.sanitizeQuery()]    ◄── (Rule 6: Scrubs GHA-XXXXXXXXX-X / Passport / IDs)
        │
        ▼
[VoiceConfirmationScreen / ConfirmationGateScreen] ("Is this what you asked?")
  ├── Displays transcript, service badge + confidence %, Detected Goal, clip bar
  ├── "Show guidance →" | "Edit request (Type)" + Re-run Match | "Try speaking again"
  └── Safe Fallback UI with 6 quick-tap service buttons if service_id == "unknown"
        │
        ▼
[GuidanceDetailScreen / ServiceGuidanceScreen]
  ├── OfflineStatusBanner (cached guidance & Twi audio work 100% offline)
  ├── Top "Voice Narration" Card:
  │     ├── Default Offline Twi Audio (`audioplayers` -> `assets/audio/twi/{service}_{intent}_twi.mp3` generated via GhanaNLP/stable-twi-tts)
  │     └── Quick Toggle -> English text + free on-device English TTS (`flutter_tts`)
  ├── Numbered step-by-step cards + Required documents / Fees & steps / Service centres
  ├── Official Processing Fees warning box + "Visit Official Fee Schedule" external link
  ├── Optional Anonymous Feedback Form (1–5 rating -> Firestore `user_feedback` or Hive queue)
  └── Official Source URL, Last reviewed date & Non-Government Disclaimer (Rule 6)
```

---

## 4. Running, Testing & Building the Android APK

### Prerequisites
- Flutter SDK `>=3.19.0` (Dart `>=3.2.0 <4.0.0`)
- Android SDK (Minimum SDK `23`, Target SDK `34` configured in `android/app/build.gradle`)
- Local `.env` file containing `GEMINI_API_KEY` (ignored by `.gitignore`; never commit secrets)

### Commands
```bash
# 1. Fetch dependencies
flutter pub get

# 2. Run static analysis
flutter analyze

# 3. Run all unit, widget & functional tests
flutter test --reporter expanded

# 4. Build release Android APK for test phones
flutter build apk --release
# Expected output: build/app/outputs/flutter-apk/app-release.apk
```
