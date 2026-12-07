"""관리자 AI 도우미: 말로 시키면 가게 추가 · 고치기 · 숨기기 "변경안"을 만들고, 관리자가 고른 안만 적용합니다.

propose: 관리자의 말 → Gemini → 변경안 목록. DB 는 바꾸지 않습니다.
  - 가게를 찾는 일은 AI 가 아니라 여기서 합니다. AI 는 대상의 "이름"만 말하고, 이름으로 검색해 딱 한 곳일 때만 씁니다.
  - AI 가 지은 값은 admin_places 의 규칙(종류 4가지 · 지역 13곳)으로 거릅니다. 좌표는 AI 가 만들지 않습니다.
apply: 관리자가 고른 안을 하나씩 admin_places 의 함수로 반영합니다. 한 개가 실패해도 나머지는 계속합니다.
진짜 삭제는 없습니다(숨기기만).
"""

import logging
from collections.abc import Callable

from pydantic import ValidationError

from schemas import AiAction, AiFields, PlaceInput
from services import admin_places, place_audit
from services.gemini import GeminiError
from services.place_areas import PLACE_AREAS

logger = logging.getLogger(__name__)

MAX_ACTIONS = 10
ATTEMPTS = 2  # AI 에 묻는 최대 횟수
MAX_ITEMS = 30  # 가게당 물품 수
ALL_PLACES = 1000  # 일괄 정리가 한 번에 훑는 가게 수 (가게는 549곳)
ITEM_OPS = ("add_item", "edit_item")
CATEGORIES = ["소품샵", "기념품샵", "공방", "전시"]

ACTION_SCHEMA = {
    "type": "OBJECT",
    "properties": {
        "op": {"type": "STRING", "enum": ["create", "update", "hide", "show", "add_item", "edit_item", "cleanup"]},
        "place_name": {"type": "STRING", "nullable": True},  # update · hide · show: 지금 DB 에 있는 이름
        "summary": {"type": "STRING"},
        "name": {"type": "STRING", "nullable": True},
        "category": {"type": "STRING", "nullable": True},
        "area": {"type": "STRING", "nullable": True},
        "address": {"type": "STRING", "nullable": True},
        "kakao_category": {"type": "STRING", "nullable": True},
        "one_liner": {"type": "STRING", "nullable": True},
        "item_name": {"type": "STRING", "nullable": True},
        "item_price": {"type": "STRING", "nullable": True},
        "item_new_name": {"type": "STRING", "nullable": True},
        "audit": {"type": "STRING", "nullable": True, "enum": list(place_audit.AUDITS)},  # cleanup 일 때만
    },
    # 모든 칸을 꼭 적게 합니다(모르면 null). 안 그러면 모델이 칸을 빠뜨린 안을 내는 일이 있었습니다.
    "required": ["op", "summary", "place_name", "name", "category", "area", "address", "kakao_category", "one_liner", "item_name", "item_price", "item_new_name", "audit"],
}
REPLY_SCHEMA = {
    "type": "OBJECT",
    "properties": {"reply": {"type": "STRING"}, "actions": {"type": "ARRAY", "items": ACTION_SCHEMA}},
    "required": ["reply", "actions"],
}

SYSTEM = f"""너는 '제주 한 바퀴'(제주 소품샵 · 기념품샵 · 공방 · 전시 안내)의 관리자 도우미야. 관리자가 말로 시키면 가게 정보를 바꾸는 "변경안"을 만들어.
네가 만든 안은 바로 반영되지 않고, 관리자가 확인한 뒤 적용해.

op 의 뜻
- create: 새 가게 추가. name · category · area 는 꼭 채워. address · kakao_category · one_liner 는 관리자가 말한 것만.
- update: 있는 가게 고치기. place_name 에 지금 이름을, 바꿀 칸만 채우고 나머지는 null. (이름을 바꾸려면 place_name=옛 이름, name=새 이름)
- hide: 가게 숨기기(지우지 않음, 되돌릴 수 있음). place_name 만.
- show: 숨긴 가게 다시 보이기. place_name 만.
가게 하나를 새로 넣는 일은 **create 안 하나**로 끝내. 이름 · 종류 · 지역 · 주소 · 소개를 그 안 하나에 모두 채우고, 같은 가게에 update 를 덧붙이지 마.
예) "공방 '바람공방' 제주시 애월읍 애월로 1 추가, 도자기 체험" →
  {{"op":"create","summary":"공방 '바람공방' 추가","place_name":null,"name":"바람공방","category":"공방","area":"제주시 애월읍","address":"제주시 애월읍 애월로 1","kakao_category":null,"one_liner":"도자기 체험"}}
- add_item: 가게에 물품(파는 것 · 체험 · 입장권) 한 개 추가. place_name(가게 이름) · item_name(물품 이름) · item_price(관리자가 말한 가격 글자 그대로, 안 말했으면 null).
- edit_item: 있는 물품 고치기. place_name · item_name(지금 물품 이름) · 바꿀 것만 item_new_name(새 이름) · item_price(새 가격).
  물품이 여러 개면 물품마다 안을 하나씩 만들어. 물품 삭제는 없어.
- cleanup: 가게 전체를 훑는 일괄 정리. audit 에 점검 하나만 골라(나머지 칸은 null). 어떤 가게가 문제인지는 서버가 규칙으로 찾으니 네가 가게 이름을 만들지 마.
  duplicates=같은 이름 · 같은 지역 중복 가게 찾아 숨기기, area=주소와 지역이 다른 가게 고치기, category=카카오 업종과 종류가 다른 가게 고치기,
  missing=주소나 좌표가 빠진 가게 알려 주기. "다 정리해줘"처럼 넓게 말하면 점검마다 cleanup 안을 하나씩 만들어.
삭제는 할 수 없어. 삭제해 달라고 하면 hide 로 안내하고 reply 에 "지우지 않고 숨겨요"라고 알려.

규칙
- category 는 {", ".join(CATEGORIES)} 중 하나. 소품샵·기념품샵=사는 곳, 공방=만들기 체험, 전시=보는 곳.
- area 는 이 {len(PLACE_AREAS)}곳 중 하나: {", ".join(PLACE_AREAS)}. 주소를 보고 맞는 곳을 골라. 모르면 null 로 두고 reply 에 되물어.
- 관리자가 말하지 않은 것(주소 · 소개 · 종류 등)을 지어내지 마. 모르면 null.
- 좌표(위도 · 경도) · 사진 · 영업시간은 다루지 않아. 가격은 관리자가 말한 것만 item_price 에 넣고 짐작하지 마.
- 한 번에 최대 {MAX_ACTIONS}개. 무엇을 하라는지 모르겠으면 actions 를 비우고 reply 에 짧게 되물어.
- summary 는 안 하나를 설명하는 한국어 한 줄. reply 는 한국어 존댓말 1~3문장.
"""


class AiUnavailable(Exception):
    """AI 가 답하지 못함 (키 없음 · 오류 · 붐빔). 주소(router)가 503 으로 바꿉니다."""


class NotFound(Exception):
    """대상 가게가 없음 (apply)"""


def _clean(fields: AiFields | None) -> dict:
    """비어 있는(null · 빈 글자) 칸은 뺀 dict. 앞뒤 공백은 지웁니다."""
    if fields is None:
        return {}
    cleaned = {}
    for key, value in fields.model_dump().items():
        if isinstance(value, str) and value.strip():
            cleaned[key] = value.strip()
    return cleaned


def _build_input(changes: dict, current: dict | None = None, details: dict | None = None) -> PlaceInput:
    """현재 값(update)에 바꿀 칸을 덮어 PlaceInput 을 만듭니다. 모양이 틀리면 InvalidPlace."""
    base = {}
    if current is not None:
        base = {k: current.get(k) for k in ("name", "category", "area", "kakao_category", "address", "kakao_url", "lat", "lng")}
        base = {k: v for k, v in base.items() if v is not None}
        base["details"] = dict(current["details"]) if current.get("details") else None
    one_liner = changes.get("one_liner")
    for key, value in changes.items():
        if key != "one_liner" and not key.startswith("item_"):
            base[key] = value
    if one_liner:
        base["details"] = {**(base.get("details") or {}), "one_liner": one_liner}
    if details is not None:
        base["details"] = details
    try:
        return PlaceInput(**base)
    except ValidationError as error:
        missing = {str(e["loc"][0]) for e in error.errors() if e["type"] == "missing"}
        if missing:
            raise admin_places.InvalidPlace("꼭 필요한 칸이 비었어요: " + ", ".join(sorted(missing)))
        raise admin_places.InvalidPlace("종류는 소품샵 · 기념품샵 · 공방 · 전시 중에서, 칸마다 글자 수 안에서 넣어 주세요.")


def _with_items(current: dict, op: str, changes: dict) -> dict:
    """지금 가게의 details 에 물품 한 개를 더하거나 고친 새 details. 잘못이면 InvalidPlace.
    가격은 관리자가 말한 글자만 쓰고, details 의 다른 칸(소개 · 분위기 · 출처)은 그대로 둡니다."""
    details = dict(current.get("details") or {})
    items = [dict(item) for item in details.get("items") or []]
    name = changes.get("item_name")
    if not name:
        raise admin_places.InvalidPlace("어떤 물품인지 이름을 알려 주세요.")
    if op == "add_item":
        if len(items) >= MAX_ITEMS:
            raise admin_places.InvalidPlace(f"물품은 가게당 {MAX_ITEMS}개까지 넣을 수 있어요.")
        items.append({"name": name, "price": changes.get("item_price", "")})
    else:
        exact = [i for i, item in enumerate(items) if item["name"] == name]
        found = exact or [i for i, item in enumerate(items) if name in item["name"]]
        if not found:
            have = ", ".join(item["name"] for item in items[:8]) or "없음"
            raise admin_places.InvalidPlace(f"'{name}' 물품을 찾지 못했어요. (지금 물품: {have})")
        if len(found) > 1:
            raise admin_places.InvalidPlace(f"'{name}' 와 비슷한 물품이 여러 개예요. 더 정확한 이름을 알려 주세요.")
        if not changes.get("item_new_name") and not changes.get("item_price"):
            raise admin_places.InvalidPlace("바꿀 이름이나 가격을 알아듣지 못했어요.")
        item = items[found[0]]
        item["name"] = changes.get("item_new_name") or item["name"]
        if changes.get("item_price"):
            item["price"] = changes["item_price"]
    details["items"] = items
    return details


def _find(repo, name: str | None) -> tuple[dict | None, str | None]:
    """이름으로 가게 한 곳을 찾습니다(숨긴 가게 포함) → (가게, 문제). 딱 한 곳일 때만 가게를 돌려줍니다."""
    name = (name or "").strip()[:50]
    if not name:
        return None, "어떤 가게인지 이름을 알려 주세요."
    found, _ = repo.list_places(q=name, size=6, include_hidden=True)
    exact = [p for p in found if p["name"] == name]
    candidates = exact or found
    if len(candidates) == 1:
        return candidates[0], None
    if not candidates:
        return None, f"'{name}' 이름의 가게를 찾지 못했어요."
    names = ", ".join(f"{p['name']}({p['area']})" for p in candidates[:5])
    return None, f"'{name}' 와 비슷한 가게가 여러 곳이에요: {names}. 더 정확한 이름이나 지역을 알려 주세요."


def _one_action(repo, raw: dict) -> AiAction:
    op = raw.get("op")
    changes = _clean(AiFields(**{k: raw.get(k) for k in AiFields.model_fields}))
    summary = str(raw.get("summary") or "").strip()[:200]
    if op == "create":
        action = AiAction(op="create", place_name=changes.get("name"), summary=summary, fields=AiFields(**changes))
        try:
            data = _build_input(changes)
            fields = admin_places.validate(data)
        except admin_places.InvalidPlace as error:
            action.problem = str(error)
            return action
        same, _ = repo.list_places(q=fields["name"][:50], size=6, include_hidden=True)
        if any(p["name"] == fields["name"] for p in same):
            action.warning = "같은 이름의 가게가 이미 있어요. 그래도 추가할까요?"
        return action

    place, problem = _find(repo, raw.get("place_name"))
    action = AiAction(op=op, place_id=place["id"] if place else None, place_name=(place or {}).get("name") or raw.get("place_name"),
                      summary=summary, fields=AiFields(**changes) if op == "update" or op in ITEM_OPS else None, problem=problem)
    if place is None:
        return action
    if op in ITEM_OPS:
        try:
            details = _with_items(place, op, changes)
            admin_places.validate(_build_input({}, place, details))
        except admin_places.InvalidPlace as error:
            action.problem = str(error)
            return action
        if op == "add_item" and any(item["name"] == changes["item_name"] for item in (place.get("details") or {}).get("items", [])):
            action.warning = "같은 이름의 물품이 이미 있어요. 그래도 추가할까요? (이름이나 가격을 고치려면 '고치기'로)"
    elif op == "update":
        if not changes:
            action.problem = "바꿀 내용을 알아듣지 못했어요."
            return action
        try:
            admin_places.validate(_build_input(changes, place))
        except admin_places.InvalidPlace as error:
            action.problem = str(error)
    elif op == "hide" and place.get("hidden"):
        action.problem = "이미 숨겨져 있어요."
    elif op == "show" and not place.get("hidden"):
        action.problem = "이미 보이고 있어요."
    return action


def _cleanup(places: list[dict], audit) -> tuple[list[AiAction], str]:
    """일괄 정리 안 하나 → (안 목록, 한마디). 문제 가게는 서버 규칙(place_audit)이 찾고, 값은 여기서 한 번 더 검사합니다."""
    try:
        found = place_audit.run(str(audit), places)
    except ValueError:
        return [], "어떤 점검을 할지 알아듣지 못했어요."
    by_id = {p["id"]: p for p in places}
    for action in found["actions"]:
        if action.op == "update":
            try:
                admin_places.validate(_build_input(_clean(action.fields), by_id[action.place_id]))
            except admin_places.InvalidPlace as error:
                action.problem = str(error)
    return found["actions"], found["note"]


def propose(repo, message: str, ask_ai: Callable) -> dict:
    """관리자의 말 → {"reply", "actions"}. DB 는 바꾸지 않습니다. AI 가 못 답하면 AiUnavailable."""
    for attempt in range(ATTEMPTS):
        try:
            answer = ask_ai(SYSTEM, [{"role": "user", "text": message}], REPLY_SCHEMA)
            reply = str(answer.get("reply", "")).strip()
            raws = [a for a in (answer.get("actions") or []) if isinstance(a, dict)][:MAX_ACTIONS]
            break
        except (GeminiError, AttributeError, TypeError) as error:
            # Gemini 는 같은 말도 가끔 붐빔(503)으로 실패해서 한 번 더 묻습니다. 그래도 안 되면 AI 가 안 된다고 그대로 알립니다
            # (규칙으로 대신하지 않음). 이유는 서버 로그에만.
            logger.warning("관리자 AI 실패(%s번째): %s %s", attempt + 1, type(error).__name__, error)
            if attempt == ATTEMPTS - 1:
                raise AiUnavailable() from error
    actions, notes, places = [], [], None
    for raw in raws:
        if raw.get("op") == "cleanup":
            if places is None:
                places, _ = repo.list_places(size=ALL_PLACES, include_hidden=True)
            found, note = _cleanup(places, raw.get("audit"))
            actions += found
            notes.append(note)
            continue
        try:
            action = _one_action(repo, raw)
        except (ValidationError, TypeError, ValueError):
            continue  # 모양이 이상한 안은 버립니다
        # AI 가 같은 가게의 안을 칸 없이 한 번 더 내는 일이 있어(실제 Gemini 에서 봄), 이름도 없는 추가 안은 버립니다.
        if action.op == "create" and (action.fields is None or not action.fields.name):
            continue
        actions.append(action)
    if len(actions) > MAX_ACTIONS:
        notes.append(f"안은 한 번에 {MAX_ACTIONS}개까지만 보여 드려요. 적용한 뒤 같은 말을 다시 하면 다음 {MAX_ACTIONS}개가 나와요.")
        actions = actions[:MAX_ACTIONS]
    reply = " ".join([reply or "변경안을 만들었어요. 확인해 주세요."] + notes)
    return {"reply": reply, "actions": actions}


def _apply_one(repo, action) -> dict:
    changes = _clean(action.fields)
    if action.op == "create":
        place = admin_places.create_place(repo, _build_input(changes))
    else:
        if not action.place_id:
            raise admin_places.NotFound()
        current = repo.get_place(action.place_id, include_hidden=True)
        if current is None:
            raise admin_places.NotFound()
        if action.op in ITEM_OPS:
            details = _with_items(current, action.op, changes)
            place = admin_places.update_place(repo, action.place_id, _build_input({}, current, details))
        elif action.op == "update":
            if not changes:
                raise admin_places.InvalidPlace("바꿀 내용이 없어요.")
            place = admin_places.update_place(repo, action.place_id, _build_input(changes, current))
        else:
            place = admin_places.set_hidden(repo, action.place_id, action.op == "hide")
    return place


def apply(repo, actions) -> list[dict]:
    """관리자가 고른 안을 하나씩 반영합니다. 안마다 {"op", "place_id", "ok", "error", "place"}."""
    results = []
    for action in actions:
        try:
            place = _apply_one(repo, action)
            results.append({"op": action.op, "place_id": place["id"], "ok": True, "error": None, "place": place})
        except admin_places.InvalidPlace as error:
            results.append({"op": action.op, "place_id": action.place_id, "ok": False, "error": str(error), "place": None})
        except admin_places.NotFound:
            results.append({"op": action.op, "place_id": action.place_id, "ok": False, "error": "가게를 찾을 수 없어요.", "place": None})
    return results
