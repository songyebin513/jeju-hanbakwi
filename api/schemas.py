"""주고받는 자료의 모양. docs/api.md 와 같아야 합니다."""

from pydantic import BaseModel, Field


class Spot(BaseModel):
    id: int
    title: str
    category: str
    area: str
    address: str = ""
    lat: float | None = None
    lng: float | None = None
    image_url: str | None = None
    image_credit: str | None = None       # 사진 출처 표시 (저작자 · 라이선스)
    image_source_url: str | None = None   # 사진 원본 설명 쪽 주소
    overview: str = ""
    one_liner: str = ""
    theme_tags: list[str] = []
    indoor: bool = False


class SpotList(BaseModel):
    items: list[Spot]
    total: int
    page: int
    size: int


class Meta(BaseModel):
    themes: list[str]
    areas: list[str]
    categories: list[str]


# ---------- 소품샵 · 기념품샵 · 공방 · 책방 · 전시 ----------

class ShopItem(BaseModel):
    name: str
    price: str = ""  # 대강의 가격대 글자 (예: "1만~2만 원")


class ShopPhoto(BaseModel):
    src: str          # 웹의 public/ 아래 경로 (예: /shops/shop-01.jpg)
    alt: str = ""
    credit: str = ""  # 찍은 사람
    license: str = ""  # CC0 · 퍼블릭 도메인
    source_url: str = ""


class Shop(BaseModel):
    id: str
    name: str
    category: str
    area: str
    mood: str
    one_liner: str = ""
    atmosphere: str = ""
    keywords: list[str] = []
    items: list[ShopItem] = []
    stay: str = ""
    tip: str = ""
    photo: ShopPhoto | None = None


class ShopList(BaseModel):
    items: list[Shop]
    total: int


# ---------- 실제 가게 목록 (카카오맵) ----------

class PlaceSource(BaseModel):
    title: str
    url: str
    date: str = ""  # 출처 글의 날짜 (YYYY-MM, 모르면 "")


class PlaceDetails(BaseModel):
    """웹 자료를 직접 읽고 요약한 분위기 · 파는 것 · 가격. 모르는 칸은 비어 있습니다(지어내지 않음)."""
    one_liner: str = ""
    atmosphere: str = ""
    items: list[ShopItem] = []  # 가격은 출처에 나온 경우에만
    stay: str = ""
    tip: str = ""
    note: str = ""  # 출처가 오래됐거나 확인하지 못한 점
    checked_at: str = ""  # 우리가 자료를 모은 날 (YYYY-MM-DD)
    sources: list[PlaceSource] = []


class Place(BaseModel):
    id: str              # 카카오맵 장소 번호
    name: str
    category: str        # 소품샵 · 기념품샵 · 공방 · 전시
    area: str            # 읍·면 단위 (예: 제주시 애월읍, 제주시 시내)
    kakao_category: str = ""
    address: str = ""
    kakao_url: str = ""
    photo: ShopPhoto | None = None  # 라이선스를 확인한 공개 사진이 있는 곳만 (모양은 가게 사진과 같음)
    details: PlaceDetails | None = None  # 출처가 있는 요약이 있는 곳만


class PlaceList(BaseModel):
    items: list[Place]
    total: int
    page: int
    size: int


class User(BaseModel):
    """로그인한 사용자. Supabase 가 토큰을 확인해 준 값만 담습니다."""
    id: str
    email: str | None = None
