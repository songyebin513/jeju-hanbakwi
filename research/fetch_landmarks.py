"""'근처' 기준이 되는 제주 관광지의 좌표를 브이월드 검색 API 로 받아 api/data/landmarks.json 에 둡니다.

실행 (저장소 맨 위 폴더에서):  api\\.venv\\Scripts\\python research/fetch_landmarks.py
- 키는 api/.env 의 VWORLD_API_KEY. 서버는 만든 JSON 만 읽고 브이월드를 부르지 않습니다.
- 찾은 이름 · 주소를 출력하니 눈으로 확인하세요. 엉뚱한 곳이 잡히면 아래 표의 검색어를 고칩니다.
- 관광지를 더하려면 아래 표에 한 줄 더하고 다시 실행합니다.
"""

import json
import time
from pathlib import Path

import httpx
from dotenv import dotenv_values

ROOT = Path(__file__).parent.parent
OUT = ROOT / "api" / "data" / "landmarks.json"
URL = "https://api.vworld.kr/req/search"

# (보여 줄 이름, 브이월드 검색어(여러 개면 | 로 나눠 차례로), 방문객이 말할 법한 다른 이름들)
# 다른 이름은 챗봇이 말 속에서 찾는 낱말입니다. 겹치지 않게 적습니다(예: "성산"은 성산일출봉에만).
LANDMARKS = [
    ("제주국제공항", "제주국제공항", ["제주공항", "공항"]),
    ("동문재래시장", "동문재래시장", ["동문시장", "동문"]),
    ("용두암", "용두암", []),
    ("이호테우해수욕장", "이호테우해수욕장", ["이호테우", "이호"]),
    ("함덕해수욕장", "함덕해수욕장", ["함덕"]),
    ("김녕해수욕장", "김녕해수욕장", ["김녕"]),
    ("월정리해수욕장", "월정리해수욕장", ["월정리", "월정"]),
    ("세화해수욕장", "세화해수욕장|세화해변", ["세화"]),
    ("비자림", "비자림", []),
    ("만장굴", "만장굴", []),
    ("성산일출봉", "성산일출봉", ["일출봉", "성산"]),
    ("섭지코지", "섭지코지", []),
    ("광치기해변", "광치기해변", ["광치기"]),
    ("우도 하우목동항", "하우목동항선착장", ["우도"]),  # "천진항"은 제주 안에 같은 이름 관광지가 없음
    ("표선해수욕장", "표선해수욕장", ["표선"]),
    ("성읍민속마을", "성읍민속마을", ["성읍"]),
    ("쇠소깍", "쇠소깍", []),
    ("정방폭포", "정방폭포", []),
    ("천지연폭포", "천지연폭포", ["천지연"]),
    ("이중섭거리", "이중섭거리", ["이중섭"]),
    ("서귀포매일올레시장", "서귀포매일올레시장", ["올레시장", "매일시장"]),
    ("중문색달해수욕장", "중문색달해수욕장", ["중문", "색달"]),
    ("중문대포해안주상절리대", "중문대포해안주상절리대", ["주상절리", "대포"]),
    ("산방산", "산방산", []),
    ("용머리해안", "용머리해안", ["용머리"]),
    ("송악산", "송악산", []),
    ("모슬포항", "모슬포항", ["모슬포"]),
    ("오설록 티뮤지엄", "오설록티뮤지엄", ["오설록"]),
    ("협재해수욕장", "협재해수욕장", ["협재"]),
    ("금능해수욕장", "금능해수욕장", ["금능"]),
    ("한림공원", "한림공원", []),
    ("곽지해수욕장", "곽지해수욕장", ["곽지"]),
    ("한담해안산책로", "한담해안산책로|한담해변|한담공원", ["한담", "애월카페거리"]),
    ("새별오름", "새별오름", ["새별"]),
    ("사려니숲길", "사려니숲길", ["사려니"]),
    ("수월봉", "수월봉", []),
]
JEJU = {"lat": (33.10, 33.60), "lng": (126.10, 127.00)}


# 같은 이름이면 관광지다운 분류를 먼저 고릅니다. (같은 이름의 식당 · 정류장보다 관광지 자체가 기준점)
GOOD_CATEGORY = ("테마관광지", "자연지명", "관광", "공원", "항만시설", "시장", "문화")


def _items(key: str, query: str) -> list[dict]:
    items = []
    for page in ("1", "2"):
        for attempt in range(3):  # 브이월드가 가끔 늦게 답합니다. 두 번 더 기다려 봅니다.
            try:
                body = httpx.get(URL, params={
                    "service": "search", "request": "search", "version": "2.0", "crs": "EPSG:4326", "size": "30",
                    "page": page, "query": query, "type": "place", "format": "json", "errorformat": "json", "key": key,
                }, timeout=30).json()["response"]
                break
            except httpx.HTTPError:
                time.sleep(2)
        else:
            raise SystemExit(f"브이월드가 답하지 않습니다: {query}")
        if body.get("status") == "OK":
            items += body["result"]["items"]
        time.sleep(0.2)
    return items


def _same_name(title: str, query: str) -> bool:
    """'함덕해수욕장(함덕서우봉해변)' 처럼 괄호 앞이 검색어와 같으면 같은 곳으로 봅니다. (띄어쓰기 무시)"""
    return title.replace(" ", "").split("(")[0] == query.replace(" ", "")


def search(key: str, queries: str) -> dict | None:
    """검색어를 차례로 물어, 제주 안에서 이름이 같은 곳 중 관광지다운 분류를 고릅니다."""
    for query in queries.split("|"):
        found = []
        for item in _items(key, query):
            lat, lng = float(item["point"]["y"]), float(item["point"]["x"])
            inside = JEJU["lat"][0] < lat < JEJU["lat"][1] and JEJU["lng"][0] < lng < JEJU["lng"][1]
            if inside and _same_name(item["title"], query):
                found.append((not (item.get("category") or "").startswith(GOOD_CATEGORY), lat, lng, item))
        if found:
            found.sort(key=lambda f: f[0])  # 관광지다운 분류가 앞
            _, lat, lng, item = found[0]
            address = item.get("address", {})
            return {"lat": round(lat, 6), "lng": round(lng, 6), "found": f"{item['title']} [{item.get('category', '')}]",
                    "address": address.get("road") or address.get("parcel") or ""}
    return None


def main():
    key = (dotenv_values(ROOT / "api" / ".env").get("VWORLD_API_KEY") or "").strip()
    if not key:
        raise SystemExit("api/.env 에 VWORLD_API_KEY 를 넣어 주세요.")
    out, missing = [], []
    for name, query, aliases in LANDMARKS:
        found = search(key, query)
        time.sleep(0.2)
        if not found:
            missing.append(name)
            continue
        print(f"{name:12} ← {found['found']} | {found['address']} | {found['lat']}, {found['lng']}")
        out.append({"name": name, "aliases": aliases, "lat": found["lat"], "lng": found["lng"], "address": found["address"]})
    OUT.parent.mkdir(exist_ok=True)
    OUT.write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"관광지 {len(out)}/{len(LANDMARKS)}곳 → {OUT.relative_to(ROOT)}")
    for name in missing:
        print("  못 찾음:", name)


if __name__ == "__main__":
    main()
