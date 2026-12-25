#!/usr/bin/env python3
"""
Akwaaba Assist — Cloud Firestore `service_guidance` Collection Seeder
Linked Firebase Admin Account: Yahyayakub006@gmail.com
Firebase Project ID: akwaaba-assist-upsa
Target Collection: service_guidance (24 documents: 6 services x 4 intents)

Each seeded document includes:
- service_id
- intent_category
- title_twi
- title_en
- steps_twi (list)
- steps_en (list)
- documents_twi (list)
- documents_en (list)
- indicative_fees ({ summary_en, summary_twi, verified: true, official_source_url })
- centres ({ eng: list, twi: list })
- official_source_url
- last_verified_date
- audio_twi_asset (pointing to assets/audio/twi/{service_id}_{intent_category}_twi.mp3)
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

FIREBASE_ADMIN_ACCOUNT = "Yahyayakub006@gmail.com"
FIREBASE_PROJECT_ID = "akwaaba-assist-upsa"
COLLECTION_NAME = "service_guidance"


def build_service_guidance_documents(
    seed_guidance_path: Path,
    curated_scripts_path: Path,
) -> List[Dict[str, Any]]:
    services = json.loads(seed_guidance_path.read_text(encoding="utf-8"))
    scripts = json.loads(curated_scripts_path.read_text(encoding="utf-8"))

    script_map = {
        (item["service_id"], item["intent_category"]): item for item in scripts
    }

    documents: List[Dict[str, Any]] = []
    for svc in services:
        sid = svc["service_id"]
        official_url = svc["official_source_url"]
        last_verified = svc["last_verified_date"]
        intents = svc["intents"]

        docs_intent = intents["documents"]
        fees_intent = intents["fees"]
        centres_intent = intents["centres"]

        for intent_cat in ("procedures", "documents", "fees", "centres"):
            intent_obj = intents[intent_cat]
            curated = script_map.get((sid, intent_cat), {})
            audio_filename = curated.get(
                "output_filename", f"{sid}_{intent_cat}_twi.mp3"
            )
            doc_id = f"{sid}_{intent_cat}"

            documents.append(
                {
                    "id": doc_id,
                    "service_id": sid,
                    "intent_category": intent_cat,
                    "title_twi": intent_obj["title"]["twi"],
                    "title_en": intent_obj["title"]["eng"],
                    "steps_twi": intent_obj["steps"]["twi"],
                    "steps_en": intent_obj["steps"]["eng"],
                    "documents_twi": docs_intent["steps"]["twi"],
                    "documents_en": docs_intent["steps"]["eng"],
                    "indicative_fees": {
                        "summary_en": fees_intent["summary"]["eng"],
                        "summary_twi": fees_intent["summary"]["twi"],
                        "is_verified": True,
                        "verified": True,
                        "official_source_url": official_url,
                    },
                    "centres": {
                        "eng": centres_intent["steps"]["eng"],
                        "twi": centres_intent["steps"]["twi"],
                    },
                    "official_source_url": official_url,
                    "last_verified_date": last_verified,
                    "audio_twi_asset": f"assets/audio/twi/{audio_filename}",
                    "tts_script_twi": curated.get("twi_script", ""),
                    "tts_script_en": curated.get("english_script", ""),
                }
            )

    return documents


def push_to_firestore(documents: List[Dict[str, Any]], project_id: str) -> None:
    try:
        import firebase_admin  # type: ignore
        from firebase_admin import credentials, firestore  # type: ignore
    except ImportError as exc:
        raise RuntimeError(
            "firebase-admin is required for live Firestore upload. "
            "Install via: pip install firebase-admin"
        ) from exc

    if not firebase_admin._apps:
        cred = credentials.ApplicationDefault()
        firebase_admin.initialize_app(cred, {"projectId": project_id})

    db = firestore.client()
    batch = db.batch()
    for doc in documents:
        doc_id = doc["id"]
        payload = {k: v for k, v in doc.items() if k != "id"}
        ref = db.collection(COLLECTION_NAME).document(doc_id)
        batch.set(ref, payload, merge=True)

    batch.commit()
    print(
        f"[OK] Seeded {len(documents)} documents into Firestore "
        f"'{project_id}/{COLLECTION_NAME}' (admin: {FIREBASE_ADMIN_ACCOUNT})."
    )


def main() -> int:
    repo_root = Path(__file__).resolve().parent.parent.parent
    parser = argparse.ArgumentParser(
        description="Seed Cloud Firestore `service_guidance` collection."
    )
    parser.add_argument(
        "--export-json",
        type=Path,
        default=repo_root / "tools" / "firestore" / "service_guidance_seed.json",
        help="Path to write the generated Firestore seed JSON payload.",
    )
    parser.add_argument(
        "--push",
        action="store_true",
        help="Push documents live to Cloud Firestore using Application Default Credentials.",
    )
    parser.add_argument(
        "--project-id",
        type=str,
        default=FIREBASE_PROJECT_ID,
        help=f"Firebase project ID (default: {FIREBASE_PROJECT_ID}).",
    )
    args = parser.parse_args()

    documents = build_service_guidance_documents(
        seed_guidance_path=repo_root / "assets" / "data" / "seed_guidance.json",
        curated_scripts_path=repo_root / "tools" / "twi_tts" / "curated_scripts.json",
    )

    args.export_json.parent.mkdir(parents=True, exist_ok=True)
    args.export_json.write_text(
        json.dumps(documents, indent=2, ensure_ascii=False), encoding="utf-8"
    )
    print(f"[OK] Exported {len(documents)} `service_guidance` documents to {args.export_json}")

    if args.push:
        push_to_firestore(documents, args.project_id)

    return 0


if __name__ == "__main__":
    sys.exit(main())
