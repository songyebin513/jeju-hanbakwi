"""실제 가게 목록 주소(/places)와 넣을 데이터. docs/api.md 의 약속을 지키는지 확인합니다."""

import re
from pathlib import Path

ROOT = Path(__file__).parent.parent.parent
PLACE_FIELDS = {"id", "name", "category", "area", "kakao_category", "address", "kakao_url", "photo", "details", "lat", "lng"}
DETAIL_FIELDS = {"one_liner", "atmosphere", "items", "stay", "tip", "note", "checked_at", "sources"}
CATEGORIES = {"소품샵", "기념품샵", "공방", "전시"}


def test_places_list_shape_and_order(client):
    body = client.get("/places").json()
    assert body["total"] == 4 and body["page"] == 1 and body["size"] == 50
    assert set(body["items"][0]) == PLACE_FIELDS
    # 지역 → 이름 순서
    assert [p["id"] for p in body["items"]] == ["104", "102", "103", "101"]


def test_places_filters(client):
    assert client.get("/places", params={"category": "소품샵"}).json()["total"] == 2
    by_area = client.get("/places", params={"area": "제주시 애월읍"}).json()
    assert {p["id"] for p in by_area["items"]} == {"101", "103"}
    both = client.get("/places", params={"category": "공방", "area": "제주시 애월읍"}).json()
    assert [p["name"] for p in both["items"]] == ["귤밭공방"]
    assert client.get("/places", params={"q": "귤"}).json()["total"] == 2


def test_places_no_match_is_empty_not_error(client):
    res = client.get("/places", params={"category": "전시", "area": "제주시 우도면"})
    assert res.status_code == 200
    assert res.json() == {"items": [], "total": 0, "page": 1, "size": 50}


def test_places_paging(client):
    second = client.get("/places", params={"size": 3, "page": 2}).json()
    assert second["total"] == 4 and [p["id"] for p in second["items"]] == ["101"]


def test_places_page_past_end_is_empty(client):
    body = client.get("/places", params={"size": 2, "page": 9}).json()
    assert body["items"] == [] and body["total"] == 4


def test_places_bad_paging_is_422(client):
    assert client.get("/places", params={"page": 0}).status_code == 422
    assert client.get("/places", params={"size": 101}).status_code == 422


def test_place_photo_is_null_or_full_credit(client):
    items = {p["id"]: p for p in client.get("/places").json()["items"]}
    assert items["101"]["photo"] is None
    assert set(items["104"]["photo"]) == {"src", "alt", "credit", "license", "source_url"}


def test_place_details_is_null_or_with_sources(client):
    items = {p["id"]: p for p in client.get("/places").json()["items"]}
    assert items["101"]["details"] is None
    details = items["104"]["details"]
    assert set(details) == DETAIL_FIELDS
    assert details["items"] == [{"name": "입장권 (성인)", "price": "2천 원 (2026년)"}]
    assert set(details["sources"][0]) == {"title", "url", "date"}


def test_seed_place_details_all_have_sources():
    """요약이 있는 곳은 출처가 하나 이상 있고, 칸이 약속한 모양이어야 합니다(지어낸 요약 방지)."""
    import json

    sql = (ROOT / "supabase" / "seed_places.sql").read_text(encoding="utf-8")
    found = [json.loads(m.replace("''", "'")) for m in re.findall(r"'(\{\"one_liner\"(?:[^']|'')*)'::jsonb", sql)]
    # research/place_details.json 에 있는 곳 수와 같아야 합니다(1차 17곳 + 2차 391곳 = 408곳, 2026-12-02)
    expected = json.loads((ROOT / "research" / "place_details.json").read_text(encoding="utf-8"))
    assert len(found) == len(expected) > 0
    for details in found:
        assert set(details) == DETAIL_FIELDS
        assert details["sources"] and all(s["url"].startswith("https://") for s in details["sources"])
        assert re.fullmatch(r"\d{4}-\d{2}-\d{2}", details["checked_at"]), details["checked_at"]
        assert all(set(item) == {"name", "price"} for item in details["items"])


def test_place_detail_and_404(client):
    assert client.get("/places/103").json()["category"] == "공방"
    missing = client.get("/places/999")
    assert missing.status_code == 404
    assert "detail" in missing.json()


def test_seed_places_is_clean():
    """seed_places.sql 의 가게는 id 가 겹치지 않고, 분류·지역·링크가 약속한 모양이어야 합니다."""
    sql = (ROOT / "supabase" / "seed_places.sql").read_text(encoding="utf-8")
    rows = re.findall(r"^  \('(\d+)', '(?:[^']|'')*', '([^']+)', '([^']+)', '(?:[^']|'')*', '제주특별자치도 [^']*', 'https://place\.map\.kakao\.com/(\d+)', (?:null|'(?:[^']|'')*'::jsonb), (?:null|'(?:[^']|'')*'::jsonb), (?:null|33\.\d+), (?:null|12[67]\.\d+)\)", sql, flags=re.M)
    assert len(rows) == 549
    assert len({r[0] for r in rows}) == 549
    for place_id, category, area, url_id in rows:
        assert category in CATEGORIES
        assert re.fullmatch(r"(제주시|서귀포시) (\S+[읍면]|시내)", area), area
        assert place_id == url_id


def test_seed_place_photos_have_credit_and_file():
    """사진이 있는 곳은 출처 다섯 칸이 모두 차 있고, 라이선스가 자유 이용이며, 사진 파일이 웹에 실제로 있어야 합니다."""
    import json

    sql = (ROOT / "supabase" / "seed_places.sql").read_text(encoding="utf-8")
    photos = [json.loads(m.replace("''", "'")) for m in re.findall(r"'(\{\"src\"(?:[^']|'')*)'::jsonb", sql)]
    for photo in photos:
        assert set(photo) == {"src", "alt", "credit", "license", "source_url"}
        assert all(photo.values()), photo
        assert re.fullmatch(r"CC0|Public domain|CC BY(-SA)? [0-9.]+( [a-z]+)?|KOGL Type 1", photo["license"]), photo
        assert photo["source_url"].startswith("https://commons.wikimedia.org/wiki/File:")
        assert (ROOT / "web" / "public" / photo["src"].lstrip("/")).exists(), photo["src"]


def test_seed_places_matches_raw_file():
    """seed_places.sql 은 kakao_raw.txt 로 만든 것이라 개수가 같아야 합니다(손으로 고치지 않았는지)."""
    raw = (ROOT / "research" / "kakao_raw.txt").read_text(encoding="utf-8")
    raw_count = sum(1 for line in raw.splitlines() if line and not line.startswith("#"))
    sql = (ROOT / "supabase" / "seed_places.sql").read_text(encoding="utf-8")
    # 요약의 출처에도 카카오맵 주소가 들어가므로, 주소 대신 넣는 줄(  ('번호', ...) 수를 셉니다
    assert len(re.findall(r"^  \('\d+', ", sql, flags=re.M)) == raw_count
