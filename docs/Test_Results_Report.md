# Akwaaba Assist — Automated Unit & Widget Test Documentation Report

**Project Title:** Akwaaba Assist — A Multilingual Voice-First Mobile Assistant for Navigating Public Services in Ghana  
**Institution:** University of Professional Studies, Accra (UPSA) — Final-Year Interdisciplinary Project  
**Document ID:** `UPSA-TEST-AKWAABA-2026-V3`  
**Execution Date:** `2026-11-19`

---

## 1. Verified Execution Summary (Real Command Outputs)

| Verification Step | Command | Result | Verified Output Details |
| :--- | :--- | :---: | :--- |
| **Dependency Resolution** | `flutter pub get` | **PASSED** | Exit code `0`; all dependencies resolved cleanly (including `record 6.2.1`, `flutter_tts`, `audioplayers`, `hive_flutter`, `cloud_firestore`, `flutter_dotenv`). |
| **Static Analysis** | `flutter analyze` | **PASSED (0 Errors, 0 Warnings)** | `0` compile errors and `0` warnings across all Dart files (`52` `info`-level Flutter 3.47+ deprecation/style notices only). |
| **Automated Test Suite** | `flutter test --reporter expanded` | **PASSED (31 Passed, 0 Failed)** | Exit code `0` (`00:11 +31: All tests passed!`) across all 8 test files in `test/`. |
| **Release Android APK Build** | `flutter build apk --release` | **PASSED** | Exit code `0`; built `build/app/outputs/flutter-apk/app-release.apk` (`53.1 MB`, `55,669,580` bytes) with Gradle `9.5.0`, AGP `9.3.1`, Kotlin `2.4.20`, and Android SDK 36. |

---

## 2. Complete Automated Test Suite Results (`test/` — 8 Test Files, 31/31 Passed)

| # | Test File | Scope & Coverage | Status |
| :---: | :--- | :--- | :---: |
| 1 | `test/language_provider_test.dart` | `LanguageProvider` (`twi` / `en` / `eng`), `SharedPreferences` persistence, zero state loss across toggles, `AppStrings`, and `AppTheme`. | **PASSED** |
| 2 | `test/gemini_voice_intent_service_test.dart` | Mocked Gemini Flash JSON envelopes across all 6 services (Twi & English), out-of-scope `unknown` clamping, low-confidence `< 0.55` clamping, `PrivacySanitizer` redaction, `finally` temp WAV deletion, and local free-tier quota guard. | **PASSED** |
| 3 | `test/offline_cache_and_audio_mapper_test.dart` | Offline Hive/seed loading of all 6 services & 24 `CuratedGuidanceDocument` entries, `last_verified_date`, `official_source_url`, 24 bundled `stable-twi-tts` MP3 assets in `assets/audio/twi/`, and silent offline `syncFromFirestore()`. | **PASSED** |
| 4 | `test/functional_scenarios_test.dart` | **Scenario A:** Unsupported question safe fallback; **Scenario B:** Voice-to-text edit fallback (`Edit request (Type)` -> `Re-run Intent Matching` -> `Show guidance`); **Scenario C:** Indicative fee disclaimers & `OfflineStatusBanner`. | **PASSED** |
| 5 | `test/onboarding_flow_test.dart` | `WelcomeScreen` -> `LanguageSelectionScreen` (Twi/English ready + Ga/Ewe/Hausa "Coming later") -> `HomeScreen`. | **PASSED** |
| 6 | `test/home_navigation_shell_test.dart` | 4-tab Bottom Navigation Bar (`Home`, `Services`, `Saved`, `Settings`), Home Hero, Popular Services grid, real guidance navigation, and persistent disclaimer card. | **PASSED** |
| 7 | `test/settings_and_feedback_test.dart` | `SettingsScreen`, Safe Fallback 6 quick-tap service buttons, and `AnonymousFeedbackService` offline queueing + PII redaction (`user_feedback`). | **PASSED** |
| 8 | `test/widget_test.dart` | End-to-end regression suite verifying all 7 `AGENTS.md` rules, `KhayaAiService` SHA-256 TTS caching, `ActiveListeningScreen`, `ConfirmationGateScreen`, `ServiceGuidanceScreen`, and `/docs/` SAD tables/Mermaid syntax. | **PASSED** |

---

## 3. Release Android APK Artifact

- **Relative Path:** `build/app/outputs/flutter-apk/app-release.apk`
- **Absolute Path:** `C:\Users\TestAdmin\.gemini\antigravity\scratch\akwaaba_assist\build\app\outputs\flutter-apk\app-release.apk`
- **Package ID:** `com.upsa.akwaaba_assist`
- **Artifact Size:** `53.1 MB` (`55,669,580` bytes)
- **Android Build Toolchain:** Gradle `9.5.0`, Android Gradle Plugin `9.3.1`, Kotlin `2.4.20`, JDK `17.0.21`

---

## 4. Reproducible Verification Commands

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Run static analyzer
flutter analyze

# 3. Execute all 8 test files (31/31 tests)
flutter test --reporter expanded

# 4. Build demonstrable release Android APK
flutter build apk --release
# Output APK: build/app/outputs/flutter-apk/app-release.apk
```
