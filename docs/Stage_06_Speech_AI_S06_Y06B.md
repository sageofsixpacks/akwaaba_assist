# Stage 06: Speech & AI Integration, Bilingual Question Templates & Benchmarks (S06 & Y06-B)
**Project:** Akwaaba Assist (UPSA Final-Year Project)
**Author:** Samuel (Deliverables: S06 & Y06-B)
**Status:** Verified & Ready for Gate G06 Review

---

## 1. Bilingual Question Templates (`S06`)
These verified English (`eng`) and Twi (`twi`) voice prompt templates cover all 6 bounded services and 4 intents for testing ASR transcription and intent classification:

* **NHIS (`nhis` — `fees` / `procedures`):**
  * **English:** *"How do I renew my NHIS card on my phone?"*
  * **Twi:** *"Mɛyɛ dɛn ayɛ me NHIS krataa foforɔ wɔ me foonu so?"*
* **Ghana Card (`ghana_card` — `documents` / `procedures`):**
  * **English:** *"What documents do I need to replace a lost Ghana Card?"*
  * **Twi:** *"Nkrataa bɛn na mehia de asesa me Ghana Card a ayera?"*
* **Passport (`passport` — `centres` / `fees`):**
  * **English:** *"How much is a standard Ghana passport and where do I go?"*
  * **Twi:** *"Ghana passport foforɔ yɛ sɛn na ɛhe na mɛkɔ?"*
* **DVLA (`dvla` — `procedures` / `fees`):**
  * **English:** *"What are the steps for DVLA roadworthy renewal?"*
  * **Twi:** *"Ɔkwan bɛn na mɛfa so ayɛ me DVLA roadworthy foforɔ?"*
* **ECG (`ecg` — `procedures` / `centres`):**
  * **English:** *"How do I buy prepaid power using the ECG short code?"*
  * **Twi:** *"Mɛyɛ dɛn atɔ ECG prepaid wɔ me foonu so?"*
* **SSNIT (`ssnit` — `procedures` / `documents`):**
  * **English:** *"How can I merge my SSNIT number with my Ghana Card?"*
  * **Twi:** *"Mɛyɛ dɛn aka me SSNIT nɔma ne me Ghana Card abɔ mu?"*

---

## 2. Mock Voice & Confirmation Gate States (`S06`)
These state payloads verify UI and provider transitions without spending live API credits:

1. **Listening State (`isRecording: true`):** Microphone active, recording timer running, temporary `.wav` buffer open (`VoiceAudioService`).
2. **Valid Bounded Match (`ConfirmationGateScreen`):**
   * `rawTranscript`: `"How do I renew my NHIS card on my phone?"`
   * `detectedServiceId`: `"nhis"` | `detectedIntentId`: `"procedures"`
   * `prompt`: *"Is this what you asked?"* -> **Yes, Continue** routes to `ServiceGuidanceScreen`.
3. **Out-of-Scope Fallback State (`SCR-05`):**
   * `rawTranscript`: `"What is the weather in Accra today?"`
   * `detectedServiceId`: `null` -> Routes safely to the 6-service fallback selector without fabricating answers.
4. **Privacy Redaction State (`PrivacySanitizer`):**
   * `rawInput`: `"My Ghana Card is GHA-712345678-9, check NHIS"` -> Sanitized to `"My Ghana Card is [REDACTED_ID], check NHIS"` before logging or API transmission.

---

## 3. Safe Testing & API Key Instructions (`S06`)
* **Never Hardcode Keys:** API credentials (such as `KHAYA_API_KEY`) must never be written inside Dart source files or committed to GitHub.
* **Safe Local Run Command:**
  ```powershell
  flutter run --dart-define=KHAYA_API_KEY=your_key_here
  ```
* **Audio File Cleanup:** Confirm temporary `.wav` recordings are purged immediately after transcription or cancellation (`VoiceAudioService`).

---

## 4. Speech Adapter Audit & Benchmark Results (`Y06-B`)
Audited the speech and intent pipeline (`khaya_ai_service.dart`, `voice_audio_service.dart`, `intent_classifier.dart`, and `akwaaba_provider.dart`):

* **Direct Speech & TTS Integration:** Verified `KhayaAiService` handles English (`eng`) and Twi (`twi`) ASR transcription and TTS playback grounded strictly to verified `seed_guidance.json` `tts_script` entries.
* **Intent Classifier & Gate Enforcement:** `BoundedIntentClassifier` maps bilingual keywords deterministically to the 6 × 4 matrix, and `AkwaabaProvider` enforces the mandatory confirmation gate before displaying guidance.
* **Benchmark & Automated Test Execution:**
  * **Offline Intent Classification Latency:** `< 50 ms` locally on device.
  * **Offline Guidance & TTS Script Load:** `< 1,000 ms` from Hive cache.
  * **Automated Voice/Intent Test Suite (`flutter test`):** `31/31` tests passed (`0` failures), including `gemini_voice_intent_service_test.dart` and `functional_scenarios_test.dart`.
