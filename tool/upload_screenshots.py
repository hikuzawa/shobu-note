#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Upload 1290x2796 (APP_IPHONE_67) screenshots and IAP review screenshot to ASC."""
from __future__ import annotations

import hashlib
import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

import jwt

APP_ID = "6854074565"
VER_ID = "d39aec47-b77d-48c0-acb2-b9b042ff3972"
IAP_ID = "6854081950"
ROOT = Path(__file__).resolve().parents[1] / "assets" / "appstore_screenshots"
DISPLAY_TYPE = "APP_IPHONE_67"


def load_creds() -> tuple[str, str, str]:
    d = Path(os.environ.get("LIA_DATA_DIR", "/home/hikuzawa/life-data"))
    cfg = json.loads((d / "ios_appstore_config.json").read_text(encoding="utf-8"))
    pk = (d / "asc_auth_key.p8").read_text(encoding="utf-8")
    return cfg["key_id"], cfg["issuer_id"], pk


def api(creds: tuple[str, str, str], method: str, path: str, body: dict | None = None) -> tuple[int, dict]:
    kid, iss, pk = creds
    now = int(time.time())
    tok = jwt.encode(
        {"iss": iss, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"},
        pk,
        algorithm="ES256",
        headers={"kid": kid, "typ": "JWT"},
    )
    data = json.dumps(body).encode("utf-8") if body is not None else None
    headers = {"Authorization": f"Bearer {tok}"}
    if data is not None:
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(
        f"https://api.appstoreconnect.apple.com{path}",
        data=data,
        headers=headers,
        method=method,
    )
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            raw = r.read()
            return r.status, json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read().decode("utf-8", "replace") or "{}")


def put_operations(ops: list[dict], blob: bytes) -> None:
    for op in ops:
        offset = op["offset"]
        length = op["length"]
        chunk = blob[offset : offset + length]
        headers = {h["name"]: h["value"] for h in op.get("requestHeaders", [])}
        req = urllib.request.Request(
            op["url"],
            data=chunk,
            headers=headers,
            method=op["method"],
        )
        with urllib.request.urlopen(req, timeout=60) as r:
            if r.status >= 300:
                sys.exit(f"Chunk upload failed: HTTP {r.status}")


def ensure_screenshot_set(creds: tuple[str, str, str], vloc_id: str) -> str:
    _, res = api(creds, "GET", f"/v1/appStoreVersionLocalizations/{vloc_id}/appScreenshotSets")
    for s in res.get("data", []):
        if s["attributes"].get("screenshotDisplayType") == DISPLAY_TYPE:
            return s["id"]
    st, created = api(creds, "POST", "/v1/appScreenshotSets", {
        "data": {
            "type": "appScreenshotSets",
            "attributes": {"screenshotDisplayType": DISPLAY_TYPE},
            "relationships": {
                "appStoreVersionLocalization": {
                    "data": {"type": "appStoreVersionLocalizations", "id": vloc_id}
                }
            },
        }
    })
    if st not in (200, 201):
        sys.exit(f"Create screenshotSet failed: {st} {created}")
    return created["data"]["id"]


def upload_store_screenshots(creds: tuple[str, str, str], locale: str, vloc_id: str, files: list[Path]) -> None:
    set_id = ensure_screenshot_set(creds, vloc_id)
    # Remove any old screenshots inside this set for clean idempotency
    _, existing = api(creds, "GET", f"/v1/appScreenshotSets/{set_id}/appScreenshots")
    for shot in existing.get("data", []):
        api(creds, "DELETE", f"/v1/appScreenshots/{shot['id']}")

    for path in files:
        blob = path.read_bytes()
        md5 = hashlib.md5(blob).hexdigest()
        st, r = api(creds, "POST", "/v1/appScreenshots", {
            "data": {
                "type": "appScreenshots",
                "attributes": {
                    "fileName": path.name,
                    "fileSize": len(blob),
                },
                "relationships": {
                    "appScreenshotSet": {
                        "data": {"type": "appScreenshotSets", "id": set_id}
                    }
                },
            }
        })
        if st not in (200, 201):
            sys.exit(f"Reserve screenshot {locale}/{path.name} failed: {st} {r}")
        shot_id = r["data"]["id"]
        ops = r["data"]["attributes"]["uploadOperations"]
        put_operations(ops, blob)
        st2, r2 = api(creds, "PATCH", f"/v1/appScreenshots/{shot_id}", {
            "data": {
                "type": "appScreenshots",
                "id": shot_id,
                "attributes": {
                    "uploaded": True,
                    "sourceFileChecksum": md5,
                },
            }
        })
        if st2 not in (200, 201):
            sys.exit(f"Commit screenshot {locale}/{path.name} failed: {st2} {r2}")
        state = r2["data"]["attributes"].get("assetDeliveryState", {}).get("state")
        print(f"Uploaded {locale}/{path.name} -> state={state}")


def upload_iap_review_screenshot(creds: tuple[str, str, str], path: Path) -> None:
    # Delete existing IAP review screenshot if present
    st_g, existing = api(creds, "GET", f"/v2/inAppPurchases/{IAP_ID}/appStoreReviewScreenshot")
    if st_g == 200 and existing.get("data"):
        api(creds, "DELETE", f"/v1/inAppPurchaseAppStoreReviewScreenshots/{existing['data']['id']}")

    blob = path.read_bytes()
    md5 = hashlib.md5(blob).hexdigest()
    st, r = api(creds, "POST", "/v1/inAppPurchaseAppStoreReviewScreenshots", {
        "data": {
            "type": "inAppPurchaseAppStoreReviewScreenshots",
            "attributes": {
                "fileName": path.name,
                "fileSize": len(blob),
            },
            "relationships": {
                "inAppPurchaseV2": {
                    "data": {"type": "inAppPurchases", "id": IAP_ID}
                }
            },
        }
    })
    if st not in (200, 201):
        sys.exit(f"Reserve IAP review screenshot failed: {st} {r}")
    shot_id = r["data"]["id"]
    put_operations(r["data"]["attributes"]["uploadOperations"], blob)
    st2, r2 = api(creds, "PATCH", f"/v1/inAppPurchaseAppStoreReviewScreenshots/{shot_id}", {
        "data": {
            "type": "inAppPurchaseAppStoreReviewScreenshots",
            "id": shot_id,
            "attributes": {
                "uploaded": True,
                "sourceFileChecksum": md5,
            },
        }
    })
    if st2 not in (200, 201):
        sys.exit(f"Commit IAP review screenshot failed: {st2} {r2}")
    state = r2["data"]["attributes"].get("assetDeliveryState", {}).get("state")
    print(f"Uploaded IAP review screenshot {path.name} -> state={state}")


def main() -> None:
    creds = load_creds()
    _, vlocs = api(creds, "GET", f"/v1/appStoreVersions/{VER_ID}/appStoreVersionLocalizations")
    vloc_map = {l["attributes"]["locale"]: l["id"] for l in vlocs.get("data", [])}

    ja_files = sorted((ROOT / "ja").glob("*.png"))
    en_files = sorted((ROOT / "en-US").glob("*.png"))
    iap_file = ROOT / "iap_review_pro.png"

    assert len(ja_files) == 5, f"Expected 5 ja PNGs, got {ja_files}"
    assert len(en_files) == 5, f"Expected 5 en-US PNGs, got {en_files}"
    assert iap_file.is_file(), f"Missing {iap_file}"

    upload_store_screenshots(creds, "ja", vloc_map["ja"], ja_files)
    upload_store_screenshots(creds, "en-US", vloc_map["en-US"], en_files)
    upload_iap_review_screenshot(creds, iap_file)

    # Wait briefly and verify IAP state
    time.sleep(5)
    _, iap_chk = api(creds, "GET", f"/v2/inAppPurchases/{IAP_ID}")
    print("FINAL IAP state:", iap_chk.get("data", {}).get("attributes", {}).get("state"))


if __name__ == "__main__":
    main()
