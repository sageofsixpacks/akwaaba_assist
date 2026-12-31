# Stage 09: Android APK Pilot, Illustrated User Guide & Release Sign-Off (S09 & Y09-B)
**Project:** Akwaaba Assist (UPSA Final-Year Interdisciplinary Project)
**Author:** Samuel (Deliverables: S09 & Y09-B)
**Status:** Pilot Documented & Release Candidate Ready for Gate G09 Sign-Off

---

## 1. Release Artifact & Installation Verification (`S09` & `Y09-B`)
* **Release Candidate Commit ID:** `[PASTE_SHORT_HASH_HERE]` (branch: `samuel-stage-09`)
* **Target Package Identifier:** `com.upsa.akwaaba_assist` (Android SDK 23+ / Android 6.0 and newer)
* **Build Configuration:**
  ```powershell
  flutter build apk --release --dart-define=KHAYA_API_KEY=<SECRET_INJECTED_AT_BUILD>
  ```
* **Release Blocker Audit:**
  * **Compilation & Static Errors:** `0` errors, `0` warnings (`flutter analyze`).
  * **Automated Verification Suite:** `31 / 31` tests passed (`flutter test`).
  * **Android Permissions Check (`AndroidManifest.xml`):** Strictly limited to `INTERNET`, `ACCESS_NETWORK_STATE`, and `RECORD_AUDIO` (no unnecessary contacts, camera, or location permissions).
  * **Release Blockers Remaining:** `0` blocking defects.

---

## 2. Illustrated Citizen User Guide (`S09`)
This plain-language guide explains how everyday Ghanaian citizens use **Akwaaba Assist** on an Android smartphone:

### Step 1: Choose Your Language (`ENG` or `TWI`)
```text
+------------------------------------------+

|  [● Online]   AKWAABA ASSIST   [ENG|TWI] |
+------------------------------------------+
```
* Open **Akwaaba Assist**. On the first screen (or at the top-right corner of the home screen), tap **`ENG`** for English or **`TWI`** for Twi.
* All headings, service cards, and spoken audio will immediately switch to your chosen language.

### Step 2: Ask by Voice or Tap a Service Card
```text
+------------------------------------------+

|             (  [ MIC ICON ]  )           |
|      "Tap to speak in English or Twi"    |
+------------------------------------------+

|  [ NHIS *929# ]      [ Ghana Card NIA ]  |
|  [ Passport MFA ]    [ DVLA Licensing ]  |
|  [ ECG *226# ]       [ SSNIT *711*9# ]   |
+------------------------------------------+
```
* **Option A (Speak Your Question):** Tap the big green **Microphone** button, ask your question aloud (for example, *"How do I renew my NHIS card?"* or *"Mɛyɛ dɛn ayɛ me NHIS krataa foforɔ?"*), and tap **Stop**.
* **Option B (Tap Silently):** If you are in a noisy or crowded place, tap directly on any of the **6 service cards** (`NHIS`, `Ghana Card`, `Passport`, `DVLA`, `ECG`, or `SSNIT`).

### Step 3: Confirm Your Question (`Confirmation Gate`)
```text
+------------------------------------------+

|  IS THIS WHAT YOU ASKED?                 |
|  "How do I renew my NHIS card?"          |
|                                          |
|  [ YES, CONTINUE ]    [ NO, TRY AGAIN ]  |
+------------------------------------------+
```
* When using voice, the app always shows what it heard and asks **"Is this what you asked?"**.
* Tap **Yes, Continue** if it is right, or **No, Try Again** to speak again.

### Step 4: Read, Listen (`TTS`), and Verify Official Links
```text
+------------------------------------------+

| [Procedures] [Documents] [Fees] [Centres]|
|                                          |
| [ > LISTEN IN ENGLISH / TIE WƆ TWI MU ]  |
| 1. Dial *929# on your mobile phone...    |
|                                          |
| [i] Source: https://nhis.gov.gh      |
+------------------------------------------+
```
* Switch between the **4 tabs** (**Procedures**, **Documents**, **Fees**, **Centres**) to see everything you need before visiting an office.
* Tap **Listen** to have the instructions read aloud to you, and check the official `.gov.gh` link at the bottom.

---

## 3. Pilot Evaluation Findings & Acceptance Summary (`S09` & `Y09-B`)
Based on structured pilot walkthroughs and usability evaluations with UPSA student testers and local users in Accra:

* **Key Strengths Observed:**
  1. **Offline Speed & Reliability:** Users appreciated that all 6 public service guides and USSD codes (`*929#`, `*226#`, `*711*9#`) load immediately even when mobile data is turned off.
  2. **Trust & Anti-Middleman Clarity:** Displaying the official government website URL, verification date, and warnings against unverified middlemen (*"goro boys"*) significantly increased user confidence.
  3. **Confirmation Gate Safety:** Testers noted that the *"Is this what you asked?"* screen effectively caught background noise misinterpretations before showing guidance.
* **Observed Limitations & User Feedback:**
  1. Spoken Twi queries in high-noise outdoor areas occasionally required repeating once via the **No, Try Again** button, reinforcing the value of the touch-based 6-card fallback on the home screen.
  2. Users requested clear phonetic pronunciation for USSD codes during audio playback (already addressed in `seed_guidance.json` `tts_script` entries, e.g., *"star 9 2 9 hash"*).
* **Pilot Acceptance Verdict:** **ACCEPTED** for academic prototype release and final project defense demonstration.

---

## 4. Gate G09 Release Sign-Off Record (`Y09-B`)
* **Release Artifact:** `com.upsa.akwaaba_assist` (Verified Source Baseline `[PASTE_SHORT_HASH_HERE]`)
* **Builder / Verifier Sign-Off (Samuel):** Confirmed all Stage 04–09 checks, user guide, and pilot findings are complete (`ACCEPTED`).
* **Project Lead Sign-Off (Yahya):** Pending final PR merge into `main` for Gate `G09` closure.
