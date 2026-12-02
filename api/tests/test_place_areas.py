"""지역 지도용 '지역별 가게 수' (GET /places/areas, services/place_areas). docs/api.md 의 약속을 지키는지 확인합니다."""

from services.place_areas import PLACE_AREAS, area_counts


def test_area_counts_fills_all_13_areas_in_order():
    counts = area_counts(["제주시 애월읍", "제주시 애월읍", "서귀포시 시내"])
    assert [c["area"] for c in counts] == PLACE_AREAS
    assert len(counts) == 13
    by_area = {c["area"]: c["count"] for c in counts}
    assert by_area["제주시 애월읍"] == 2 and by_area["서귀포시 시내"] == 1 and by_area["제주시 우도면"] == 0


def test_area_counts_keeps_unknown_area_at_the_end():
    counts = area_counts(["어딘가 새 지역"])
    assert counts[-1] == {"area": "어딘가 새 지역", "count": 1}


def test_places_areas_endpoint(client):
    body = client.get("/places/areas").json()
    assert body["total"] == 4
    by_area = {c["area"]: c["count"] for c in body["items"]}
    assert by_area["제주시 애월읍"] == 2 and by_area["제주시 구좌읍"] == 1 and by_area["서귀포시 시내"] == 1
    assert len(body["items"]) == 13


def test_places_areas_filters_by_category_and_name_not_area(client):
    by_area = {c["area"]: c["count"] for c in client.get("/places/areas", params={"category": "소품샵"}).json()["items"]}
    assert by_area["제주시 애월읍"] == 1 and by_area["서귀포시 시내"] == 0
    assert client.get("/places/areas", params={"q": "귤"}).json()["total"] == 2
    # area 는 받지 않으므로 넣어도 모든 지역을 셉니다
    assert client.get("/places/areas", params={"area": "제주시 구좌읍"}).json()["total"] == 4


def test_places_areas_is_not_read_as_place_id(client):
    assert client.get("/places/areas").status_code == 200


def test_server_areas_match_web_chips():
    """서버의 지역 순서와 웹의 지역 칩(PLACE_AREAS, '전체 지역' 제외)이 같아야 지도와 칩이 어긋나지 않습니다."""
    import re
    from pathlib import Path

    source = (Path(__file__).parent.parent.parent / "web" / "src" / "lib" / "places.ts").read_text(encoding="utf-8")
    block = source[source.index("export const PLACE_AREAS = [") :]
    block = block[: block.index("];")]
    web_areas = re.findall(r'"([^"]+)"', block)
    assert web_areas[0] == "전체 지역"
    assert web_areas[1:] == PLACE_AREAS
