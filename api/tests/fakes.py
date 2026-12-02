"""테스트용 가짜 DB. repo.SupabaseRepo 와 같은 함수를 메모리 안에서 흉내 냅니다."""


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


def make_shop(shop_id: str, name: str, category: str, photo: bool = True) -> dict:
    """필드는 schemas.Shop 과 같습니다."""
    return {
        "id": shop_id,
        "name": name,
        "category": category,
        "area": "제주시",
        "mood": "바다",
        "one_liner": f"{name} 한 줄 소개",
        "atmosphere": f"{name} 분위기",
        "keywords": ["조용함"],
        "items": [{"name": "엽서", "price": "2천 원 안팎"}],
        "stay": "20분쯤",
        "tip": "",
        "photo": {"src": f"/shops/{shop_id}.jpg", "alt": name, "credit": "누군가", "license": "CC0", "source_url": "https://example.com"} if photo else None,
    }


SHOPS = [
    make_shop("shop-01", "귤빛 상점", "소품샵"),
    make_shop("shop-02", "작은 섬 그림방", "전시"),
    make_shop("shop-03", "나무결 공방", "공방", photo=False),
]


def make_place(place_id: str, name: str, category: str, area: str) -> dict:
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
    }


PLACES = [
    make_place("101", "귤빛소품", "소품샵", "제주시 애월읍"),
    make_place("102", "바다상점", "소품샵", "제주시 구좌읍"),
    make_place("103", "귤밭공방", "공방", "제주시 애월읍"),
    {
        **make_place("104", "작은미술관", "전시", "서귀포시 시내"),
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
        self.shops = [dict(shop) for shop in SHOPS]
        self.places = [dict(place) for place in PLACES]

    def list_spots(self, page=1, size=20):
        start = (page - 1) * size
        return self.spots[start : start + size], len(self.spots)

    def get_spot(self, spot_id):
        return next((s for s in self.spots if s["id"] == spot_id), None)

    def list_shops(self):
        return self.shops

    def get_shop(self, shop_id):
        return next((s for s in self.shops if s["id"] == shop_id), None)

    def list_places(self, category=None, area=None, q=None, page=1, size=50):
        found = [
            p for p in self.places
            if (not category or p["category"] == category)
            and (not area or p["area"] == area)
            and (not q or q in p["name"])
        ]
        found.sort(key=lambda p: (p["area"], p["name"]))
        start = (page - 1) * size
        return found[start : start + size], len(found)

    def get_place(self, place_id):
        return next((p for p in self.places if p["id"] == place_id), None)
