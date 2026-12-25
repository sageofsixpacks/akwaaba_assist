# Akwaaba Assist — Official Content Source & Verification Register

**Project Title:** Akwaaba Assist — A Multilingual Voice-First Mobile Assistant for Navigating Public Services in Ghana  
**Institution:** University of Professional Studies, Accra (UPSA) — Final-Year Interdisciplinary Project  
**Document ID:** `UPSA-CSR-AKWAABA-2026-V1`  
**Seed Data Target:** `assets/data/seed_guidance.json` & Cloud Firestore (`services`, `guidance_entries`, `service_centres`)  
**Last Audit Date:** `2026-11-19`  
**Baseline Content Verification Date:** `2026-10-15`

---

## 1. Purpose & Governance Policy

In compliance with **`AGENTS.md` Rule 3 (Bounded Scope)** and **Rule 6 (Privacy & Trust)**, **Akwaaba Assist** strictly bounds its knowledge base to **6 Ghanaian public service institutions** across **4 canonical intents** (`procedures`, `documents`, `fees`, `centres` = **24 canonical entries**). Every guidance screen displayed to a citizen must render:
1. **`official_source_url`** — The authoritative institutional portal where the procedure, document checklist, fee schedule, or branch directory was verified.
2. **`last_verified_date`** — The ISO-8601 date (`YYYY-MM-DD`) on which the UPSA research team last cross-checked the guidance against official statutory publications.
3. **Mandatory Non-Government Disclaimer** — An explicit bilingual (`eng` / `twi`) notice stating that Akwaaba Assist is an independent UPSA academic prototype and **never** collects Ghana Card PINs, passport numbers, or payments.

---

## 2. Master Institutional Content Source Register (6 Bounded Institutions)

| # | Service ID | Institution / Statutory Agency | Service Name (`eng` / `twi`) | Official Website URL (`official_source_url`) | Official USSD / Digital Channel | Last-Verified Date (`last_verified_date`) | Next Scheduled Review | Verification Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :---: | :---: | :---: |
| 1 | `nhis` | **NHIS** — National Health Insurance Authority (NHIA) | National Health Insurance Scheme / *Ɔman Apɔmuden Nsiakyibaa* | https://www.nhis.gov.gh | `*929#` / MyNHIS App | `2026-10-15` | `2027-01-15` | `[x] Verified` |
| 2 | `ghana_card` | **NIA / Ghana Card** — National Identification Authority | Ghana Card (National ID) / *Ghana Card (Ɔman Agyiraehyɛdeɛ Krataa)* | https://nia.gov.gh | `*924*200#` / NIA Portal | `2026-10-15` | `2027-01-15` | `[x] Verified` |
| 3 | `passport` | **Ghana Passport Office** — Ministry of Foreign Affairs & Regional Integration (MFA) | Passport Services / *Ghana Akwanhyia Krataa (Passport)* | https://passport.mfa.gov.gh | `passport.mfa.gov.gh` Online Portal | `2026-10-15` | `2027-01-15` | `[x] Verified` |
| 4 | `dvla` | **DVLA** — Driver and Vehicle Licensing Authority | Driver & Vehicle Licensing / *Kaa Kanni Krataa ne Kaa Twerɛ* | https://www.dvla.gov.gh | DVLA Smart Online Portal | `2026-10-15` | `2027-01-15` | `[x] Verified` |
| 5 | `ecg` | **ECG** — Electricity Company of Ghana Limited | Electricity Company of Ghana / *Anyinam Ahoɔden Adwumakuo (ECG)* | https://www.ecg.com.gh | `*226#` / ECG PowerApp | `2026-10-15` | `2027-01-15` | `[x] Verified` |
| 6 | `ssnit` | **SSNIT** — Social Security and National Insurance Trust | SSNIT Pension & Social Security / *SSNIT Ahomegyeɛ ne Daakye Sikakorabea* | https://www.ssnit.org.gh | `*711*9#` / SSNIT Portal | `2026-10-15` | `2027-01-15` | `[x] Verified` |

---

## 3. Granular 24-Entry (`6 Services × 4 Intents`) Content Verification Matrix

Every entry below is stored in `assets/data/seed_guidance.json` using the extensible `Map<String, String>` / `Map<String, List<String>>` ISO 639-3 schema (`eng`, `twi`, and ready for `gaa`, `ewe`, `hau`).

| # | Document ID (`id`) | Institution (`service_id`) | Intent (`intent`) | Verified Scope Summary | Official Source URL (`official_source_url`) | Last-Verified Date | `eng` Copy Verified | `twi` Copy Verified | Entry Status |
| :---: | :--- | :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| 1 | `nhis_procedures` | `nhis` (NHIS) | `procedures` | First-time registration at district offices, `*929#` renewal, and Ghana Card linkage (`*929#` Option 4) | https://www.nhis.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 2 | `nhis_documents` | `nhis` (NHIS) | `documents` | Ghana Card (age 15+), NHIS card/number for renewal, SSNIT number for formal contributors, exemption proofs | https://www.nhis.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 3 | `nhis_fees` | `nhis` (NHIS) | `fees` | Indicative annual informal premium, processing fees, SSNIT contributor & vulnerable exemptions, `*929#` MoMo payment | https://www.nhis.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 4 | `nhis_centres` | `nhis` (NHIS) | `centres` | NHIA Head Office (Ridge, Accra), District NHIS Offices nationwide, Helpline `054 444 6447`, Mon–Fri 08:00–17:00 | https://www.nhis.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 5 | `ghana_card_procedures` | `ghana_card` (NIA) | `procedures` | First-time biometric capture (age 6+), lost/damaged card replacement, and personal record updates | https://nia.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 6 | `ghana_card_documents` | `ghana_card` (NIA) | `documents` | Birth certificate or valid Ghana Passport, or vouching by a relative/two Ghana Card holders, digital address | https://nia.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 7 | `ghana_card_fees` | `ghana_card` (NIA) | `fees` | Free first-time registration at district offices; indicative statutory fees for replacements & Premium Centres | https://nia.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 8 | `ghana_card_centres` | `ghana_card` (NIA) | `centres` | NIA HQ (Shiashie, East Legon, Accra), 16 Regional & 276 District Offices, Helpline `030 299 9306` | https://nia.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 9 | `passport_procedures` | `passport` (Passport Office) | `procedures` | Online application via `passport.mfa.gov.gh`, digital payment, PAC biometric appointment, and courier delivery | https://passport.mfa.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 10 | `passport_documents` | `passport` (Passport Office) | `documents` | Mandatory Ghana Card, Birth Certificate, two guarantors, old passport (renewal), Parental Consent (minors) | https://passport.mfa.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 11 | `passport_fees` | `passport` (Passport Office) | `fees` | Indicative statutory fee tiers for Standard vs. Expedited (32-page & 48-page) verified via `passport.mfa.gov.gh` | https://passport.mfa.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 12 | `passport_centres` | `passport` (Passport Office) | `centres` | Passport HQ (Ridge, Accra) and PACs in Accra, Kumasi, Tamale, Takoradi, Ho, Sunyani, Koforidua, Cape Coast, Wa | https://passport.mfa.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 13 | `dvla_procedures` | `dvla` (DVLA) | `procedures` | Learner's licence stages (eye test, CBT, in-traffic test), 2-year renewal, and annual/6-month roadworthy inspection | https://www.dvla.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 14 | `dvla_documents` | `dvla` (DVLA) | `documents` | Valid Ghana Card (age 18+), eye test report, expiring driver's licence, vehicle customs/title & motor insurance | https://www.dvla.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 15 | `dvla_fees` | `dvla` (DVLA) | `fees` | Official DVLA statutory fee schedules (driver's licence, replacement, roadworthy by weight), cashless cashier rules | https://www.dvla.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 16 | `dvla_centres` | `dvla` (DVLA) | `centres` | DVLA HQ (Cantonments, Accra), 37 Depot, Weija, Tema, Achimota, Kumasi (Oforikrom), Takoradi, Tamale, PVIS centres | https://www.dvla.gov.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 17 | `ecg_procedures` | `ecg` (ECG) | `procedures` | Cashless prepaid/postpaid payments (`*226#` & ECG PowerApp), new service connection, and fault reporting | https://www.ecg.com.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 18 | `ecg_documents` | `ecg` (ECG) | `documents` | Ghana Card, Certified Electrical Wiring Certificate (Energy Commission), site plan/lease, GhanaPostGPS address | https://www.ecg.com.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 19 | `ecg_fees` | `ecg` (ECG) | `fees` | PURC quarterly electricity tariffs, official survey & new connection estimate invoices, cashless-only policy | https://www.ecg.com.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 20 | `ecg_centres` | `ecg` (ECG) | `centres` | ECG Head Office (Electro-Volta House, Accra), Regional/District offices, 24/7 Call Centre `0302 611 611` | https://www.ecg.com.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 21 | `ssnit_procedures` | `ssnit` (SSNIT) | `procedures` | Tier-1 pension enrollment, Ghana Card-SSNIT merger (`*711*9#`), contribution statement check, and benefit claim | https://www.ssnit.org.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 22 | `ssnit_documents` | `ssnit` (SSNIT) | `documents` | Valid Ghana Card (`GHA-...`), active email/phone, beneficiary ID details, bank account proof for pension claims | https://www.ssnit.org.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 23 | `ssnit_fees` | `ssnit` (SSNIT) | `fees` | Free enrollment & `*711*9#` merger (GHC 0), Mandatory 18.5% contribution (13.5% SSNIT Tier-1 + 5% Tier-2), SEED | https://www.ssnit.org.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |
| 24 | `ssnit_centres` | `ssnit` (SSNIT) | `centres` | SSNIT Head Office (Pension House, Ridge, Accra), 50+ branches nationwide, Contact Centre `0302 611 622` | https://www.ssnit.org.gh | `2026-10-15` | `[x]` | `[x]` | `[x] Verified` |

---

## 4. Verification Protocol & Audit Checklist

Before any update is committed to `assets/data/seed_guidance.json` or pushed to Cloud Firestore (`guidance_entries`), the Content Admin must complete the following verification checklist:

- [x] **Official Domain Check:** Confirm that `official_source_url` uses HTTPS and resolves to an official Ghanaian statutory domain (`.gov.gh`, `.org.gh`, or `.com.gh`).
- [x] **Bilingual Parity Check (`eng` & `twi`):** Verify that every step, fee amount, USSD code (`*929#`, `*924*200#`, `*226#`, `*711*9#`), and helpline number in `twi` matches the `eng` text identically.
- [x] **ISO 639-3 Map Schema Compliance:** Confirm that `title`, `summary`, and `steps` remain keyed by ISO 639-3 codes (`eng`, `twi`) inside a `Map` structure so `gaa`, `ewe`, and `hau` translations can be added without modifying Dart model classes.
- [x] **Anti-Scam & Cashless Warning Inclusion:** Ensure every `fees` entry explicitly warns citizens against paying unreceipted cash to middlemen ("goro boys") and directs payments only to official USSD/portal channels.
- [x] **Timestamp Refresh:** Update `last_verified_date` to the exact ISO-8601 date (`YYYY-MM-DD`) of verification.
