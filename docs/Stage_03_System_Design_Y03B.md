# Stage 03: Finalized System Design, Schema, Interfaces & Threat Model (Y03-B)
**Project:** Akwaaba Assist (UPSA Final-Year Interdisciplinary Project)
**Author:** Samuel (Deliverable: Y03-B)
**Status:** Visuals Approved (`S03`); System Design Ready for Gate G03 Sign-Off

---

## 1. Visual Sign-Off & Layered System Architecture
The low-fidelity wireframes, high-contrast Ghana-inspired Material 3 color tokens, and reusable widget sketches defined in `Stage_03_Design_S03.md` are approved as the baseline UI contract for Stage 04.

### 4-Layer Application Architecture
1. **Presentation Layer (`lib/screens/`, `lib/widgets/`):** Display-only Flutter Material 3 widgets (`HomeScreen`, `ConfirmationGateScreen`, `ServiceGuidanceScreen`, `LanguageSwitcherButton`, `ServiceCardWidget`, `TrustDisclaimerCard`).
2. **State Management Layer (`lib/providers/`):** `AppStateProvider` and `AkwaabaProvider` (`ChangeNotifier`) managing active language (`eng` / `twi`), connectivity status, voice recording states, and confirmation gate routing.
3. **Domain & Service Layer (`lib/services/`):**
   * `PrivacySanitizer`: Strips Ghana Card PINs, Passport numbers, and phone numbers before external processing.
   * `BoundedIntentClassifier`: Maps queries strictly to the 6 services × 4 intents matrix.
   * `KhayaAiService`: Connects to Khaya AI v1 API (`https://khaya.ai`) for English/Twi speech-to-text (ASR) and text-to-speech (TTS).
   * `VoiceAudioService`: Handles temporary `.wav` recording and immediate file deletion.
4. **Data & Persistence Layer (`lib/repositories/`, `assets/`):** Offline-first `GuidanceRepository` reading bundled `assets/data/seed_guidance.json`, caching in local Hive (`guidance_cache_box`), and syncing verified updates from Cloud Firestore.

### End-to-End Voice Query Data Flow
```text
[User Speech] 
     │
     ▼
[VoiceAudioService] ──(Temp WAV)──> [KhayaAiService ASR]
                                           │
                                           ▼ (Raw Transcript)
                                   [PrivacySanitizer] (Scrubs IDs/PINs)
                                           │
                                           ▼ (Clean Text)
                              [BoundedIntentClassifier]
                                   │              │
                        (Valid 6x4 Match)   (Out-of-Scope)
                                   │              │
                                   ▼              ▼
                     [ConfirmationGateScreen]  [SCR-05 Fallback]
                        │              │
                 (Yes, Continue)  (No, Retry)
                        │              │
                        ▼              └──> [Return to Mic]
             [ServiceGuidanceScreen]
                        │
                        ▼
      [GuidanceRepository: Hive -> Seed JSON -> Firestore]
```

---

## 2. Data Schema (Cloud Firestore & Local Hive Cache)
Both Cloud Firestore (`service_guidance` collection) and local Hive storage (`guidance_cache_box`) enforce the exact same immutable JSON schema (`ServiceGuidance` & `IntentContent`):

| Field Name | Data Type | Required | Description & Constraints |
| :--- | :--- | :--- | :--- |
| `service_id` | `String` | Yes | Bounded enum: `nhis`, `ghana_card`, `passport`, `dvla`, `ecg`, `ssnit` |
| `service_name_en` | `String` | Yes | Official English agency title |
| `service_name_tw` | `String` | Yes | Verified Twi agency title |
| `ussd_code` | `String` | No | Official short code (e.g., `*929#`, `*226#`, `*711*9#`) or empty string |
| `official_source_url` | `String` | Yes | Verified `https://` government URL |
| `last_verified_date` | `String` | Yes | ISO-8601 date (`YYYY-MM-DD`) |
| `intents` | `Map` | Yes | Contains 4 keys: `procedures`, `documents`, `fees`, `centres` |
| `intents.<key>.text_en` | `String` | Yes | Plain-language English guidance steps/details |
| `intents.<key>.text_tw` | `String` | Yes | Verified Twi guidance steps/details |

---

## 3. Widget Interface Contracts (`lib/widgets/`)
To enable clean UI implementation in Stage 04 without coupling widgets to backend logic, each reusable widget exposes strict typed inputs and callbacks:

1. **`LanguageSwitcherButton`**
   * **Inputs:** `AppLanguage currentLanguage`, `ValueChanged<AppLanguage> onLanguageChanged`
   * **Contract:** Renders `ENG` and `TWI` segments; invokes `onLanguageChanged` on tap without mutating storage directly.
2. **`ServiceCardWidget`**
   * **Inputs:** `String serviceId`, `String title`, `String badgeText`, `IconData icon`, `VoidCallback onTap`
   * **Contract:** Display-only card (`minHeight: 110dp`); triggers `onTap` to open `ServiceGuidanceScreen`.
3. **`TrustDisclaimerCard`**
   * **Inputs:** `String officialSourceUrl`, `String lastVerifiedDate`, `AppLanguage language`
   * **Contract:** Renders clickable/copyable official source URL, verification date, and localized non-government disclaimer banner.

---

## 4. Stage 04 UI Test Fixtures (Mock Data)
These sample JSON fixtures allow isolated widget testing in Stage 04 before live Firestore or Khaya AI API keys are connected:

```json
{
  "service_id": "nhis",
  "service_name_en": "National Health Insurance Scheme (NHIS)",
  "service_name_tw": "Apɔwmuden Nhyehyɛe (NHIS)",
  "ussd_code": "*929#",
  "official_source_url": "https://nhis.gov.gh",
  "last_verified_date": "2026-12-01",
  "intents": {
    "fees": {
      "text_en": "Standard adult renewal fee is GHS 28.00 via *929# Mobile Money. Children under 18, pregnant women, and adults aged 70+ are exempt from processing fees.",
      "text_tw": "Mpanyinfoɔ NHIS foforɔ yɛ GH₵ 28.00 wɔ *929# Mobile Money so. Mmofra a wɔnnii mfeɛ 18, apemfoɔ, ne mpanyinfoɔ a wɔadi mfeɛ 70 ne akyiri nntua hwee."
    }
  }
}
```

---

## 5. STRIDE Threat Model & Security Controls
Aligned with Ghana's **Data Protection Act, 2012 (Act 843)** and `AGENTS.md` security rules:

| Threat Category | Specific Risk | Mitigation Control | Verification Stage |
| :--- | :--- | :--- | :--- |
| **Spoofing** | Users mistaking Akwaaba Assist for an official government portal. | Pin `TrustDisclaimerCard` with official `.gov.gh` URLs on every guidance screen. | Stage 04 & 08 |
| **Tampering** | Unauthorized edits to official fees or USSD codes in Firestore. | Lock `firestore.rules` to read-only for public app clients; restrict writes to admin accounts. | Stage 05 & 07 |
| **Information Disclosure** | Users speaking Ghana Card PINs (`GHA-...`) or Passport numbers into the mic, or leaking API keys in GitHub. | `PrivacySanitizer` scrubs ID patterns before logging/API calls; `VoiceAudioService` deletes `.wav` files immediately; `KHAYA_API_KEY` injected via `--dart-define`. | Stage 05, 06 & 08 |
| **Denial of Service** | Poor mobile data blocking access to guidance inside service centres. | Bundle all 24 entries in `seed_guidance.json` and cache updates locally in Hive. | Stage 05 & 08 |
| **Elevation of Privilege** | Out-of-scope prompts forcing the assistant to give unverified legal/medical advice. | Enforce `BoundedIntentClassifier` + mandatory `ConfirmationGateScreen` restricting output strictly to the 24 verified entries. | Stage 06 & 07 |
