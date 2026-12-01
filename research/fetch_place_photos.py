"""place_photos.json 에 적은 공개 사진을 웹 폴더로 받아 옵니다 (가로 960px, 원본을 고치지 않고 크기만 줄인 것).

실행 (저장소 맨 위 폴더에서):  python research/fetch_place_photos.py
  - research/place_photos.json 의 사진마다 위키미디어 공용에 라이선스·저작자를 다시 물어보고,
    파일에 적은 값과 다르면 받지 않고 멈춥니다(손으로 적은 출처가 틀리지 않게).
  - 받은 파일: web/public/place-photos/<카카오 장소 번호>.jpg
그다음 research/build_places.py 를 실행하면 seed_places.sql 에 사진이 들어갑니다.

place_photos.json 에는 사람이 사진을 직접 보고 "이 장소가 맞다"고 확인한 것만 적습니다.
자유 이용 라이선스(CC0 · 퍼블릭 도메인 · CC BY · CC BY-SA · 공공누리 제1유형)만 씁니다.
"""

import json
import re
import time
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).parent.parent
LIST = ROOT / "research" / "place_photos.json"
OUT = ROOT / "web" / "public" / "place-photos"
UA = "jeju-hanbakwi-edu/1.0 (educational project; python urllib)"
ALLOWED = re.compile(r"^(CC0|Public domain|CC BY(-SA)? [0-9.]+( [a-z]+)?|KOGL Type 1)$")


def commons_info(file_title: str) -> dict:
    params = {
        "action": "query", "format": "json", "titles": file_title, "prop": "imageinfo",
        "iiprop": "url|extmetadata", "iiurlwidth": "960",
    }
    req = urllib.request.Request("https://commons.wikimedia.org/w/api.php?" + urllib.parse.urlencode(params), headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=30) as r:
        page = next(iter(json.loads(r.read())["query"]["pages"].values()))
    info = page["imageinfo"][0]
    meta = info["extmetadata"]
    text = lambda key: re.sub(r"<[^>]+>", "", meta.get(key, {}).get("value", "")).strip()
    return {"thumb": info["thumburl"], "license": text("LicenseShortName"), "artist": text("Artist"), "page": info["descriptionurl"]}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    photos = json.loads(LIST.read_text(encoding="utf-8"))
    for item in photos:
        info = commons_info(item["file"])
        if info["license"] != item["license"] or not ALLOWED.match(info["license"]):
            raise SystemExit(f"{item['name']}: 라이선스가 다릅니다 (적은 값 {item['license']!r}, 공용 {info['license']!r})")
        target = OUT / f"{item['id']}.jpg"
        if not target.exists():
            req = urllib.request.Request(info["thumb"], headers={"User-Agent": UA})
            with urllib.request.urlopen(req, timeout=60) as r:
                data = r.read()
            if not data.startswith(b"\xff\xd8"):
                raise SystemExit(f"{item['name']}: JPEG 파일이 아닙니다")
            target.write_bytes(data)
            time.sleep(2)  # 공용 서버에 부담을 주지 않도록 천천히
        print(f"{item['id']} {item['name']}: {info['license']} · {info['artist'][:40]} → {target.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
