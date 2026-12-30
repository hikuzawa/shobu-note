# -*- coding: utf-8 -*-
"""App Store Connect から勝負ノート配布用プロビジョニングプロファイルを取得する。"""
import base64
import json
import os
import sys
import time
import urllib.error
import urllib.request

import jwt

KEY_ID = os.environ["ASC_KEY_ID"]
ISSUER_ID = os.environ["ASC_ISSUER_ID"]
PRIVATE_KEY = os.environ["ASC_PRIVATE_KEY"]
BUNDLE_ID = os.environ.get("BUNDLE_ID", "com.hikuzawa.shobunote")


def make_token() -> str:
    now = int(time.time())
    return jwt.encode(
        {"iss": ISSUER_ID, "iat": now, "exp": now + 1200, "aud": "appstoreconnect-v1"},
        PRIVATE_KEY,
        algorithm="ES256",
        headers={"kid": KEY_ID, "typ": "JWT"},
    )


def get_json(path: str) -> dict:
    last_err = None
    for attempt in range(1, 5):
        req = urllib.request.Request(
            f"https://api.appstoreconnect.apple.com{path}",
            headers={"Authorization": f"Bearer {make_token()}"},
        )
        try:
            with urllib.request.urlopen(req, timeout=30) as res:
                return json.loads(res.read())
        except urllib.error.HTTPError as e:
            body = e.read().decode("utf-8", "replace")[:300]
            if e.code in (429, 500, 502, 503, 504) and attempt < 4:
                time.sleep(attempt * 3)
                last_err = f"HTTP {e.code}: {body}"
                continue
            sys.exit(f"App Store Connect API returned {e.code}: {body}")
        except Exception as e:
            last_err = str(e)
            if attempt < 4:
                time.sleep(attempt * 3)
                continue
            break
    sys.exit(f"App Store Connect API request failed after retries: {last_err}")


def main() -> None:
    payload = get_json("/v1/profiles?limit=200&include=bundleId")
    profiles = payload.get("data", [])
    included = {
        item["id"]: item["attributes"]["identifier"]
        for item in payload.get("included", [])
    }

    target = None
    for prof in profiles:
        attrs = prof["attributes"]
        if attrs["profileType"] != "IOS_APP_STORE":
            continue
        if attrs["profileState"] != "ACTIVE":
            continue
        rel = (prof.get("relationships", {}).get("bundleId", {}).get("data") or {})
        if included.get(rel.get("id")) == BUNDLE_ID:
            target = prof
            break

    if target is None:
        sys.exit(
            f"{BUNDLE_ID} 向けの有効な App Store 配布プロファイルが見つかりません。"
        )

    attrs = target["attributes"]
    content = base64.b64decode(attrs["profileContent"])
    uuid = attrs["uuid"]
    name = attrs["name"]

    folder = os.path.expanduser("~/Library/MobileDevice/Provisioning Profiles")
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, f"{uuid}.mobileprovision")
    with open(path, "wb") as f:
        f.write(content)

    print(f"Profile: {name} ({uuid}), expires {attrs.get('expirationDate', '')[:10]}")
    github_env = os.environ.get("GITHUB_ENV")
    if github_env:
        with open(github_env, "a", encoding="utf-8") as f:
            f.write(f"PROFILE_NAME={name}\n")
            f.write(f"PROFILE_UUID={uuid}\n")


if __name__ == "__main__":
    main()
