"""kakao_raw.txt 한 파일에서 목록 문서 · CSV · DB 넣기 SQL 을 만듭니다.

실행 (저장소 맨 위 폴더에서):  python research/build_places.py
만드는 것:
  research/jeju-kakao-places.md   사람이 읽는 표 (별점·리뷰 수 포함)
  research/jeju-kakao-places.csv  엑셀로 여는 표 (별점·리뷰 수 포함)
  supabase/seed_places.sql        DB 에 넣는 SQL (별점·리뷰 수는 넣지 않음 — 004_places.sql 설명 참고)
  supabase/migrations/008_place_coords.sql  이미 만든 DB 에 좌표 칸을 더하고 좌표만 채우는 SQL
  supabase/migrations/013_place_photos.sql  이미 만든 DB 에 사진 칸만 채우는 SQL

원본을 고치면(가게를 빼거나 더하면) 이 파일을 다시 실행하세요. 손으로 위 세 파일을 고치지 않습니다.
"""

import csv
import json
import re
from pathlib import Path

ROOT = Path(__file__).parent.parent
RAW = ROOT / "research" / "kakao_raw.txt"
PHOTOS = ROOT / "research" / "place_photos.json"  # 라이선스를 확인한 공개 사진 (fetch_place_photos.py 참고)
DETAILS = ROOT / "research" / "place_details.json"  # 웹 자료를 읽고 요약한 분위기·파는 것·가격 (출처 포함)
COORDS = ROOT / "research" / "place_coords.json"  # 브이월드로 받은 좌표 (fetch_place_coords.py 참고)
DETAIL_KEYS = ["one_liner", "atmosphere", "items", "stay", "tip", "note", "checked_at", "sources"]


def read_details() -> dict:
    """카카오 장소 번호 → details 칸 값. 출처가 하나도 없으면 넣지 않습니다(지어낸 내용 방지)."""
    if not DETAILS.exists():
        return {}
    details = {}
    for item in json.loads(DETAILS.read_text(encoding="utf-8")):
        if not item["sources"] or not all(s["url"].startswith("https://") for s in item["sources"]):
            raise SystemExit(f"{item['name']}: 출처가 없거나 주소가 이상합니다")
        details[item["id"]] = {key: item[key] for key in DETAIL_KEYS}
    return details


def read_coords() -> dict:
    """카카오 장소 번호 → (위도, 경도). 좌표가 없는 가게는 빠집니다(근처 추천에서 제외)."""
    if not COORDS.exists():
        return {}
    return {c["id"]: (c["lat"], c["lng"]) for c in json.loads(COORDS.read_text(encoding="utf-8"))}


def read_photos() -> dict:
    """카카오 장소 번호 → photo 칸 값. 사진 파일이 실제로 웹 폴더에 있는 것만 넣습니다."""
    if not PHOTOS.exists():
        return {}
    photos = {}
    for item in json.loads(PHOTOS.read_text(encoding="utf-8")):
        # TourAPI 사진은 원본 형식 그대로라 .png 일 수 있습니다 (fetch_place_photos.py 와 같은 규칙)
        ext = ".png" if item.get("image_url", "").lower().endswith(".png") else ".jpg"
        src = f"/place-photos/{item['id']}{ext}"
        if not (ROOT / "web" / "public" / src.lstrip("/")).exists():
            raise SystemExit(f"{item['name']}: 사진 파일이 없습니다. 먼저 python research/fetch_place_photos.py")
        photos[item["id"]] = {
            "src": src, "alt": item["alt"], "credit": item["credit"],
            "license": item["license"], "source_url": item["source_url"],
        }
    return photos

# 카카오맵 업종 → 우리 분류 4가지. 표에 없는 업종이 나오면 멈춰서 알려 줍니다.
GROUP = {}
for c in ["인테리어장식판매", "디자인문구", "문구,사무용품", "생활용품점", "패션잡화점", "액세서리", "골동품", "의류소품", "주방용품"]:
    GROUP[c] = "소품샵"
GROUP["기념품판매"] = "기념품샵"
for c in ["미술,공예", "도자기", "도자기,도예촌", "목공예", "가죽공예", "수예,자수", "전통공예", "향수", "보석,귀금속", "액자,표구"]:
    GROUP[c] = "공방"
for c in ["미술관", "전시관", "화랑", "문화시설"]:
    GROUP[c] = "전시"
ORDER = ["소품샵", "기념품샵", "공방", "전시"]


def area_of(address: str) -> str:
    """주소에서 읍·면을 뽑습니다. 읍·면이 아니면 '제주시 시내' 처럼 적습니다."""
    m = re.match(r"(제주시|서귀포시) (\S+[읍면])\b", address)
    return f"{m.group(1)} {m.group(2)}" if m else address.split()[0] + " 시내"


def read_rows() -> list[dict]:
    rows = []
    for line in RAW.read_text(encoding="utf-8").splitlines():
        if not line or line.startswith("#"):
            continue
        name, cat, score, cnt, review, address, pid = line.split("|")
        if cat not in GROUP:
            raise SystemExit(f"분류 표에 없는 업종입니다: {cat} ({name})")
        if not score:
            score, cnt = "후기 미제공", ""
        elif score == "0.0":
            score, cnt = "-", ""
        rows.append({
            "id": pid, "분류": GROUP[cat], "이름": name, "카카오분류": cat, "지역": area_of(address),
            "주소": "제주특별자치도 " + address, "별점": score, "별점수": cnt, "리뷰수": review,
            "링크": "https://place.map.kakao.com/" + pid,
        })
    rows.sort(key=lambda r: (ORDER.index(r["분류"]), r["지역"], -int(r["리뷰수"] or 0)))
    ids = [r["id"] for r in rows]
    if len(ids) != len(set(ids)):
        raise SystemExit("같은 카카오 장소 번호가 두 번 나옵니다. kakao_raw.txt 를 확인하세요.")
    return rows


def write_csv(rows):
    fields = ["분류", "이름", "카카오분류", "지역", "주소", "별점", "별점수", "리뷰수", "링크"]
    with open(ROOT / "research" / "jeju-kakao-places.csv", "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=fields, extrasaction="ignore")
        w.writeheader()
        w.writerows(rows)


def write_md(rows):
    counts = {g: sum(r["분류"] == g for r in rows) for g in ORDER}
    md = [
        "# 제주 소품샵 · 기념품샵 · 공방 · 전시 (카카오맵)", "",
        '> 2026-12-01 카카오맵 검색 결과를 모았습니다. 검색어: 지역별 "○○ 소품샵"(13곳), "제주시/서귀포/애월/구좌 공방", "도자기·반지·향수 공방", "미술관·갤러리·전시관", "기념품".',
        '> 별점 "-" 는 별점이 아직 없는 곳, "후기 미제공" 은 가게가 후기를 닫아 둔 곳입니다. 지역 안에서는 리뷰 많은 순입니다.',
        '> 카카오 분류로 나눴기 때문에 "미술,공예"로 등록된 소품샵이 공방 쪽에 들어간 경우가 있습니다. 벽지·인테리어 시공 업체, 컨벤션센터 등은 뺐습니다.',
        "> 같은 내용을 엑셀로 열 수 있는 [jeju-kakao-places.csv](jeju-kakao-places.csv) 도 있습니다. 서버에서는 `GET /places` 로 씁니다(별점·리뷰 수 제외).", "",
        "| 분류 | 곳 수 |", "|---|---|",
    ]
    md += [f"| {g} | {counts[g]} |" for g in ORDER] + [f"| 합계 | {len(rows)} |", ""]
    for g in ORDER:
        md += [f"## {g} ({counts[g]}곳)", ""]
        current = None
        for r in (r for r in rows if r["분류"] == g):
            if r["지역"] != current:
                current = r["지역"]
                md += ["", f"### {current}", "", "| 이름 | 카카오 분류 | 별점 | 리뷰 | 주소 |", "|---|---|---|---|---|"]
            score = r["별점"] + (f" ({r['별점수']})" if r["별점수"] else "")
            md.append(f"| [{r['이름']}]({r['링크']}) | {r['카카오분류']} | {score} | {r['리뷰수']} | {r['주소'].replace('제주특별자치도 ', '')} |")
        md.append("")
    (ROOT / "research" / "jeju-kakao-places.md").write_text("\n".join(md), encoding="utf-8")


def sql_text(value: str) -> str:
    return "'" + value.replace("'", "''") + "'"


def sql_json(value) -> str:
    return "null" if value is None else sql_text(json.dumps(value, ensure_ascii=False)) + "::jsonb"


def sql_number(value) -> str:
    return "null" if value is None else repr(float(value))


def write_sql(rows, photos, details, coords):
    for name, extra in (("place_photos.json", photos), ("place_details.json", details), ("place_coords.json", coords)):
        unknown = set(extra) - {r["id"] for r in rows}
        if unknown:
            raise SystemExit(f"{name} 에 목록에 없는 장소 번호가 있습니다: {sorted(unknown)}")
    values = [
        f"  ({sql_text(r['id'])}, {sql_text(r['이름'])}, {sql_text(r['분류'])}, {sql_text(r['지역'])}, "
        f"{sql_text(r['카카오분류'])}, {sql_text(r['주소'])}, {sql_text(r['링크'])}, "
        f"{sql_json(photos.get(r['id']))}, {sql_json(details.get(r['id']))}, "
        f"{sql_number(coords.get(r['id'], (None, None))[0])}, {sql_number(coords.get(r['id'], (None, None))[1])})"
        for r in rows
    ]
    sql = [
        f"-- seed_places.sql — 실제 가게 {len(rows)}곳 (카카오맵, 2026-12-01 수집)",
        "-- research/build_places.py 가 research/kakao_raw.txt 로 만든 파일입니다. 손으로 고치지 마세요.",
        "-- Supabase SQL Editor 에서 004_places.sql · 005_place_photos.sql · 006_place_details.sql · 008_place_coords.sql 다음에 실행합니다. 같은 id 는 덮어쓰므로 여러 번 실행해도 안전합니다.",
        f"-- 공개 사진(photo)이 있는 곳: {len(photos)}곳 (research/place_photos.json, 출처는 docs/photo-credits.md)",
        f"-- 분위기·파는 것·가격 요약(details)이 있는 곳: {len(details)}곳 (research/place_details.json, 가게마다 출처 포함)",
        f"-- 좌표(lat, lng)가 있는 곳: {len(coords)}곳 (research/place_coords.json, 브이월드 지오코더)",
        "",
        "insert into public.places (id, name, category, area, kakao_category, address, kakao_url, photo, details, lat, lng) values",
        ",\n".join(values),
        "on conflict (id) do update set",
        "  name = excluded.name, category = excluded.category, area = excluded.area,",
        "  kakao_category = excluded.kakao_category, address = excluded.address, kakao_url = excluded.kakao_url,",
        "  photo = excluded.photo, details = excluded.details, lat = excluded.lat, lng = excluded.lng, updated_at = now();",
        "",
    ]
    (ROOT / "supabase" / "seed_places.sql").write_text("\n".join(sql), encoding="utf-8")


def write_coords_migration(coords):
    """이미 가게가 들어 있는 DB(클라우드)는 이 파일 하나만 실행하면 칸을 더하고 좌표를 채웁니다."""
    values = [f"  ({sql_text(pid)}, {sql_number(lat)}, {sql_number(lng)})" for pid, (lat, lng) in sorted(coords.items())]
    sql = [
        "-- 008_place_coords.sql — 실제 가게(places)에 좌표(위도 lat · 경도 lng) 칸을 더하고 채우기",
        "-- Supabase 대시보드 > SQL Editor 에서 007 다음에 실행합니다. (여러 번 실행해도 안전)",
        "-- research/build_places.py 가 research/place_coords.json 으로 만든 파일입니다. 손으로 고치지 마세요.",
        "--",
        "-- 좌표는 가게 도로명 주소를 브이월드(국토교통부) 지오코더로 바꾼 값입니다(2026-12-03, 건물 번호까지 일치 확인).",
        "-- '근처 가게'(GET /places/nearby)와 챗봇의 거리 순 추천에 씁니다. 좌표가 없는 가게는 null 이고 근처 추천에서 빠집니다.",
        "",
        "alter table public.places add column if not exists lat double precision;",
        "alter table public.places add column if not exists lng double precision;",
        "",
        f"-- 좌표 {len(coords)}곳",
        "update public.places as p set lat = v.lat, lng = v.lng, updated_at = now()",
        "from (values",
        ",\n".join(values),
        ") as v(id, lat, lng)",
        "where p.id = v.id;",
        "",
    ]
    (ROOT / "supabase" / "migrations" / "008_place_coords.sql").write_text("\n".join(sql), encoding="utf-8")


def write_photos_migration(photos):
    """이미 가게가 들어 있는 DB(클라우드)는 이 파일 하나만 실행하면 사진 칸만 채웁니다(seed 전체를 다시 넣지 않아도 됨)."""
    values = [f"  ({sql_text(pid)}, {sql_json(photo)})" for pid, photo in sorted(photos.items())]
    sql = [
        "-- 013_place_photos.sql — 실제 가게(places)의 공개 사진(photo) 칸 채우기",
        "-- Supabase 대시보드 > SQL Editor 에서 실행합니다. (여러 번 실행해도 안전)",
        "-- research/build_places.py 가 research/place_photos.json 으로 만든 파일입니다. 손으로 고치지 마세요.",
        "--",
        "-- 위키미디어 공용(CC) 사진과 TourAPI(한국관광공사, 공공누리 제1 · 3유형) 사진입니다. 출처는 docs/photo-credits.md.",
        "",
        f"-- 사진 {len(photos)}곳",
        "update public.places as p set photo = v.photo, updated_at = now()",
        "from (values",
        ",\n".join(values),
        ") as v(id, photo)",
        "where p.id = v.id;",
        "",
    ]
    (ROOT / "supabase" / "migrations" / "013_place_photos.sql").write_text("\n".join(sql), encoding="utf-8")


if __name__ == "__main__":
    rows = read_rows()
    write_csv(rows)
    write_md(rows)
    photos = read_photos()
    details = read_details()
    coords = read_coords()
    write_sql(rows, photos, details, coords)
    write_coords_migration(coords)
    write_photos_migration(photos)
    print(f"{len(rows)}곳:", {g: sum(r['분류'] == g for r in rows) for g in ORDER}, f"· 사진 {len(photos)}곳 · 요약 {len(details)}곳 · 좌표 {len(coords)}곳")
    print("지역:", sorted({r["지역"] for r in rows}))
