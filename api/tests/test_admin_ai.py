"""관리자 AI 도우미 (POST /admin/ai/propose · apply). AI 는 가짜로 끼우고, 약속을 지키는지 확인합니다.

핵심: 제안은 DB 를 바꾸지 않는다 / 가게는 AI 가 아니라 서버가 이름으로 찾는다 / AI 가 지은 값은 거른다 / 적용은 같은 확인을 거친다.
"""

import pytest

import main
from config import settings
from deps import get_chat_ai
from services.gemini import GeminiError


@pytest.fixture
def admin(logged_in, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", ["me@example.com"])


@pytest.fixture
def ai():
    """Gemini 대신 끼우는 가짜. state["answer"] 를 돌려주고, 받은 말을 기록합니다."""
    state = {"answer": {"reply": "알겠어요.", "actions": []}, "error": None, "calls": []}

    def ask_json(system, messages, schema, api_key=None):
        state["calls"].append({"system": system, "messages": messages, "key": api_key})
        if state["error"]:
            raise state["error"]
        return state["answer"]

    main.app.dependency_overrides[get_chat_ai] = lambda: ask_json
    yield state
    main.app.dependency_overrides.pop(get_chat_ai, None)


def propose(client, message="아무거나"):
    return client.post("/admin/ai/propose", json={"message": message})


CREATE = {"op": "create", "summary": "공방 추가", "name": "바람공방", "category": "공방", "area": "제주시 애월읍",
          "address": "제주 애월읍 1", "one_liner": "도자기 체험"}


def test_needs_login_and_admin(client, ai):
    assert propose(client).status_code == 401
    assert client.post("/admin/ai/apply", json={"actions": [{"op": "hide", "place_id": "101"}]}).status_code == 401


@pytest.mark.usefixtures("logged_in")
def test_non_admin_is_403_and_ai_is_not_called(client, repo, ai):
    assert propose(client).status_code == 403
    assert client.post("/admin/ai/apply", json={"actions": [{"op": "hide", "place_id": "101"}]}).status_code == 403
    assert ai["calls"] == [] and not repo.get_place("101", include_hidden=True)["hidden"]


@pytest.mark.usefixtures("admin")
def test_propose_never_changes_db(client, repo, ai):
    ai["answer"] = {"reply": "세 가지예요.", "actions": [
        CREATE,
        {"op": "update", "place_name": "귤빛소품", "summary": "주소 고침", "address": "새 주소"},
        {"op": "hide", "place_name": "바다상점", "summary": "숨김"},
    ]}
    before = [dict(p) for p in repo.places]
    body = propose(client, "여러 가지 해줘").json()
    assert [a["op"] for a in body["actions"]] == ["create", "update", "hide"]
    assert body["reply"] == "세 가지예요."
    assert repo.places == before  # 제안만으로는 아무것도 바뀌지 않음


@pytest.mark.usefixtures("admin")
def test_ai_gets_the_admins_words_with_server_key(client, ai):
    propose(client, "공방 추가해줘")
    call = ai["calls"][0]
    assert call["messages"] == [{"role": "user", "text": "공방 추가해줘"}] and call["key"] is None
    assert "제주시 애월읍" in call["system"] and "삭제는 할 수 없어" in call["system"]


@pytest.mark.usefixtures("admin")
def test_server_finds_place_by_name_not_the_ai(client, ai):
    ai["answer"] = {"reply": "", "actions": [{"op": "hide", "place_name": "작은미술관", "summary": "숨김", "place_id": "999"}]}
    action = propose(client).json()["actions"][0]
    assert action["place_id"] == "104" and action["problem"] is None  # AI 가 준 번호는 무시


@pytest.mark.usefixtures("admin")
def test_unknown_or_ambiguous_name_is_a_problem(client, ai):
    ai["answer"] = {"reply": "", "actions": [
        {"op": "hide", "place_name": "없는가게", "summary": "x"},
        {"op": "update", "place_name": "귤", "summary": "x", "address": "a"},   # 귤빛소품 · 귤밭공방 둘 다
        {"op": "hide", "summary": "이름 없음"},
    ]}
    actions = propose(client).json()["actions"]
    assert "찾지 못했어요" in actions[0]["problem"] and actions[0]["place_id"] is None
    assert "여러 곳" in actions[1]["problem"] and "귤빛소품" in actions[1]["problem"] and actions[1]["place_id"] is None
    assert actions[2]["problem"]


@pytest.mark.usefixtures("admin")
def test_exact_name_wins_over_partial_matches(client, repo, ai):
    repo.create_place({"id": "x1", "name": "귤빛소품 본점", "category": "소품샵", "area": "제주시 시내", "hidden": False})
    ai["answer"] = {"reply": "", "actions": [{"op": "hide", "place_name": "귤빛소품", "summary": "x"}]}
    assert propose(client).json()["actions"][0]["place_id"] == "101"


@pytest.mark.usefixtures("admin")
def test_ai_made_up_values_are_filtered(client, ai):
    ai["answer"] = {"reply": "", "actions": [
        {**CREATE, "area": "서울시 강남구"},                 # 지역이 13곳이 아님
        {**CREATE, "category": "카페"},                     # 종류가 4가지가 아님
        {"op": "create", "summary": "이름만", "name": "이름만"},   # 종류 · 지역이 비었음
    ]}
    actions = propose(client).json()["actions"]
    assert all(a["problem"] for a in actions)
    assert "13곳" in actions[0]["problem"] and "category" in actions[2]["problem"]


@pytest.mark.usefixtures("admin")
def test_create_has_no_coordinates_and_warns_about_same_name(client, ai):
    ai["answer"] = {"reply": "", "actions": [CREATE, {**CREATE, "name": "귤빛소품", "area": "제주시 애월읍"}]}
    first, second = propose(client).json()["actions"]
    assert first["problem"] is None and first["warning"] is None and "lat" not in first["fields"]
    assert second["problem"] is None and "이미 있어요" in second["warning"]


@pytest.mark.usefixtures("admin")
def test_hide_show_state_checks(client, repo, ai):
    repo.update_place("102", {"hidden": True})
    ai["answer"] = {"reply": "", "actions": [
        {"op": "hide", "place_name": "바다상점", "summary": "x"},      # 이미 숨김
        {"op": "show", "place_name": "바다상점", "summary": "x"},      # 숨긴 가게도 찾아야 함
        {"op": "show", "place_name": "귤빛소품", "summary": "x"},      # 이미 보임
    ]}
    a, b, c = propose(client).json()["actions"]
    assert "이미 숨겨져" in a["problem"] and b["problem"] is None and b["place_id"] == "102" and "이미 보이고" in c["problem"]


@pytest.mark.usefixtures("admin")
def test_update_with_nothing_to_change_is_a_problem(client, ai):
    ai["answer"] = {"reply": "", "actions": [{"op": "update", "place_name": "귤빛소품", "summary": "x"}]}
    assert "알아듣지 못했어요" in propose(client).json()["actions"][0]["problem"]


@pytest.mark.usefixtures("admin")
def test_at_most_ten_actions_and_junk_is_dropped(client, ai):
    ai["answer"] = {"reply": "", "actions": [{"op": "hide", "place_name": "귤빛소품", "summary": "x"}] * 15 + ["junk"]}
    assert len(propose(client).json()["actions"]) == 10
    ai["answer"] = {"reply": "", "actions": [{"op": "삭제", "summary": "x"}, {"op": "hide", "place_name": "귤빛소품", "summary": "ok"}]}
    assert [a["summary"] for a in propose(client).json()["actions"]] == ["ok"]


@pytest.mark.usefixtures("admin")
def test_ai_failure_is_503_not_a_silent_fallback(client, ai):
    ai["error"] = GeminiError("HTTPStatusError 503", 503)
    response = propose(client)
    assert response.status_code == 503 and "AI" in response.json()["detail"]
    assert len(ai["calls"]) == 2  # 한 번 더 물어 보고 그래도 안 되면 알림
    ai["error"], ai["answer"] = None, "이상한 답"
    assert propose(client).status_code == 503


@pytest.mark.usefixtures("admin")
def test_propose_body_is_limited(client, ai):
    assert client.post("/admin/ai/propose", json={"message": ""}).status_code == 422
    assert client.post("/admin/ai/propose", json={"message": "가" * 501}).status_code == 422


# ---------- 적용 ----------

def apply(client, *actions):
    return client.post("/admin/ai/apply", json={"actions": list(actions)})


@pytest.mark.usefixtures("admin")
def test_apply_create_update_hide_show(client, repo):
    body = apply(
        client,
        {"op": "create", "fields": {"name": " 바람공방 ", "category": "공방", "area": "제주시 애월읍", "one_liner": "도자기 체험"}},
        {"op": "update", "place_id": "101", "fields": {"address": "새 주소", "one_liner": "새 소개"}},
        {"op": "hide", "place_id": "102"},
    ).json()
    assert [r["ok"] for r in body["results"]] == [True, True, True]
    created = next(p for p in repo.places if p["name"] == "바람공방")
    assert created["id"].startswith("manual-") and created["details"]["one_liner"] == "도자기 체험" and created["lat"] is None
    old = repo.get_place("101")
    assert old["address"] == "새 주소" and old["details"]["one_liner"] == "새 소개" and old["name"] == "귤빛소품"
    assert old["lat"] == 33.4640  # 안 바꾼 칸(좌표)은 그대로
    assert repo.get_place("102") is None and repo.get_place("102", include_hidden=True)["hidden"]
    assert apply(client, {"op": "show", "place_id": "102"}).json()["results"][0]["ok"]
    assert repo.get_place("102") is not None


@pytest.mark.usefixtures("admin")
def test_apply_keeps_going_after_one_fails(client, repo):
    body = apply(
        client,
        {"op": "update", "place_id": "nope", "fields": {"address": "x"}},
        {"op": "create", "fields": {"name": "a", "category": "공방", "area": "서울"}},
        {"op": "create", "fields": {"name": "정상공방", "category": "공방", "area": "제주시 애월읍"}},
        {"op": "hide", "place_id": None},
    ).json()
    assert [r["ok"] for r in body["results"]] == [False, False, True, False]
    assert "찾을 수 없" in body["results"][0]["error"] and "13곳" in body["results"][1]["error"]
    assert any(p["name"] == "정상공방" for p in repo.places) and not any(p["name"] == "a" for p in repo.places)


@pytest.mark.usefixtures("admin")
def test_apply_rechecks_values_and_cannot_set_coordinates(client, repo):
    response = apply(client, {"op": "update", "place_id": "101", "fields": {"category": "카페"}})
    assert not response.json()["results"][0]["ok"] and repo.get_place("101")["category"] == "소품샵"
    # 좌표 같은 칸은 요청 모양에 없어서 무시됩니다
    apply(client, {"op": "update", "place_id": "101", "fields": {"address": "z", "lat": 0, "lng": 0}})
    assert repo.get_place("101")["lat"] == 33.4640


@pytest.mark.usefixtures("admin")
def test_apply_body_is_limited(client):
    assert client.post("/admin/ai/apply", json={"actions": []}).status_code == 422
    one = {"op": "hide", "place_id": "101"}
    assert client.post("/admin/ai/apply", json={"actions": [one] * 11}).status_code == 422
    assert client.post("/admin/ai/apply", json={"actions": [{"op": "delete", "place_id": "101"}]}).status_code == 422


@pytest.mark.usefixtures("admin")
def test_nameless_create_from_ai_is_dropped(client, ai):
    ai["answer"] = {"reply": "", "actions": [
        {"op": "create", "summary": "칸 없는 안"},      # AI 가 칸을 빠뜨린 안
        CREATE,
    ]}
    actions = propose(client).json()["actions"]
    assert [a["summary"] for a in actions] == ["공방 추가"]


@pytest.mark.usefixtures("admin")
def test_one_flaky_ai_failure_is_retried(client, ai):
    ai["answer"] = {"reply": "", "actions": [{"op": "hide", "place_name": "귤빛소품", "summary": "숨김"}]}
    results = [GeminiError("HTTPStatusError 503", 503), ai["answer"]]

    def flaky(system, messages, schema, api_key=None):
        outcome = results.pop(0)
        if isinstance(outcome, Exception):
            raise outcome
        return outcome

    main.app.dependency_overrides[get_chat_ai] = lambda: flaky
    response = propose(client)
    assert response.status_code == 200 and response.json()["actions"][0]["place_id"] == "101"


# ---------- 물품(details.items) 추가 · 수정 ----------

def item_action(op, place_name="작은미술관", **kw):
    return {"op": op, "place_name": place_name, "summary": "물품", **kw}


@pytest.mark.usefixtures("admin")
def test_propose_add_and_edit_item_never_changes_db(client, repo, ai):
    ai["answer"] = {"reply": "", "actions": [
        item_action("add_item", item_name="도록", item_price="1만 원"),
        item_action("edit_item", item_name="입장권", item_new_name="입장권 (어른)", item_price="3천 원"),
    ]}
    before = [dict(p) for p in repo.places]
    add, edit = propose(client).json()["actions"]
    assert add["op"] == "add_item" and add["place_id"] == "104" and add["problem"] is None and add["fields"]["item_price"] == "1만 원"
    assert edit["problem"] is None and edit["fields"]["item_new_name"] == "입장권 (어른)"  # '입장권 (성인)' 을 부분 이름으로 찾음
    assert repo.places == before


@pytest.mark.usefixtures("admin")
def test_item_problems_and_warning(client, ai):
    ai["answer"] = {"reply": "", "actions": [
        item_action("add_item"),                                                   # 물품 이름 없음
        item_action("edit_item", item_name="없는물품", item_price="1원"),           # 그 물품이 없음
        item_action("edit_item", item_name="입장권"),                              # 바꿀 내용 없음
        item_action("add_item", item_name="입장권 (성인)", item_price="1원"),       # 이미 있는 이름 → 경고
        item_action("add_item", place_name="없는가게", item_name="컵"),             # 가게 없음
    ]}
    a, b, c, d, e = propose(client).json()["actions"]
    assert "이름" in a["problem"] and "찾지 못했어요" in b["problem"] and "입장권 (성인)" in b["problem"]
    assert "알아듣지 못했어요" in c["problem"]
    assert d["problem"] is None and "이미 있어요" in d["warning"]
    assert "찾지 못했어요" in e["problem"]


@pytest.mark.usefixtures("admin")
def test_apply_add_and_edit_item_keeps_the_rest_of_details(client, repo):
    body = apply(
        client,
        {"op": "add_item", "place_id": "104", "fields": {"item_name": "도록", "item_price": "1만 원"}},
        {"op": "edit_item", "place_id": "104", "fields": {"item_name": "입장권", "item_price": "3천 원"}},
        {"op": "add_item", "place_id": "101", "fields": {"item_name": "귤 컵"}},       # details 가 없던 가게
    ).json()
    assert [r["ok"] for r in body["results"]] == [True, True, True]
    details = repo.get_place("104")["details"]
    assert details["items"] == [{"name": "입장권 (성인)", "price": "3천 원"}, {"name": "도록", "price": "1만 원"}]
    assert details["one_liner"] == "작은 미술관" and details["sources"][0]["url"] == "https://example.com/a"  # 다른 칸은 그대로
    assert repo.get_place("101")["details"]["items"] == [{"name": "귤 컵", "price": ""}]  # 가격은 말한 것만


@pytest.mark.usefixtures("admin")
def test_apply_item_errors_and_limit(client, repo):
    assert not apply(client, {"op": "edit_item", "place_id": "104", "fields": {"item_name": "없음", "item_price": "1원"}}).json()["results"][0]["ok"]
    repo.update_place("102", {"details": {"items": [{"name": f"물품{i}", "price": ""} for i in range(30)]}})
    full = apply(client, {"op": "add_item", "place_id": "102", "fields": {"item_name": "하나 더"}}).json()["results"][0]
    assert not full["ok"] and "30개" in full["error"] and len(repo.get_place("102")["details"]["items"]) == 30
    assert not apply(client, {"op": "add_item", "place_id": None, "fields": {"item_name": "컵"}}).json()["results"][0]["ok"]


@pytest.mark.usefixtures("admin")
def test_item_ops_work_on_hidden_places_and_edit_rename(client, repo):
    repo.update_place("104", {"hidden": True})
    assert apply(client, {"op": "edit_item", "place_id": "104", "fields": {"item_name": "입장권 (성인)", "item_new_name": "어른 입장권"}}).json()["results"][0]["ok"]
    assert repo.get_place("104", include_hidden=True)["details"]["items"][0] == {"name": "어른 입장권", "price": "2천 원 (2026년)"}


# ---------- 일괄 정리 (cleanup: 점검은 AI 가 고르고, 문제 가게는 서버 규칙이 찾는다) ----------

def cleanup(audit):
    return {"op": "cleanup", "summary": "정리", "audit": audit}


def add_place(repo, place_id, name, category="소품샵", area="제주시 시내", **extra):
    row = {"id": place_id, "name": name, "category": category, "area": area, "kakao_category": "인테리어장식판매",
           "address": f"제주특별자치도 {area} 어딘가 1", "hidden": False, "lat": 33.5, "lng": 126.5, **extra}
    return repo.create_place(row)


@pytest.mark.usefixtures("admin")
def test_cleanup_duplicates_keeps_the_richer_one_and_only_proposes(client, repo, ai):
    add_place(repo, "manual-dup1", " 귤빛 소품 ", area="제주시 애월읍")   # 101 '귤빛소품' 과 이름(공백 무시)·지역이 같음
    add_place(repo, "dup2", "귤빛소품", area="서귀포시 시내")              # 다른 지역의 같은 이름은 중복이 아님
    ai["answer"] = {"reply": "찾아볼게요.", "actions": [cleanup("duplicates")]}
    before = [dict(p) for p in repo.places]
    body = propose(client, "중복 정리해줘").json()
    assert [(a["op"], a["place_id"]) for a in body["actions"]] == [("hide", "manual-dup1")]   # 101(카카오 번호)을 남김
    assert body["actions"][0]["warning"] and "1곳" in body["reply"]
    assert repo.places == before


@pytest.mark.usefixtures("admin")
def test_cleanup_area_and_category_use_the_build_rules(client, repo, ai):
    add_place(repo, "wrong-area", "한림 소품", area="제주시 시내", address="제주특별자치도 제주시 한림읍 협재로 1")
    add_place(repo, "wrong-cat", "도자기 가게", category="소품샵", kakao_category="도자기")
    add_place(repo, "manual-x", "직접 추가", category="전시", kakao_category="")       # 업종이 빈 가게는 건너뜀
    ai["answer"] = {"reply": "", "actions": [cleanup("area"), cleanup("category")]}
    actions = propose(client).json()["actions"]
    by_place = {a["place_id"]: a for a in actions}
    assert by_place["wrong-area"]["fields"]["area"] == "제주시 한림읍" and by_place["wrong-area"]["op"] == "update"
    assert by_place["wrong-cat"]["fields"]["category"] == "공방"
    assert "manual-x" not in by_place
    assert all(a["problem"] is None for a in actions)


@pytest.mark.usefixtures("admin")
def test_cleanup_missing_is_report_only(client, repo, ai):
    add_place(repo, "no-addr", "주소없는집", address="", lat=None, lng=None)
    ai["answer"] = {"reply": "", "actions": [cleanup("missing")]}
    body = propose(client).json()
    assert body["actions"] == [] and "주소없는집" in body["reply"]


@pytest.mark.usefixtures("admin")
def test_cleanup_nothing_found_and_unknown_audit(client, ai):
    ai["answer"] = {"reply": "", "actions": [cleanup("duplicates"), cleanup("엉뚱한점검")]}
    body = propose(client).json()
    assert body["actions"] == [] and "깔끔해요" in body["reply"] and "알아듣지 못했어요" in body["reply"]


@pytest.mark.usefixtures("admin")
def test_cleanup_is_capped_at_ten_and_hidden_places_are_ignored(client, repo, ai):
    for i in range(14):
        add_place(repo, f"c{i}", f"종류틀림{i}", category="공방", kakao_category="인테리어장식판매")
    add_place(repo, "hid", "숨김 속 중복", hidden=True)
    add_place(repo, "hid2", "숨김 속 중복", hidden=True)
    ai["answer"] = {"reply": "", "actions": [cleanup("category"), cleanup("duplicates")]}
    body = propose(client).json()
    assert len(body["actions"]) == 10 and "10개까지만" in body["reply"]
    assert not any(a["place_id"] in ("hid", "hid2") for a in body["actions"])


@pytest.mark.usefixtures("admin")
def test_cleanup_actions_apply_through_the_normal_path(client, repo, ai):
    add_place(repo, "wrong-area", "한림 소품", area="제주시 시내", address="제주특별자치도 제주시 한림읍 협재로 1")
    add_place(repo, "manual-dup1", "귤빛소품", area="제주시 애월읍")
    ai["answer"] = {"reply": "", "actions": [cleanup("area"), cleanup("duplicates")]}
    actions = propose(client).json()["actions"]
    body = apply(client, *[{"op": a["op"], "place_id": a["place_id"], "fields": a["fields"]} for a in actions]).json()
    assert all(r["ok"] for r in body["results"])
    assert repo.get_place("wrong-area")["area"] == "제주시 한림읍" and repo.get_place("manual-dup1") is None   # 중복은 숨김
    ai["answer"] = {"reply": "", "actions": [cleanup("area"), cleanup("duplicates")]}
    assert propose(client).json()["actions"] == []   # 정리한 뒤 다시 시키면 더 없음
