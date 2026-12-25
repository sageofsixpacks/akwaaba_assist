# Akwaaba Assist — Offline Twi TTS Audio Generation Pipeline (`/tools/twi_tts/`)

This folder contains the local Python audio-generation pipeline using **GhanaNLP's `stable-twi-tts`** (`GhanaNLP/stable-twi-tts`) to pre-generate natural offline Twi audio responses across all **6 bounded Ghanaian public services** (`nhis`, `ghana_card`, `passport`, `dvla`, `ecg`, `ssnit`) and **4 canonical intents** (`procedures`, `documents`, `fees`, `centres` = **24 audio files**).

---

## 1. Installation & Model Weights Verification

```bash
# 1. Create and activate a Python virtual environment
python -m venv .venv
# Windows PowerShell:
.\.venv\Scripts\Activate.ps1

# 2. Install stable-twi-tts from GhanaNLP (https://github.com/GhanaNLP/stable-twi-tts)
pip install -r tools/twi_tts/requirements.txt

# 3. Verify installation and model weights
python tools/twi_tts/generate_twi_audio.py --verify-install
```

---

## 2. Code-Switching Bracket Syntax (`curated_scripts.json`)

In [curated_scripts.json](file:///c:/Users/TestAdmin/.gemini/antigravity/scratch/akwaaba_assist/tools/twi_tts/curated_scripts.json), English official terms, USSD shortcodes, and agency acronyms are enclosed in square brackets `[...]` so `stable-twi-tts` (`--language mixed --voice twi-1`) pronounces code-switching naturally:

```text
"Fa wo [Ghana Card] kɔ [DVLA] office, yɛ [Eye Test] nhwehwɛmu, na twam wɔ [Computer Theory Test] ne kaa kanni sɔhwɛ mu nya wo [Driver Licence]..."
```

---

## 3. Running `generate_twi_audio.py`

```bash
# Default: Mixed Twi + English code-switching (--language mixed --voice twi-1)
python tools/twi_tts/generate_twi_audio.py --language mixed --voice twi-1

# Optional: Pure-Twi speaker profile (--language twi --voice twi-6)
python tools/twi_tts/generate_twi_audio.py --pure-twi --voice twi-6
```

All 24 generated files are exported directly into `assets/audio/twi/{service_id}_{intent_category}_twi.mp3` and registered in [pubspec.yaml](file:///c:/Users/TestAdmin/.gemini/antigravity/scratch/akwaaba_assist/pubspec.yaml) for instant zero-latency offline playback via `audioplayers`.
