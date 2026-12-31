# Stage 03: Low-Fidelity Wireframes, Visual Tokens & Component Sketches (S03)
**Project:** Akwaaba Assist (UPSA Final-Year Project)
**Author:** Samuel (Stage 03 Deliverable: S03)
**Status:** Draft Ready for Y03-B System Design & Gate G03 Review

---

## 1. Visual Design Tokens (Material 3 System)
These tokens establish consistent colors, typography, spacing, and touch sizes across all screens (`SCR-01` to `SCR-05`) to satisfy the `S02` Readability & Accessibility Checklist:

### Color Palette (High-Contrast Outdoor Legibility)
* **Primary Brand (`color_primary`):** `#006B3F` (Deep Ghana Green — primary buttons, active tabs, voice mic ring)
* **Secondary Accent (`color_secondary`):** `#FCD116` (Warm Gold — USSD badges, active highlights, non-text accents)
* **Alert / Recording (`color_recording`):** `#CE1126` (Crimson Red — active microphone recording pulse & error states)
* **Surface Background (`color_surface`):** `#F8FAF9` (Off-White — reduces glare in bright outdoor sunlight)
* **Card Background (`color_card`):** `#FFFFFF` (Pure White with `1dp` `#D0D7D4` border for clear separation)
* **Primary Text (`color_text_primary`):** `#111815` (Near-Black — minimum 12:1 contrast ratio on white)
* **Secondary Text (`color_text_secondary`):** `#4A5550` (Muted Charcoal — subtitles, verified dates, helper text)

### Typography & Spacing Scale
* **Screen Title (`text_h1`):** `22sp`, Bold (`700`)
* **Section / Card Header (`text_h2`):** `18sp`, Semi-Bold (`600`)
* **Body Guidance Text (`text_body`):** `16sp`, Regular (`400`), Line Height `1.5` (prevents dense walls of text)
* **Badge / Caption (`text_caption`):** `14sp`, Medium (`500`)
* **Standard Grid Spacing (`space_md`):** `16dp` outer screen padding, `12dp` gap between cards
* **Minimum Touch Target (`touch_min`):** `48dp × 48dp` for all buttons, tabs, and interactive cards

---

## 2. Low-Fidelity Wireframes (`SCR-01` to `SCR-05`)

### SCR-01: Home Screen (`home_screen.dart`)
```text
+--------------------------------------------------+

| [Offline/Online Dot]   AKWAABA ASSIST  [ENG|TWI] |
+--------------------------------------------------+

|                                                  |
|              (  [ MIC ICON ]  )                  |
|         "Tap to speak in English or Twi"         |
|                                                  |
+--------------------------------------------------+

|  OR CHOOSE A PUBLIC SERVICE:                     |
|  +--------------------+  +--------------------+  |
|  | [NHIS Icon]        |  | [Ghana Card Icon]  |  |
|  | NHIS               |  | Ghana Card         |  |
|  | Badge: *929#       |  | Badge: NIA Portal  |  |
|  +--------------------+  +--------------------+  |
|  +--------------------+  +--------------------+  |
|  | [Passport Icon]    |  | [DVLA Icon]        |  |
|  | Passport           |  | DVLA               |  |
|  | Badge: MFA Online  |  | Badge: Licensing   |  |
|  +--------------------+  +--------------------+  |
|  +--------------------+  +--------------------+  |
|  | [ECG Icon]         |  | [SSNIT Icon]       |  |
|  | ECG                |  | SSNIT              |  |
|  | Badge: *226#       |  | Badge: *711*9#     |  |
|  +--------------------+  +--------------------+  |
+--------------------------------------------------+
```

### SCR-02: Voice Listening Overlay (`home_screen.dart`)
```text
+--------------------------------------------------+

| [Dimmed Background]                              |
|  +--------------------------------------------+  |
|  |          ((  [ PULSING RED MIC ]  ))       |  |
|  |               Listening... 00:04           |  |
|  |                                            |  |
|  |   Try saying: "How do I renew my NHIS?"    |  |
|  |                                            |  |
|  |   [   Cancel   ]      [   Stop & Send  ]   |  |
|  +--------------------------------------------+  |
+--------------------------------------------------+
```

### SCR-03: Mandatory Confirmation Gate (`confirmation_gate_screen.dart`)
```text
+--------------------------------------------------+

| <- Back                CONFIRM REQUEST  [ENG|TWI]|
+--------------------------------------------------+

|                                                  |
|  IS THIS WHAT YOU ASKED?                         |
|  +--------------------------------------------+  |
|  | "I want to know NHIS renewal fees"         |  |
|  +--------------------------------------------+  |
|                                                  |
|  Detected Service:  [ NHIS ]                     |
|  Detected Topic:    [ Fees ]                     |
|                                                  |
|  +--------------------------------------------+  |
|  |            [  YES, CONTINUE  ]             |  |
|  +--------------------------------------------+  |
|  +--------------------------------------------+  |
|  |            [  NO, TRY AGAIN  ]             |  |
|  +--------------------------------------------+  |
+--------------------------------------------------+
```

### SCR-04: Service Guidance Screen (`service_guidance_screen.dart`)
```text
+--------------------------------------------------+

| <- Back    NHIS GUIDANCE [*929#]       [ENG|TWI] |
+--------------------------------------------------+

| [ Procedures ] [ Documents ] [ Fees ] [ Centres ]|
+--------------------------------------------------+

|  +--------------------------------------------+  |
|  | [ > PLAY AUDIO (TTS) ]   (Listen in ENG)   |  |
|  +--------------------------------------------+  |
|                                                  |
|  STEP-BY-STEP INSTRUCTIONS:                      |
|  1. Dial *929# on your mobile phone.             |
|  2. Select Option 2 (Renew Membership).          |
|  3. Enter your NHIS or Ghana Card number.        |
|  4. Confirm payment via Mobile Money.            |
|                                                  |
|  +--------------------------------------------+  |
|  | [i] OFFICIAL SOURCE & DISCLAIMER           |  |
|  | Source: https://nhis.gov.gh            |  |
|  | Last Verified: 2026-12-01                  |  |
|  | Note: Informational guide only.            |  |
|  +--------------------------------------------+  |
+--------------------------------------------------+
```

### SCR-05: Out-of-Scope / Fallback State
```text
+--------------------------------------------------+

| <- Back                NOT RECOGNIZED   [ENG|TWI]|
+--------------------------------------------------+

|  Sorry, Akwaaba Assist only answers questions    |
|  about these 6 official Ghana services:          |
|                                                  |
|  [ NHIS ]      [ Ghana Card ]   [ Passport ]     |
|  [ DVLA ]      [ ECG ]          [ SSNIT ]        |
|                                                  |
|  +--------------------------------------------+  |
|  |          [  TRY SPEAKING AGAIN  ]          |  |
|  +--------------------------------------------+  |
+--------------------------------------------------+
```

---

## 3. Reusable Component Sketches (`lib/widgets/`)

1. **`LanguageSwitcherButton` (`language_switcher_button.dart`)**
   * **Structure:** Two-segment pill toggle (`ENG` | `TWI`), height `48dp`.
   * **Behavior:** Active segment fills with `#006B3F` and white bold text; inactive segment has white fill and `#111815` text. Switching immediately updates UI strings and TTS language state.
2. **`ServiceCardWidget` (`service_card_widget.dart`)**
   * **Structure:** Rounded rectangle (`12dp` radius), `16dp` padding, service icon at top-left, bold service title (`18sp`), and a gold pill badge (`#FCD116`) displaying the official USSD code or portal tag at the bottom.
   * **Behavior:** Tapping navigates straight to `SCR-04` defaulting to the `Procedures` tab.
3. **`TrustDisclaimerCard` (`trust_disclaimer_card.dart`)**
   * **Structure:** Full-width subtle tinted container (`#EEF3F0`) pinned below guidance content on `SCR-04`.
   * **Fields Displayed:** Official agency URL (`official_source_url`), `last_verified_date`, and a plain-language disclaimer stating Akwaaba Assist is an educational/informational prototype and not an official government portal.
4. **Audio Playback Bar (on `SCR-04`)**
   * **Structure:** Full-width `52dp` high button with Play/Stop icon, label (`Listen in English` / `Tie wɔ Twi mu`), and loading spinner while Khaya AI TTS audio prepares.
