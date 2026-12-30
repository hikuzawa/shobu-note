#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""App Store Connect 上の「勝負ノート Pro」買い切りIAPおよび基本URL設定を冪等作成・確認する。

使い方:
    python3 tool/setup_iap.py --check   # 読み取りのみ（アプリ・IAP・TestFlight状況）
    python3 tool/setup_iap.py           # 未登録なら Non-Consumable IAP (¥600) + 日英ローカライズ + 基本URLを設定

認証情報の読み込み優先順位:
    1. 環境変数 ASC_KEY_ID / ASC_ISSUER_ID / ASC_PRIVATE_KEY
    2. 環境変数 ASC_CONFIG_DIR または LIA_DATA_DIR 配下の ios_appstore_config.json + asc_auth_key.p8
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

import jwt

BUNDLE_ID = "com.hikuzawa.shobunote"
PRODUCT_ID = "com.hikuzawa.shobunote.pro"
REFERENCE_NAME = "勝負ノート Pro"
JA_DISPLAY_NAME = "勝負ノート Pro"
JA_DESCRIPTION = "広告を永久に非表示にし、CSV書き出し・復元、Face IDロック、写真添付を解放します。"
EN_DISPLAY_NAME = "PlayLedger Pro"
EN_DESCRIPTION = "Remove ads, unlock CSV backup, Face ID lock & photos."
TARGET_JPY = 600
SUPPORT_URL = "https://hikuzawa.github.io/shobu-note.html"


def load_credentials() -> tuple[str, str, str]:
    key_id = os.environ.get("ASC_KEY_ID", "").strip()
    issuer_id = os.environ.get("ASC_ISSUER_ID", "").strip()
    private_key = os.environ.get("ASC_PRIVATE_KEY", "").strip()
    if key_id and issuer_id and private_key:
        return key_id, issuer_id, private_key

    config_dir = os.environ.get("ASC_CONFIG_DIR") or os.environ.get("LIA_DATA_DIR")
    if config_dir:
        cfg_path = Path(config_dir) / "ios_appstore_config.json"
        key_path = Path(config_dir) / "asc_auth_key.p8"
        if cfg_path.is_file() and key_path.is_file():
            cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
            return cfg["key_id"], cfg["issuer_id"], key_path.read_text(encoding="utf-8")

    sys.exit("ASC 認証情報が見つかりません（環境変数 ASC_KEY_ID / ASC_ISSUER_ID / ASC_PRIVATE_KEY または ASC_CONFIG_DIR を確認）。")


def api(creds: tuple[str, str, str], method: str, path: str, payload: dict | None = None) -> dict:
    key_id, issuer_id, private_key = creds
    now = int(time.time())
    tok = jwt.encode(
        {"iss": issuer_id, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"},
        private_key,
        algorithm="ES256",
        headers={"kid": key_id, "typ": "JWT"},
    )
    headers = {"Authorization": f"Bearer {tok}"}
    data = None
    if payload is not None:
        headers["Content-Type"] = "application/json"
        data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        f"https://api.appstoreconnect.apple.com{path}",
        data=data,
        headers=headers,
        method=method,
    )
    try:
        with urllib.request.urlopen(req, timeout=30) as res:
            body = res.read()
            return json.loads(body) if body else {}
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf-8", "replace")[:800]
        sys.exit(f"ASC {method} {path} -> HTTP {e.code}: {detail}")


def find_app(creds: tuple[str, str, str]) -> dict | None:
    res = api(creds, "GET", f"/v1/apps?filter[bundleId]={BUNDLE_ID}")
    apps = res.get("data", [])
    return apps[0] if apps else None


def find_iap(creds: tuple[str, str, str], app_id: str) -> dict | None:
    res = api(creds, "GET", f"/v1/apps/{app_id}/inAppPurchasesV2?limit=50")
    for item in res.get("data", []):
        if item["attributes"].get("productId") == PRODUCT_ID:
            return item
    return None


def pick_jpy_price_point(creds: tuple[str, str, str], iap_id: str, target_jpy: int) -> tuple[str, str]:
    pts = api(
        creds,
        "GET",
        f"/v2/inAppPurchases/{iap_id}/pricePoints?filter[territory]=JPN&limit=200",
    ).get("data", [])
    if not pts:
        sys.exit("JPN の価格ポイントを取得できませんでした。")
    best = None
    best_diff = 10**9
    for pt in pts:
        raw_price = pt["attributes"].get("customerPrice")
        try:
            price = int(round(float(raw_price)))
        except (TypeError, ValueError):
            continue
        diff = abs(price - target_jpy)
        if diff < best_diff:
            best_diff = diff
            best = (pt["id"], str(price))
    if best is None:
        sys.exit("有効な JPY 価格ポイントが見つかりませんでした。")
    return best


def ensure_urls_and_release_type(creds: tuple[str, str, str], app_id: str) -> None:
    # Set privacyPolicyUrl on appInfoLocalizations
    infos = api(creds, "GET", f"/v1/apps/{app_id}/appInfos").get("data", [])
    if infos:
        info_id = infos[0]["id"]
        info_locs = api(creds, "GET", f"/v1/appInfos/{info_id}/appInfoLocalizations").get("data", [])
        for loc in info_locs:
            attrs = loc["attributes"]
            if attrs.get("privacyPolicyUrl") != SUPPORT_URL:
                api(creds, "PATCH", f"/v1/appInfoLocalizations/{loc['id']}", {
                    "data": {
                        "type": "appInfoLocalizations",
                        "id": loc["id"],
                        "attributes": {"privacyPolicyUrl": SUPPORT_URL},
                    }
                })
                print(f"SET privacyPolicyUrl ({attrs.get('locale')}): {SUPPORT_URL}")

    # Set supportUrl, marketingUrl, and AFTER_APPROVAL on PREPARE_FOR_SUBMISSION version
    vers = api(creds, "GET", f"/v1/apps/{app_id}/appStoreVersions?filter[platform]=IOS&limit=5").get("data", [])
    for ver in vers:
        if ver["attributes"].get("appStoreState") == "PREPARE_FOR_SUBMISSION":
            ver_id = ver["id"]
            if ver["attributes"].get("releaseType") != "AFTER_APPROVAL":
                api(creds, "PATCH", f"/v1/appStoreVersions/{ver_id}", {
                    "data": {
                        "type": "appStoreVersions",
                        "id": ver_id,
                        "attributes": {"releaseType": "AFTER_APPROVAL"},
                    }
                })
                print("SET releaseType: AFTER_APPROVAL")

            vlocs = api(creds, "GET", f"/v1/appStoreVersions/{ver_id}/appStoreVersionLocalizations").get("data", [])
            for vloc in vlocs:
                va = vloc["attributes"]
                patch = {}
                if va.get("supportUrl") != SUPPORT_URL:
                    patch["supportUrl"] = SUPPORT_URL
                if va.get("marketingUrl") != SUPPORT_URL:
                    patch["marketingUrl"] = SUPPORT_URL
                if patch:
                    api(creds, "PATCH", f"/v1/appStoreVersionLocalizations/{vloc['id']}", {
                        "data": {
                            "type": "appStoreVersionLocalizations",
                            "id": vloc["id"],
                            "attributes": patch,
                        }
                    })
                    print(f"SET version URLs ({va.get('locale')}): {SUPPORT_URL}")
            break


def print_status(creds: tuple[str, str, str], app: dict | None) -> None:
    if app is None:
        print(f"APP: 未作成（App Store Connect Web UI で {BUNDLE_ID} の新規Appを作成してください）")
        return
    app_id = app["id"]
    at = app["attributes"]
    print(f"APP: {at.get('name')} (id={app_id}, bundleId={at.get('bundleId')}, sku={at.get('sku')})")

    iap = find_iap(creds, app_id)
    if iap is None:
        print(f"IAP: 未作成 ({PRODUCT_ID})")
    else:
        iat = iap["attributes"]
        print(f"IAP: {iat.get('name')} ({iat.get('productId')}) / type={iat.get('inAppPurchaseType')} / state={iat.get('state')}")

    builds = api(creds, "GET", f"/v1/builds?filter[app]={app_id}&limit=5&sort=-uploadedDate").get("data", [])
    print(f"TESTFLIGHT BUILDS: {len(builds)}件")
    for b in builds:
        ba = b["attributes"]
        print(f"  build={ba.get('version')} state={ba.get('processingState')} uploaded={ba.get('uploadedDate')}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="読み取り確認のみ行う")
    args = parser.parse_args()

    creds = load_credentials()
    app = find_app(creds)
    if args.check:
        print_status(creds, app)
        return

    if app is None:
        sys.exit(
            f"App Store Connect に {BUNDLE_ID} の App レコードがありません。\n"
            "先に Web UI (https://appstoreconnect.apple.com/apps) で新規Appを作成してから再実行してください。"
        )

    app_id = app["id"]
    ensure_urls_and_release_type(creds, app_id)

    iap = find_iap(creds, app_id)
    if iap is None:
        created = api(creds, "POST", "/v2/inAppPurchases", {
            "data": {
                "type": "inAppPurchases",
                "attributes": {
                    "name": REFERENCE_NAME,
                    "productId": PRODUCT_ID,
                    "inAppPurchaseType": "NON_CONSUMABLE",
                    "reviewNote": "One-time purchase that permanently removes banner ads and unlocks CSV export/restore, Face ID app lock, and local photo attachments.",
                },
                "relationships": {
                    "app": {"data": {"type": "apps", "id": app_id}},
                },
            }
        })
        iap = created["data"]
        print(f"CREATED IAP: {PRODUCT_ID} (id={iap['id']})")
    else:
        print(f"EXISTS IAP: {PRODUCT_ID} (id={iap['id']}, state={iap['attributes'].get('state')})")

    iap_id = iap["id"]

    # Localizations (ja + en-US)
    locs = api(creds, "GET", f"/v2/inAppPurchases/{iap_id}/inAppPurchaseLocalizations").get("data", [])
    existing_locales = {loc["attributes"].get("locale") for loc in locs}
    for locale, disp_name, desc in [
        ("ja", JA_DISPLAY_NAME, JA_DESCRIPTION),
        ("en-US", EN_DISPLAY_NAME, EN_DESCRIPTION),
    ]:
        if locale not in existing_locales:
            api(creds, "POST", "/v1/inAppPurchaseLocalizations", {
                "data": {
                    "type": "inAppPurchaseLocalizations",
                    "attributes": {
                        "locale": locale,
                        "name": disp_name,
                        "description": desc,
                    },
                    "relationships": {
                        "inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": iap_id}},
                    },
                }
            })
            print(f"CREATED {locale} IAP localization")
        else:
            print(f"EXISTS {locale} IAP localization")

    # Price schedule (JPN base territory, ¥600)
    price_point_id, actual_jpy = pick_jpy_price_point(creds, iap_id, TARGET_JPY)
    existing_sched = urllib.request.Request(
        f"https://api.appstoreconnect.apple.com/v2/inAppPurchases/{iap_id}/iapPriceSchedule",
        headers={
            "Authorization": "Bearer " + jwt.encode(
                {"iss": creds[1], "iat": int(time.time()), "exp": int(time.time()) + 600, "aud": "appstoreconnect-v1"},
                creds[2],
                algorithm="ES256",
                headers={"kid": creds[0], "typ": "JWT"},
            )
        },
    )
    has_schedule = False
    try:
        with urllib.request.urlopen(existing_sched, timeout=30) as r:
            if r.status == 200:
                has_schedule = True
    except urllib.error.HTTPError:
        has_schedule = False

    if not has_schedule:
        api(creds, "POST", "/v1/inAppPurchasePriceSchedules", {
            "data": {
                "type": "inAppPurchasePriceSchedules",
                "relationships": {
                    "inAppPurchase": {"data": {"type": "inAppPurchases", "id": iap_id}},
                    "baseTerritory": {"data": {"type": "territories", "id": "JPN"}},
                    "manualPrices": {"data": [{"type": "inAppPurchasePrices", "id": "${price1}"}]},
                },
            },
            "included": [
                {
                    "type": "inAppPurchasePrices",
                    "id": "${price1}",
                    "attributes": {"startDate": None},
                    "relationships": {
                        "inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": iap_id}},
                        "inAppPurchasePricePoint": {"data": {"type": "inAppPurchasePricePoints", "id": price_point_id}},
                    },
                }
            ],
        })
        print(f"SET JPN price schedule: ¥{actual_jpy} (target was ¥{TARGET_JPY})")
    else:
        print(f"EXISTS price schedule (nearest tier to ¥{TARGET_JPY}: ¥{actual_jpy})")

    print_status(creds, app)


if __name__ == "__main__":
    main()
