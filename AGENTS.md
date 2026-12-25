# Akwaaba Assist — Agent Rules & Non-Negotiable Architecture Guidelines

These rules are **NON-NEGOTIABLE** for all current and future development tasks on `akwaaba_assist`:

1. **Project**: Akwaaba Assist (UPSA Final-Year Interdisciplinary Project — informational prototype, **NOT** an official government transaction app).
2. **Zero Authentication**: Never add login, sign-up, or user accounts.
3. **Bounded Scope**: Only support **6 Ghanaian public services**:
   - **NHIS** (`nhis`) — National Health Insurance Scheme
   - **Ghana Card** (`ghana_card`) — National Identification Authority (NIA)
   - **Passport Services** (`passport`) — Ministry of Foreign Affairs & Regional Integration
   - **DVLA** (`dvla`) — Driver and Vehicle Licensing Authority
   - **ECG** (`ecg`) — Electricity Company of Ghana
   - **SSNIT** (`ssnit`) — Social Security and National Insurance Trust
   across **4 intents**:
   - `procedures` (Step-by-step application, renewal, or registration procedures)
   - `documents` (Required supporting documents and eligibility checklists)
   - `fees` (Official statutory fees, tariffs, and payment channels)
   - `centres` (Registration offices, branch locations, and operating hours)
4. **Languages**: Fully implement manual English (`eng`) and Twi (`twi`) switching; structure all localized fields in models as `Map<String, String>` (or `Map<String, List<String>>` for localized lists where applicable, keyed by ISO 639-3 language codes) so Ga (`gaa`), Ewe (`ewe`), and Hausa (`hau`) can be added later without schema changes.
5. **Speech & Translation**: Exclusively use **Khaya AI Unified v1 API** (`https://api.khaya.ai`) with `Authorization: Bearer` header. Never hardcode `KHAYA_API_KEY`; always read it via `const String.fromEnvironment('KHAYA_API_KEY')`.
6. **Privacy & Trust**:
   - Never collect Ghana Card PINs, passport numbers, or personal IDs.
   - Delete temporary audio files immediately after ASR transcription (in a `finally` block).
   - Every guidance screen must show `official_source_url`, `last_verified_date`, and the non-government disclaimer.
7. **Confirmation Gate**: Every voice query must pass through an **"Is this what you asked?"** screen with a text-edit fallback before showing guidance.
