"""가게 이름으로 TourAPI(한국관광공사)를 검색해, 사진이 있는 후보를 research/tourapi_candidates.json 에 모읍니다.

실행 (저장소 맨 위 폴더에서):  api\\.venv\\Scripts\\python research/search_tourapi_photos.py
  - 키는 api/.env 의 TOUR_API_KEY 를 씁니다(화면 · 서버는 TourAPI 를 부르지 않음).
  - 쓰는 주소: KorService2/searchKeyword2, 제주 lDongRegnCd=50 (2026-12-08 사진 33장 때와 같은 방법).
  - 후보 조건: 가게 이름과 관광정보 이름이 같고, 좌표(research/place_coords.json)가 300m 안이고, 대표 사진이 있을 것.
  - 이미 place_photos.json 에 있는 가게는 건너뜁니다. 시험할 때는 --only "빛의 벙커,취다선" 처럼 이름을 적으면 건너뛰지 않습니다.
  - 공공누리 유형(cpyrhtDivCd)이 Type1 · Type3 인 것만 후보로 둡니다(그 밖의 유형은 skipped 에 이유와 함께 적음).

왜 place_photos.json 에 바로 쓰지 않나: 그 파일에는 사람이 사진을 직접 보고 "이 장소가 맞다"고 확인한 것만 적습니다.
후보를 눈으로 확인한 뒤, 맞는 것만 place_photos.json 에 옮기고 fetch_place_photos.py → build_places.py 순서로 실행하세요.
"""

import argparse
import json
import math
import sys
import time
from pathlib import Path

import httpx
from dotenv import dotenv_values

ROOT = Path(__file__).parent.parent
COORDS = ROOT / "research" / "place_coords.json"
PHOTOS = ROOT / "research" / "place_photos.json"
OUT = ROOT / "research" / "tourapi_candidates.json"
URL = "https://apis.data.go.kr/B551011/KorService2/searchKeyword2"
MAX_METERS = 300
LICENSES = {"Type1": "KOGL Type 1", "Type3": "KOGL Type 3"}


def norm(name: str) -> str:
    """띄어쓰기 차이로 같은 이름을 놓치지 않게 공백을 없앤다."""
    return "".join(name.split())


def meters(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    """두 좌표 사이 거리(m). 300m 안인지 가리는 데만 쓰므로 간단한 식이면 충분하다."""
    dy = (lat2 - lat1) * 111_000
    dx = (lng2 - lng1) * 111_000 * math.cos(math.radians((lat1 + lat2) / 2))
    return math.hypot(dx, dy)


def search(client: httpx.Client, key: str, name: str) -> list[dict]:
    params = {"serviceKey": key, "MobileOS": "ETC", "MobileApp": "jeju-hanbakwi", "_type": "json",
              "keyword": name, "lDongRegnCd": "50", "numOfRows": 10, "pageNo": 1}
    r = client.get(URL, params=params, timeout=20)
    r.raise_for_status()
    items = r.json()["response"]["body"].get("items")
    if not items:  # 결과가 없으면 items 가 빈 문자열로 온다
        return []
    found = items["item"]
    return found if isinstance(found, list) else [found]


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--only", help="이 이름들만 검색(쉼표로 구분). 이미 사진이 있어도 검색함")
    ap.add_argument("--limit", type=int, help="앞에서부터 이 개수만 검색")
    ap.add_argument("--sleep", type=float, default=0.2, help="호출 사이 쉬는 초(기본 0.2)")
    args = ap.parse_args()

    key = dotenv_values(ROOT / "api" / ".env").get("TOUR_API_KEY")
    if not key:
        sys.exit("api/.env 에 TOUR_API_KEY 가 없습니다.")

    places = json.loads(COORDS.read_text(encoding="utf-8"))
    if args.only:
        wanted = {norm(n) for n in args.only.split(",")}
        places = [p for p in places if norm(p["name"]) in wanted]
    else:
        done = {p["id"] for p in json.loads(PHOTOS.read_text(encoding="utf-8"))}
        places = [p for p in places if p["id"] not in done]
    if args.limit:
        places = places[: args.limit]

    candidates, skipped = [], []
    with httpx.Client() as client:
        for i, p in enumerate(places, 1):
            try:
                items = search(client, key, p["name"])
            except (httpx.HTTPError, KeyError, ValueError) as e:  # 한 곳이 실패해도 나머지는 계속
                skipped.append({"id": p["id"], "name": p["name"], "reason": f"호출 실패: {type(e).__name__}"})
                continue
            for it in items:
                if norm(it["title"]) != norm(p["name"]) or not it.get("firstimage"):
                    continue
                dist = meters(p["lat"], p["lng"], float(it["mapy"]), float(it["mapx"]))
                if dist > MAX_METERS:
                    continue
                lic = LICENSES.get(it.get("cpyrhtDivCd", ""))
                if not lic:
                    skipped.append({"id": p["id"], "name": p["name"], "reason": f"공공누리 유형 {it.get('cpyrhtDivCd') or '없음'}"})
                    continue
                candidates.append({"id": p["id"], "name": p["name"], "source": "tourapi", "image_url": it["firstimage"],
                                   "alt": "", "credit": "한국관광공사", "license": lic, "source_url": it["firstimage"],
                                   "contentid": it["contentid"], "distance_m": round(dist)})
                break
            print(f"\r{i}/{len(places)} 후보 {len(candidates)}", end="", flush=True)
            time.sleep(args.sleep)

    OUT.write_text(json.dumps({"candidates": candidates, "skipped": skipped}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"\n후보 {len(candidates)}곳, 건너뜀 {len(skipped)}곳 → {OUT.relative_to(ROOT)}")
    print("alt(사진 설명)는 비어 있습니다. 사진을 직접 보고 확인한 뒤 place_photos.json 에 옮기며 적으세요.")


if __name__ == "__main__":
    main()
