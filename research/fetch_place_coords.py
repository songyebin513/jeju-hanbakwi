"""가게 주소 → 좌표(위도 · 경도). 브이월드(국토교통부) 지오코더로 한 번 받아 research/place_coords.json 에 둡니다.

실행 (저장소 맨 위 폴더에서):  api\\.venv\\Scripts\\python research/fetch_place_coords.py
- 키는 api/.env 의 VWORLD_API_KEY 를 씁니다(화면 · 서버는 브이월드를 부르지 않음).
- 이미 받은 가게는 건너뜁니다. 가게를 더한 뒤 다시 실행하면 새 가게만 묻습니다.
- 다 받으면 python research/build_places.py 로 DB 에 넣을 SQL 을 다시 만듭니다.

왜 브이월드인가: OpenStreetMap 은 40곳 중 10곳만 건물 위치까지 맞았고(나머지는 길 어딘가),
브이월드는 같은 40곳이 모두 도로명 주소의 건물 번호까지 맞았습니다. (2026-12-03 시험)
"""

import json
import re
import sys
import time
from pathlib import Path

import httpx
from dotenv import dotenv_values

sys.path.insert(0, str(Path(__file__).parent))
from build_places import read_rows  # noqa: E402

ROOT = Path(__file__).parent.parent
OUT = ROOT / "research" / "place_coords.json"
URL = "https://api.vworld.kr/req/address"
# 제주도를 감싸는 네모. 이 밖의 좌표가 나오면 잘못 찾은 것으로 봅니다.
JEJU = {"lat": (33.10, 33.60), "lng": (126.10, 127.00)}


def clean(address: str) -> str:
    """'… 중앙로7길 25 1층 101호' → '… 중앙로7길 25'. 층 · 호수는 지오코더가 못 알아듣습니다."""
    m = re.match(r"^(.*?\S(?:로|길)\s+\d+(?:-\d+)?)", address)
    return m.group(1) if m else address


def geocode(key: str, address: str) -> dict | None:
    """도로명 주소로 먼저, 안 되면 지번 주소로 묻습니다. 제주 밖이면 None."""
    for kind in ("road", "parcel"):
        body = httpx.get(URL, params={
            "service": "address", "request": "getcoord", "version": "2.0", "crs": "epsg:4326",
            "address": address, "refine": "true", "simple": "false", "format": "json", "type": kind, "key": key,
        }, timeout=30).json()["response"]
        if body.get("status") == "OK":
            lat, lng = float(body["result"]["point"]["y"]), float(body["result"]["point"]["x"])
            if JEJU["lat"][0] < lat < JEJU["lat"][1] and JEJU["lng"][0] < lng < JEJU["lng"][1]:
                return {"lat": round(lat, 6), "lng": round(lng, 6), "matched": body.get("refined", {}).get("text", "")}
        time.sleep(0.1)
    return None


def main():
    key = (dotenv_values(ROOT / "api" / ".env").get("VWORLD_API_KEY") or "").strip()
    if not key:
        raise SystemExit("api/.env 에 VWORLD_API_KEY 를 넣어 주세요.")
    saved = {c["id"]: c for c in json.loads(OUT.read_text(encoding="utf-8"))} if OUT.exists() else {}
    rows = read_rows()
    failed = []
    for row in rows:
        if row["id"] in saved:
            continue
        found = geocode(key, clean(row["주소"]))
        if found:
            saved[row["id"]] = {"id": row["id"], "name": row["이름"], **found}
        else:
            failed.append(f"{row['이름']} ({row['주소']})")
        time.sleep(0.1)
    # 목록에서 빠진 가게의 좌표는 지웁니다.
    ids = {r["id"] for r in rows}
    coords = sorted((c for c in saved.values() if c["id"] in ids), key=lambda c: c["id"])
    OUT.write_text(json.dumps(coords, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"좌표 {len(coords)}/{len(rows)}곳 → {OUT.relative_to(ROOT)}")
    for item in failed:
        print("  못 찾음:", item)


if __name__ == "__main__":
    main()
