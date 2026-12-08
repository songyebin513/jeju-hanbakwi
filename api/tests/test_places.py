"""실제 가게 목록 주소(/places)와 넣을 데이터. docs/api.md 의 약속을 지키는지 확인합니다."""

import re
from pathlib import Path

ROOT = Path(__file__).parent.parent.parent
PLACE_FIELDS = {"id", "name", "category", "area", "kakao_category", "address", "kakao_url", "photo", "details", "lat", "lng"}
DETAIL_FIELDS = {"one_liner", "atmosphere", "items", "stay", "tip", "note", "checked_at", "sources"}
CATEGORIES = {"소품샵", "기념품샵", "공방", "전시"}


def test_places_list_shape_and_order(client):
    body = client.get("/places").json()
    assert body["total"] == 4 and body["size"] == 50 and body["next_cursor"] is None and "page" not in body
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
    assert res.json() == {"items": [], "total": 0, "next_cursor": None, "size": 50}


def walk(client, size, **params):
    """next_cursor 가 null 이 될 때까지 따라가며 (id 목록, 요청 횟수, 마지막 응답) 을 돌려줍니다. 첫 요청에는 cursor 를 보내지 않습니다."""
    ids, cursor, calls = [], None, 0
    while True:
        query = {**params, "size": size, **({"cursor": cursor} if cursor else {})}
        body = client.get("/places", params=query).json()
        calls += 1
        ids += [p["id"] for p in body["items"]]
        cursor = body["next_cursor"]
        if cursor is None or calls > 20:
            return ids, calls, body


def test_cursor_walk_has_no_overlap_or_gap_and_ends_with_null(client):
    first = client.get("/places", params={"size": 3}).json()
    assert len(first["items"]) == 3 and first["next_cursor"] and first["total"] == 4
    ids, calls, last = walk(client, 3)
    assert ids == ["104", "102", "103", "101"]          # 겹침 · 빠짐 없이 전체, 순서 그대로
    assert calls == 2 and last["next_cursor"] is None and last["total"] == 4
    assert len(set(ids)) == len(ids) == last["total"]


def test_cursor_walk_size_one_visits_every_place_once(client):
    ids, calls, _ = walk(client, 1)
    assert ids == ["104", "102", "103", "101"] and calls == 4


def test_cursor_exact_fit_has_no_extra_page(client):
    """딱 맞게 끝나면(전체 4 · size 4) 다음 묶음이 없으니 next_cursor 는 처음부터 null 입니다."""
    body = client.get("/places", params={"size": 4}).json()
    assert len(body["items"]) == 4 and body["next_cursor"] is None


def test_cursor_keeps_the_same_filter_and_total(client):
    first = client.get("/places", params={"category": "소품샵", "size": 1}).json()
    assert first["total"] == 2 and first["next_cursor"]
    second = client.get("/places", params={"category": "소품샵", "size": 1, "cursor": first["next_cursor"]}).json()
    assert second["total"] == 2 and second["next_cursor"] is None            # 전체 개수는 커서와 상관없이 같음
    assert {first["items"][0]["id"], second["items"][0]["id"]} == {"101", "102"}
    ids, _, _ = walk(client, 1, q="귤")
    assert ids == ["103", "101"]


def test_cursor_survives_data_changing_between_requests(client, repo):
    """쪽 번호 방식은 여기서 겹치거나 빠집니다. 커서는 마지막으로 받은 줄 다음부터라 그대로 이어집니다."""
    first = client.get("/places", params={"size": 2}).json()
    assert [p["id"] for p in first["items"]] == ["104", "102"]
    repo.places[:] = [p for p in repo.places if p["id"] != "104"]            # 이미 받은 가게가 사라짐
    repo.places.append({**repo.places[0], "id": "900", "name": "가나다", "area": "제주시 구좌읍"})  # 새 가게가 앞쪽에 생김
    second = client.get("/places", params={"size": 2, "cursor": first["next_cursor"]}).json()
    assert [p["id"] for p in second["items"]] == ["103", "101"]              # 빠지거나 겹치지 않음


def test_cursor_with_special_characters_in_name(client, repo):
    """이름에 쉼표 · 괄호 · 큰따옴표 · 역슬래시가 있어도 커서가 깨지지 않습니다."""
    for i, name in enumerate(["점,점(둘)", '따옴표"집', "역슬래시\\집"]):
        repo.places.append({**repo.places[0], "id": f"s{i}", "name": name, "area": "제주시 시내"})
    ids, _, last = walk(client, 2)
    assert len(ids) == len(set(ids)) == last["total"] == 7


def test_bad_cursor_is_400_not_500(client):
    # 깨진 글자 · {} · [] · 숫자 3개 · 객체 · 긴 글자 3개짜리가 아닌 것
    for bad in ["not-a-cursor", "!!!", "e30", "W10", "WzEsMiwzXQ", "eyJhIjoxfQ"]:
        res = client.get("/places", params={"cursor": bad})
        assert res.status_code == 400 and "cursor" in res.json()["detail"], bad
    assert client.get("/places", params={"cursor": "x" * 301}).status_code == 422   # 너무 긴 커서


def test_page_param_is_gone_and_size_is_capped_at_50(client):
    assert client.get("/places", params={"size": 0}).status_code == 422
    assert client.get("/places", params={"size": 51}).status_code == 422
    assert client.get("/places", params={"size": 100}).status_code == 422
    assert client.get("/places", params={"size": 50}).status_code == 200
    assert "page" not in client.get("/places", params={"page": 2}).json()      # 모르는 쿼리는 무시, 응답에 page 없음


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
        assert re.fullmatch(r"CC0|Public domain|CC BY(-SA)? [0-9.]+( [a-z]+)?|KOGL Type [13]", photo["license"]), photo
        # 출처는 위키미디어 공용 파일 쪽이거나 TourAPI(한국관광공사) 원본 사진 주소
        assert photo["source_url"].startswith(("https://commons.wikimedia.org/wiki/File:", "https://tong.visitkorea.or.kr/")), photo
        assert (ROOT / "web" / "public" / photo["src"].lstrip("/")).exists(), photo["src"]


def test_seed_places_matches_raw_file():
    """seed_places.sql 은 kakao_raw.txt 로 만든 것이라 개수가 같아야 합니다(손으로 고치지 않았는지)."""
    raw = (ROOT / "research" / "kakao_raw.txt").read_text(encoding="utf-8")
    raw_count = sum(1 for line in raw.splitlines() if line and not line.startswith("#"))
    sql = (ROOT / "supabase" / "seed_places.sql").read_text(encoding="utf-8")
    # 요약의 출처에도 카카오맵 주소가 들어가므로, 주소 대신 넣는 줄(  ('번호', ...) 수를 셉니다
    assert len(re.findall(r"^  \('\d+', ", sql, flags=re.M)) == raw_count
