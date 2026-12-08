"""주고받는 자료의 모양. docs/api.md 와 같아야 합니다."""

from typing import Literal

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
    """GET /spots — 커서 방식. next_cursor 가 null 이면 마지막입니다."""
    items: list[Spot]
    total: int
    next_cursor: str | None = None
    size: int


class Meta(BaseModel):
    themes: list[str]
    areas: list[str]
    categories: list[str]


# ---------- 실제 가게 목록 (카카오맵) ----------

class PlaceItem(BaseModel):
    name: str
    price: str = ""  # 대강의 가격 글자 (출처에 나온 경우에만, 예: "1만 5천 원 (2026년 기준)")


class PlacePhoto(BaseModel):
    """자유 이용 라이선스를 확인한 공개 사진 (docs/photo-credits.md)"""
    src: str          # 웹의 public/ 아래 경로 (예: /place-photos/8229205.jpg)
    alt: str = ""
    credit: str = ""  # 찍은 사람
    license: str = ""  # CC BY-SA 4.0 등
    source_url: str = ""


class PlaceSource(BaseModel):
    title: str
    url: str
    date: str = ""  # 출처 글의 날짜 (YYYY-MM, 모르면 "")


class PlaceDetails(BaseModel):
    """웹 자료를 직접 읽고 요약한 분위기 · 파는 것 · 가격. 모르는 칸은 비어 있습니다(지어내지 않음)."""
    one_liner: str = ""
    atmosphere: str = ""
    items: list[PlaceItem] = []  # 가격은 출처에 나온 경우에만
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
    photo: PlacePhoto | None = None  # 라이선스를 확인한 공개 사진이 있는 곳만
    details: PlaceDetails | None = None  # 출처가 있는 요약이 있는 곳만
    lat: float | None = None  # 위도 (브이월드 지오코더, 없으면 근처 추천에서 빠짐)
    lng: float | None = None  # 경도


class AdminPlace(Place):
    """관리자 화면용: 공개 Place 에 hidden(숨김 여부)을 더한 모양. 공개 주소의 응답에는 hidden 이 없습니다."""
    hidden: bool = False


class AdminPlaceList(BaseModel):
    items: list[AdminPlace]
    total: int
    page: int
    size: int


class AdminUser(BaseModel):
    """관리자 화면의 사용자 한 명. 정지 여부와 사유를 함께 보여 줍니다."""
    id: str
    email: str | None = None
    created_at: str | None = None
    last_sign_in_at: str | None = None
    suspended: bool = False
    suspended_at: str | None = None
    reason: str = ""


class AdminUserList(BaseModel):
    items: list[AdminUser]
    total: int
    page: int
    size: int


class SuspensionRequest(BaseModel):
    """PUT /admin/users/{id}/suspension — 이용 정지(true) · 해제(false). reason 은 정지할 때만 씁니다."""
    suspended: bool
    reason: str = Field("", max_length=200)


class PlaceInput(BaseModel):
    """관리자가 가게를 추가 · 고칠 때 보내는 칸 (POST · PUT /admin/places). id · photo 는 받지 않습니다.
    category 는 4가지, area 는 services/place_areas.PLACE_AREAS 13가지만 허용합니다(서비스에서 확인)."""
    name: str = Field(min_length=1, max_length=100)
    category: Literal["소품샵", "기념품샵", "공방", "전시"]
    area: str = Field(min_length=1, max_length=30)
    kakao_category: str = Field("", max_length=100)
    address: str = Field("", max_length=200)
    kakao_url: str = Field("", max_length=300)
    lat: float | None = Field(None, ge=-90, le=90)
    lng: float | None = Field(None, ge=-180, le=180)
    details: PlaceDetails | None = None


class HiddenRequest(BaseModel):
    """PUT /admin/places/{id}/hidden — 숨기기(true) · 다시 보이기(false)"""
    hidden: bool


class PhotoUpload(BaseModel):
    """PUT /admin/places/{id}/photo — 관리자가 올리는 가게 사진 (가게 제공 · 직접 촬영만).
    파일은 base64 로 받습니다. 왜: 여러 부분 양식(multipart)을 받으려면 새 라이브러리가 필요해서, JSON 하나로 끝냅니다.
    3MB 파일의 base64 는 약 4MB 라 상한을 넉넉히 4.2MB 로 둡니다(실제 3MB 확인은 서비스에서)."""
    image_base64: str = Field(min_length=1, max_length=4_200_000)
    content_type: Literal["image/jpeg", "image/png", "image/webp"]
    alt: str = Field(min_length=1, max_length=100)
    credit: str = Field(min_length=1, max_length=50)
    source: Literal["owner", "self"]
    permission: bool


class NearbyPlace(Place):
    distance_km: float | None = None  # 기준점에서 직선 거리 (기준점이 없으면 None)


class NearbyList(BaseModel):
    """GET /places/nearby: 가까운 순 가게와 반경 안 전체 수"""
    items: list[NearbyPlace]
    total: int


class AreaCount(BaseModel):
    area: str
    count: int


class AreaCountList(BaseModel):
    """지역 지도: 13개 지역의 가게 수(0곳 포함)와 합계"""
    items: list[AreaCount]
    total: int


class PlaceList(BaseModel):
    """GET /places — 커서 방식. next_cursor 가 null 이면 마지막이고, 값이 있으면 그 값을 cursor 로 보내 이어 받습니다."""
    items: list[Place]
    total: int
    next_cursor: str | None = None
    size: int



# ---------- 가게 추천 챗봇 (POST /chat) ----------

class ChatMessage(BaseModel):
    role: Literal["user", "model"]  # user: 방문객, model: 챗봇
    text: str = Field(min_length=1, max_length=500)


class ChatLocation(BaseModel):
    """방문객이 "내 위치 쓰기"를 켰을 때의 지금 위치. 저장 · 기록하지 않습니다."""
    lat: float = Field(ge=-90, le=90)
    lng: float = Field(ge=-180, le=180)


class ChatRequest(BaseModel):
    """대화 전체. 서버는 대화를 저장하지 않아 화면이 매번 모두 보냅니다."""
    messages: list[ChatMessage] = Field(min_length=1, max_length=20)
    location: ChatLocation | None = None


class ChatNear(BaseModel):
    """거리를 잰 기준점"""
    name: str  # 관광지 이름 또는 "내 위치"
    kind: Literal["landmark", "location"]


class ChatReply(BaseModel):
    mode: Literal["ai", "rule"]  # rule: AI 키가 없거나 AI 가 실패해 낱말 맞추기로 고름
    reply: str
    near: ChatNear | None = None  # 기준점이 있으면 places 에 distance_km 가 붙음
    places: list[NearbyPlace] = []  # DB 에 있는 가게만, 최대 5곳
    free_left: int = 0  # 서버 키로 쓸 수 있는 남은 무료 횟수


class ChatQuota(BaseModel):
    """챗봇 무료 횟수 (GET /chat/quota)"""
    free_limit: int
    free_left: int


class User(BaseModel):
    """로그인한 사용자. Supabase 가 토큰을 확인해 준 값만 담습니다."""
    id: str
    email: str | None = None


class Consent(BaseModel):
    """개인정보 동의 상태 (GET · PUT /me/consent)"""
    version: str                    # 서버가 지금 요구하는 문서 버전
    agreed: bool                    # 이 버전의 필수 동의를 했는가
    marketing: bool = False         # 선택 동의(소식 안내 수신)
    agreed_at: str | None = None    # 처음 동의한 시각 (ISO)


class ConsentRequest(BaseModel):
    """PUT /me/consent. 필수 동의에 체크했을 때만 보냅니다. 사용자 ID 는 받지 않습니다."""
    version: str = Field(min_length=1, max_length=20)
    marketing: bool = False


# ---------- 관리자 AI 도우미 (POST /admin/ai/propose · apply) ----------

AiOp = Literal["create", "update", "hide", "show", "add_item", "edit_item"]


class AiFields(BaseModel):
    """AI 가 채우는(또는 바꾸는) 칸. 모두 선택. 좌표 · 사진 · 주소록 번호는 AI 가 만들지 않습니다. (update 는 바꿀 칸만)"""
    name: str | None = Field(None, max_length=100)
    category: str | None = Field(None, max_length=20)   # 4가지가 아니면 서비스가 거릅니다
    area: str | None = Field(None, max_length=30)       # 13곳이 아니면 서비스가 거릅니다
    address: str | None = Field(None, max_length=200)
    kakao_category: str | None = Field(None, max_length=100)
    one_liner: str | None = Field(None, max_length=200)  # details.one_liner 로 들어갑니다
    # 물품(details.items) 한 개를 더하거나 고칠 때 (add_item · edit_item)
    item_name: str | None = Field(None, max_length=100)
    item_price: str | None = Field(None, max_length=100)
    item_new_name: str | None = Field(None, max_length=100)  # edit_item 에서 이름을 바꿀 때


class AiProposeRequest(BaseModel):
    message: str = Field(min_length=1, max_length=500)


class AiAction(BaseModel):
    op: AiOp
    place_id: str | None = None
    place_name: str | None = None
    summary: str = ""
    fields: AiFields | None = None
    problem: str | None = None   # 있으면 적용할 수 없음
    warning: str | None = None   # 적용은 되지만 확인이 필요함


class AiProposal(BaseModel):
    reply: str
    actions: list[AiAction]


class AiApplyAction(BaseModel):
    op: AiOp
    place_id: str | None = Field(None, max_length=60)
    fields: AiFields | None = None


class AiApplyRequest(BaseModel):
    actions: list[AiApplyAction] = Field(min_length=1, max_length=10)


class AiApplyResult(BaseModel):
    op: str
    place_id: str | None = None
    ok: bool
    error: str | None = None
    place: AdminPlace | None = None


class AiApplyResponse(BaseModel):
    results: list[AiApplyResult]
