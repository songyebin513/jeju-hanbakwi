"""테스트용 가짜 DB. repo.SupabaseRepo 와 같은 함수를 메모리 안에서 흉내 냅니다."""

from datetime import datetime, timezone

from services.consent import CONSENT_VERSION


def make_spot(spot_id: int, title: str, category: str, area: str, theme_tags: list[str], indoor: bool) -> dict:
    """필드는 schemas.Spot 과 같습니다."""
    return {
        "id": spot_id,
        "title": title,
        "category": category,
        "area": area,
        "address": f"제주특별자치도 {title}",
        "lat": 33.4,
        "lng": 126.5,
        "image_url": None,
        "image_credit": None,
        "image_source_url": None,
        "overview": f"{title} 소개 글입니다.",
        "one_liner": f"{title} 한 줄 소개입니다.",
        "theme_tags": theme_tags,
        "indoor": indoor,
    }


# 테스트 안에 직접 적은 관광지 12건
SPOTS = [
    make_spot(1, "성산일출봉", "관광지", "동부", ["바다", "오름", "사진"], False),
    make_spot(2, "만장굴", "관광지", "동부", [], True),
    make_spot(3, "협재해수욕장", "관광지", "서부", ["바다", "아이와"], False),
    make_spot(4, "천지연폭포", "관광지", "서귀포시", ["숲", "폭포"], False),
    make_spot(5, "오설록 티뮤지엄", "문화시설", "서부", ["박물관", "카페"], True),
    make_spot(6, "아쿠아플라넷 제주", "문화시설", "동부", ["아이와"], True),
    make_spot(7, "국립제주박물관", "문화시설", "제주시", ["박물관", "체험", "역사", "아이와"], True),
    make_spot(8, "사려니숲길", "관광지", "동부", ["숲"], False),
    make_spot(9, "새별오름", "관광지", "서부", ["오름"], False),
    make_spot(10, "카멜리아힐", "관광지", "서부", ["사진"], False),
    make_spot(11, "동문재래시장", "쇼핑", "제주시", ["시장"], False),
    make_spot(12, "흑돼지거리", "음식점", "제주시", [], False),
]


def make_place(place_id: str, name: str, category: str, area: str, lat: float | None = None,
               lng: float | None = None) -> dict:
    """필드는 schemas.Place 와 같습니다."""
    return {
        "id": place_id,
        "name": name,
        "category": category,
        "area": area,
        "kakao_category": "인테리어장식판매",
        "address": f"제주특별자치도 {area} 어딘가 1",
        "kakao_url": f"https://place.map.kakao.com/{place_id}",
        "photo": None,
        "details": None,
        "lat": lat,
        "lng": lng,
        "hidden": False,
    }


# 좌표는 api/data/landmarks.json 의 관광지 가까이에 둡니다: 101·103 → 한담해안산책로(0.2km · 1.8km),
# 102 → 세화해수욕장(0.5km), 104 → 이중섭거리(0.1km)
PLACES = [
    make_place("101", "귤빛소품", "소품샵", "제주시 애월읍", 33.4640, 126.3115),
    make_place("102", "바다상점", "소품샵", "제주시 구좌읍", 33.5250, 126.8550),
    make_place("103", "귤밭공방", "공방", "제주시 애월읍", 33.4700, 126.3270),
    {
        **make_place("104", "작은미술관", "전시", "서귀포시 시내", 33.2460, 126.5650),
        "photo": {"src": "/place-photos/104.jpg", "alt": "미술관 건물", "credit": "누군가", "license": "CC BY-SA 4.0", "source_url": "https://commons.wikimedia.org/wiki/File:x.jpg"},
        "details": {
            "one_liner": "작은 미술관", "atmosphere": "조용합니다.", "items": [{"name": "입장권 (성인)", "price": "2천 원 (2026년)"}],
            "stay": "", "tip": "", "note": "", "checked_at": "2026-12-01",
            "sources": [{"title": "관광정보", "url": "https://example.com/a", "date": "2026-11"}],
        },
    },
]


class FakeRepo:
    def __init__(self):
        self.spots = [dict(spot) for spot in SPOTS]
        self.places = [dict(place) for place in PLACES]
        self.photo_files = {}  # 사진 파일 저장소 흉내: {경로: (바이트, 형식)}
        self.chat_usage = []  # {"user_id", "free", "created_at"(ISO, UTC)}
        self.deleted_users = []
        # 로그인 서비스의 사용자 흉내와 이용 정지 기록 {user_id: {reason, suspended_at}}
        self.auth_users = [
            {"id": "user-1", "email": "me@example.com", "created_at": "2026-11-01T00:00:00+00:00", "last_sign_in_at": None},
            {"id": "user-2", "email": "kim@example.com", "created_at": "2026-11-02T00:00:00+00:00", "last_sign_in_at": None},
            {"id": "user-3", "email": "Lee@Example.com", "created_at": "2026-11-03T00:00:00+00:00", "last_sign_in_at": None},
        ]
        self.suspensions = {}
        # 동의 기록. 챗봇 테스트가 번거롭지 않게 user-1 은 현재 버전에 이미 동의한 상태로 시작합니다.
        self.consents = {("user-1", CONSENT_VERSION): {"privacy": True, "marketing": False, "agreed_at": "2026-12-04T00:00:00+00:00"}}

    def page_spots(self, limit=21, after_id=None):
        rows = sorted((s for s in self.spots if after_id is None or s["id"] > after_id), key=lambda s: s["id"])
        return rows[:limit], len(self.spots)

    def get_spot(self, spot_id):
        return next((s for s in self.spots if s["id"] == spot_id), None)

    def list_places(self, category=None, area=None, q=None, page=1, size=50, include_hidden=False):
        found = [
            p for p in self.places
            if (include_hidden or not p.get("hidden"))
            and (not category or p["category"] == category)
            and (not area or p["area"] == area)
            and (not q or q in p["name"])
        ]
        found.sort(key=lambda p: (p["area"], p["name"]))
        start = (page - 1) * size
        return found[start : start + size], len(found)

    def page_places(self, category=None, area=None, q=None, limit=51, after=None):
        """진짜 repo.page_places 처럼: 지역 → 이름 → id 순서에서 after 다음 줄부터 limit 줄, 전체 개수는 조건에 맞는 모두."""
        found = [
            p for p in self.places
            if not p.get("hidden")
            and (not category or p["category"] == category)
            and (not area or p["area"] == area)
            and (not q or q in p["name"])
        ]
        found.sort(key=lambda p: (p["area"], p["name"], p["id"]))
        rest = [p for p in found if not after or (p["area"], p["name"], p["id"]) > tuple(after)]
        return rest[:limit], len(found)

    def list_place_areas(self, category=None, q=None):
        found, _ = self.list_places(category=category, q=q, page=1, size=10_000)
        return [p["area"] for p in found]

    def get_place(self, place_id, include_hidden=False):
        # 진짜 repo.get_place 처럼 숨긴 가게는 돌려주지 않습니다. (테스트가 숨긴 가게를 읽을 때만 include_hidden=True)
        return next((p for p in self.places if p["id"] == place_id and (include_hidden or not p.get("hidden"))), None)

    def create_place(self, row):
        place = {"kakao_category": "", "address": "", "kakao_url": "", "photo": None, "details": None, "lat": None, "lng": None, **row}
        self.places.append(place)
        return place

    PHOTO_BASE = "https://test.supabase.co/storage/v1/object/public/place-photos/"

    def upload_place_photo(self, path, data, content_type):
        self.photo_files[path] = (data, content_type)
        return self.PHOTO_BASE + path

    def place_photo_path(self, src):
        return src[len(self.PHOTO_BASE):] if src.startswith(self.PHOTO_BASE) else None

    def remove_place_photo(self, path):
        self.photo_files.pop(path, None)

    def update_place(self, place_id, fields):
        place = self.get_place(place_id, include_hidden=True)
        if place is None:
            return None
        place.update({k: v for k, v in fields.items() if k != "updated_at"})
        return place

    def list_auth_users(self, max_users=1000):
        return [dict(u) for u in self.auth_users]

    def get_auth_user(self, user_id):
        return next((dict(u) for u in self.auth_users if u["id"] == user_id), None)

    def get_suspension(self, user_id):
        return self.suspensions.get(user_id)

    def list_suspensions(self):
        return {uid: {"user_id": uid, **row} for uid, row in self.suspensions.items()}

    def suspend_user(self, user_id, reason):
        self.suspensions[user_id] = {"reason": reason, "suspended_at": "2026-12-07T00:00:00+00:00"}

    def unsuspend_user(self, user_id):
        self.suspensions.pop(user_id, None)

    def count_chat_usage(self, user_id, since=None, free_only=False):
        return sum(
            1 for row in self.chat_usage
            if row["user_id"] == user_id
            and (not free_only or row["free"])
            and (not since or row["created_at"] >= since)
        )

    def add_chat_usage(self, user_id, free):
        now = datetime.now(timezone.utc).isoformat()
        self.chat_usage.append({"user_id": user_id, "free": free, "created_at": now})

    def delete_user(self, user_id):
        """사용자와 딸린 기록을 지웁니다(진짜 DB 의 cascade 를 흉내)."""
        if getattr(self, "fail_delete", False):
            raise RuntimeError("delete failed")
        self.deleted_users.append(user_id)
        self.chat_usage = [r for r in self.chat_usage if r["user_id"] != user_id]
        self.consents = {k: v for k, v in self.consents.items() if k[0] != user_id}

    def get_consent(self, user_id, version):
        return self.consents.get((user_id, version))

    def upsert_consent(self, user_id, version, marketing, agreed_at):
        self.consents[(user_id, version)] = {"privacy": True, "marketing": marketing, "agreed_at": agreed_at}
