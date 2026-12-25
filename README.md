# Akwaaba Assist

**A Multilingual Voice-First Mobile Assistant for Navigating Public Services in Ghana**  
*University of Professional Studies, Accra (UPSA) — Final-Year Interdisciplinary Project*

---

## Overview

**Akwaaba Assist** is an Android-first (minimum Android SDK 23, Dart 3.x, Material 3) informational prototype that provides verified, bilingual (**English `eng`** and **Twi `twi`**) step-by-step guidance across **6 core Ghanaian public services** and **4 canonical intents** (24 verified bilingual entries):

### 6 Bounded Ghanaian Public Services
1. **NHIS (`nhis`)** — National Health Insurance Scheme (`*929#`, MyNHIS App, Ghana Card linkage, district offices)
2. **Ghana Card (`ghana_card`)** — National Identification Authority (first-time registration, replacement, vouching, Premium Centres)
3. **Passport Services (`passport`)** — Ministry of Foreign Affairs (`passport.mfa.gov.gh`, standard vs. expedited fees, PACs)
4. **DVLA (`dvla`)** — Driver and Vehicle Licensing Authority (learner's permit, licence renewal, roadworthy inspection)
5. **ECG (`ecg`)** — Electricity Company of Ghana (`*226#`, ECG PowerApp, new meter wiring certificate, PURC tariffs)
6. **SSNIT (`ssnit`)** — Social Security and National Insurance Trust (`*711*9#` Ghana Card merger, Tier-1 pension contributions, SEED)

### 4 Bounded Intents per Service
- **`procedures`** — Step-by-step application, registration, and renewal workflows
- **`documents`** — Required supporting documents and eligibility checklists
- **`fees`** — Official statutory fees, tariffs, exemptions, and cashless payment channels
- **`centres`** — Head offices, regional/district branches, helpline numbers, and operating hours

---

## Project Structure

```text
akwaaba_assist/
├── AGENTS.md                        # Non-negotiable architectural rules (Rules 1–7)
├── pubspec.yaml                     # Dart 3.x & Material 3 dependencies + seed asset
├── analysis_options.yaml            # flutter_lints configuration
├── android/
│   ├── app/
│   │   ├── build.gradle             # minSdk = 23, com.upsa.akwaaba_assist
│   │   └── src/main/
│   │       └── AndroidManifest.xml  # INTERNET, ACCESS_NETWORK_STATE, RECORD_AUDIO
├── assets/
│   └── data/
│       └── seed_guidance.json       # 6 services × 4 intents = 24 bilingual (eng/twi) entries
├── docs/
│   ├── ARCHITECTURE.md              # Detailed system architecture & data-flow documentation
│   ├── SAD_Documentation.md         # Printable Systems Analysis & Design (SAD) + Mermaid suite
│   ├── Content_Source_Register.md   # Verified 6 institutions × 4 intents source register
│   └── API_and_Config_Inventory.md  # Khaya AI v1 API, Firestore collections & Android permissions
├── lib/
│   ├── main.dart                    # App entrypoint (Hive cache + Provider + Material 3)
│   ├── config/
│   │   └── firebase_config.dart     # Cloud Firestore config linked to Yahyayakub006@gmail.com
│   ├── models/
│   │   ├── app_language.dart        # ISO 639-3 codes (eng, twi, gaa, ewe, hau) & bounded enums
│   │   ├── service_guidance.dart    # Immutable ServiceGuidance & IntentContent (fromJson/toJson)
│   │   ├── public_service_model.dart# Map<String, String> service model
│   │   ├── guidance_entry.dart      # Map<String, String> guidance model + TTS script builder
│   │   └── query_resolution_result.dart
│   ├── services/
│   │   ├── intent_classifier.dart   # IntentMatch & BoundedIntentClassifier (English + Twi)
│   │   ├── khaya_ai_service.dart    # Khaya AI Unified v1 API (https://api.khaya.ai)
│   │   ├── privacy_sanitizer.dart   # Scrubs Ghana Card PINs, Passport numbers, & personal IDs
│   │   ├── guidance_repository.dart # Hive (guidance_cache_box) + offline getAllOffline/getById + Firestore sync
│   │   └── voice_audio_service.dart # Temp WAV recording & TTS playback with immediate cleanup
│   ├── providers/
│   │   ├── app_state_provider.dart  # ChangeNotifier + connectivity_plus + Hive language & sync state
│   │   └── akwaaba_provider.dart    # Unified voice, confirmation gate & app state provider
│   ├── screens/
│   │   ├── home_screen.dart         # Voice-first dashboard & 6 public service cards
│   │   ├── confirmation_gate_screen.dart # Mandatory "Is this what you asked?" gate
│   │   └── service_guidance_screen.dart  # 4-intent guidance tabs + TTS + TrustDisclaimerCard
│   └── widgets/
│       ├── language_switcher_button.dart # Manual ENG / TWI SegmentedButton
│       ├── service_card_widget.dart      # Service card with official USSD badge
│       └── trust_disclaimer_card.dart    # official_source_url, last_verified_date & disclaimer
└── test/
    └── widget_test.dart             # Automated tests verifying all 7 AGENTS.md rules
```

---

## Quick Start

```bash
# Install packages
flutter pub get

# Run tests
flutter test

# Launch with Khaya AI API Key (never hardcoded; read via String.fromEnvironment)
flutter run --dart-define=KHAYA_API_KEY=your_khaya_api_key
```
