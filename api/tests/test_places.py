"""실제 가게 목록 주소(/places)와 넣을 데이터. docs/api.md 의 약속을 지키는지 확인합니다."""

import re
from pathlib import Path

ROOT = Path(__file__).parent.parent.parent
PLACE_FIELDS = {"id", "name", "category", "area", "kakao_category", "address", "kakao_url"}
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


def test_place_detail_and_404(client):
    assert client.get("/places/103").json()["category"] == "공방"
    missing = client.get("/places/999")
    assert missing.status_code == 404
    assert "detail" in missing.json()


def test_seed_places_is_clean():
    """seed_places.sql 의 가게는 id 가 겹치지 않고, 분류·지역·링크가 약속한 모양이어야 합니다."""
    sql = (ROOT / "supabase" / "seed_places.sql").read_text(encoding="utf-8")
    rows = re.findall(r"^  \('(\d+)', '(?:[^']|'')*', '([^']+)', '([^']+)', '(?:[^']|'')*', '제주특별자치도 [^']*', 'https://place\.map\.kakao\.com/(\d+)'\)", sql, flags=re.M)
    assert len(rows) == 549
    assert len({r[0] for r in rows}) == 549
    for place_id, category, area, url_id in rows:
        assert category in CATEGORIES
        assert re.fullmatch(r"(제주시|서귀포시) (\S+[읍면]|시내)", area), area
        assert place_id == url_id


def test_seed_places_matches_raw_file():
    """seed_places.sql 은 kakao_raw.txt 로 만든 것이라 개수가 같아야 합니다(손으로 고치지 않았는지)."""
    raw = (ROOT / "research" / "kakao_raw.txt").read_text(encoding="utf-8")
    raw_count = sum(1 for line in raw.splitlines() if line and not line.startswith("#"))
    sql = (ROOT / "supabase" / "seed_places.sql").read_text(encoding="utf-8")
    assert sql.count("https://place.map.kakao.com/") == raw_count
