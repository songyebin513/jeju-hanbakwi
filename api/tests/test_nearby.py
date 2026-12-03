"""좌표로 근처 가게 찾기: services/geo · landmarks, GET /places/nearby, 챗봇의 기준점. docs/api.md 의 약속을 확인합니다."""

import pytest

import main
from config import settings
from deps import get_chat_ai
from services import geo, landmarks
from services.chat import reference_point

pytestmark = pytest.mark.usefixtures("logged_in")  # 챗봇은 로그인이 필요합니다

HANDAM = (33.462754, 126.310097)  # 한담해안산책로 (api/data/landmarks.json)


# ---------- 순수 계산 ----------

def test_distance_km_is_about_right():
    # 제주공항 ↔ 성산일출봉 직선 거리는 약 42km
    assert 41 < geo.distance_km(33.5066, 126.4929, 33.4580, 126.9425) < 43
    assert geo.distance_km(*HANDAM, *HANDAM) == 0


def test_in_jeju():
    assert geo.in_jeju(33.49, 126.53)
    assert not geo.in_jeju(37.56, 126.97)  # 서울


def test_nearby_order_radius_exclude_category():
    places = [
        {"id": "a", "name": "가", "category": "공방", "lat": 33.4700, "lng": 126.3270},
        {"id": "b", "name": "나", "category": "소품샵", "lat": 33.4640, "lng": 126.3115},
        {"id": "c", "name": "다", "category": "소품샵", "lat": None, "lng": None},  # 좌표 없음 → 빠짐
        {"id": "d", "name": "라", "category": "소품샵", "lat": 33.2460, "lng": 126.5650},  # 30km 넘음
    ]
    items, total = geo.nearby(places, *HANDAM, radius_km=5, limit=10)
    assert [p["id"] for p in items] == ["b", "a"] and total == 2
    assert items[0]["distance_km"] == 0.2
    assert geo.nearby(places, *HANDAM, 5, 10, exclude="b")[0][0]["id"] == "a"
    assert [p["id"] for p in geo.nearby(places, *HANDAM, 5, 10, category="공방")[0]] == ["a"]
    items, total = geo.nearby(places, *HANDAM, 50, 1)
    assert len(items) == 1 and total == 3  # limit 는 돌려주는 수만 줄임


def test_landmark_table_is_in_jeju_and_has_no_duplicate_words():
    table = landmarks.load()
    assert len(table) >= 30
    assert all(geo.in_jeju(t["lat"], t["lng"]) for t in table)
    words = [w.replace(" ", "") for t in table for w in [t["name"], *t["aliases"]]]
    assert len(words) == len(set(words))


def test_find_landmark_prefers_longest_name():
    assert landmarks.find("성산일출봉 갔다가")["name"] == "성산일출봉"
    assert landmarks.find("동문 시장 근처")["name"] == "동문재래시장"
    assert landmarks.find("한담 쪽 소품샵")["name"] == "한담해안산책로"
    assert landmarks.find("소품샵 추천해 줘") is None


def test_reference_point_order():
    said = lambda *texts: [{"role": "user" if i % 2 == 0 else "model", "text": t} for i, t in enumerate(texts)]
    here = {"lat": 33.25, "lng": 126.56}
    # 마지막 말의 관광지가 내 위치보다 먼저
    assert reference_point(said("한담 근처 소품샵"), here)["name"] == "한담해안산책로"
    # 관광지가 없으면 내 위치
    assert reference_point(said("소품샵 추천"), here) == {"name": "내 위치", "kind": "location", **here}
    # 지역 이름을 콕 집으면 내 위치를 쓰지 않음 (지역으로 고름)
    assert reference_point(said("애월 소품샵"), here) is None
    # 제주 밖 위치는 무시하고, 앞선 말의 관광지를 이어받음
    seoul = {"lat": 37.56, "lng": 126.97}
    assert reference_point(said("세화 갈 거예요", "무엇을 찾으세요?", "소품 추천"), seoul)["name"] == "세화해수욕장"
    assert reference_point(said("소품 추천"), seoul) is None


# ---------- GET /places/nearby ----------

def test_nearby_places_route(client):
    body = client.get("/places/nearby", params={"lat": HANDAM[0], "lng": HANDAM[1]}).json()
    assert [p["id"] for p in body["items"]] == ["101", "103"] and body["total"] == 2
    assert body["items"][0]["distance_km"] == 0.2 and body["items"][0]["lat"] == 33.4640


def test_nearby_places_exclude_category_limit(client):
    base = {"lat": HANDAM[0], "lng": HANDAM[1]}
    assert [p["id"] for p in client.get("/places/nearby", params={**base, "exclude": "101"}).json()["items"]] == ["103"]
    assert [p["id"] for p in client.get("/places/nearby", params={**base, "category": "공방"}).json()["items"]] == ["103"]
    body = client.get("/places/nearby", params={**base, "limit": 1}).json()
    assert len(body["items"]) == 1 and body["total"] == 2


def test_nearby_places_empty_is_not_error(client):
    body = client.get("/places/nearby", params={"lat": 33.30, "lng": 126.80, "radius_km": 0.5}).json()
    assert body == {"items": [], "total": 0}


@pytest.mark.parametrize("params", [
    {"lng": 126.3},                                    # lat 빠짐
    {"lat": 91, "lng": 126.3},                         # 범위 밖
    {"lat": 33.4, "lng": 126.3, "radius_km": 31},
    {"lat": 33.4, "lng": 126.3, "limit": 21},
])
def test_nearby_places_bad_query_is_422(client, params):
    assert client.get("/places/nearby", params=params).status_code == 422


def test_nearby_is_not_read_as_place_id(client):
    # /places/{place_id} 보다 먼저 등록되어 "nearby"를 가게 번호로 읽지 않습니다.
    assert client.get("/places/nearby").status_code == 422


# ---------- 챗봇 ----------

def post(client, text, location=None):
    body = {"messages": [{"role": "user", "text": text}]}
    if location is not None:
        body["location"] = location
    return client.post("/chat", json=body)


def test_chat_rule_uses_landmark_and_distance(client):
    body = post(client, "한담 근처 소품샵 추천해 줘").json()
    assert body["mode"] == "rule" and body["near"] == {"name": "한담해안산책로", "kind": "landmark"}
    assert [(p["name"], p["distance_km"]) for p in body["places"]] == [("귤빛소품", 0.2)]
    assert "0.2km" in body["reply"]


def test_chat_rule_uses_my_location(client):
    body = post(client, "가까운 소품샵", {"lat": 33.5245, "lng": 126.8560}).json()
    assert body["near"] == {"name": "내 위치", "kind": "location"}
    assert [p["name"] for p in body["places"]] == ["바다상점"]
    assert "지금 계신 곳" in body["reply"]


def test_chat_ignores_location_outside_jeju(client):
    body = post(client, "애월에서 만들기 체험", {"lat": 37.56, "lng": 126.97}).json()
    assert body["near"] is None and [p["name"] for p in body["places"]] == ["귤밭공방"]


def test_chat_bad_location_is_422(client):
    assert post(client, "소품샵", {"lat": 100, "lng": 126.5}).status_code == 422


def test_chat_ai_gets_nearby_catalog_with_distance(client, monkeypatch):
    state = {}
    monkeypatch.setattr(settings, "gemini_api_key", "server-key")

    def ask_json(system, messages, schema, api_key=None):
        state["system"] = system
        assert "33.52" not in system  # 위치 좌표는 AI 에 보내지 않음 (거리만)
        return {"reply": "바다상점이 약 0.1km 거리예요.", "place_ids": ["102", "101"]}

    main.app.dependency_overrides[get_chat_ai] = lambda: ask_json
    try:
        body = post(client, "근처 소품샵", {"lat": 33.5245, "lng": 126.8560}).json()
    finally:
        main.app.dependency_overrides.pop(get_chat_ai, None)
    assert "[기준점] 내 위치" in state["system"]
    assert "|0.1km" in state["system"] and "101|귤빛소품" not in state["system"]  # 15km 밖은 안 보냄
    assert body["mode"] == "ai" and body["near"]["kind"] == "location"
    assert [(p["id"], p["distance_km"]) for p in body["places"]] == [("102", 0.1)]
