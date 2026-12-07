"""DB(Supabase)에 묻고 답을 받아 오는 곳. (저장소 패턴)

서버의 다른 파일은 DB 를 직접 만지지 않고 여기 있는 함수만 부릅니다.
=> DB 가 바뀌어도 이 파일만 고치면 되고, 테스트에서는 가짜(tests/fakes.py)로 바꿔 끼울 수 있습니다.

다른 파일이 기대하는 함수는 아래가 전부입니다. 가짜 DB 도 이 이름과 모양만 맞추면 됩니다.
  list_spots(page, size) → (목록, 전체 개수)
  get_spot(spot_id) → 한 곳 또는 None
  list_places(category, area, q, page, size) → (목록, 전체 개수)
  get_place(place_id) → 실제 가게 한 곳 또는 None
  list_place_areas(category, q) → 조건에 맞는 가게들의 area 목록 (지역 지도용)
  get_consent(user_id, version) · upsert_consent(...) → 개인정보 동의 (user_consents)
  delete_user(user_id) → 계정 삭제 (딸린 기록은 cascade 로 함께)
  create_place(row) · update_place(place_id, fields) · delete_place(place_id) → 관리자의 가게 추가 · 고침 · 삭제
"""

from functools import lru_cache

from postgrest.exceptions import APIError
from supabase import Client, create_client

from config import settings


@lru_cache
def get_client() -> Client:
    """Supabase 연결은 한 번만 만들어 계속 씁니다."""
    if not settings.supabase_url or not settings.supabase_service_role_key:
        raise RuntimeError("api/.env 에 SUPABASE_URL 과 SUPABASE_SERVICE_ROLE_KEY 를 넣어 주세요.")
    return create_client(settings.supabase_url, settings.supabase_service_role_key)


class SupabaseRepo:
    def __init__(self, client: Client):
        self.db = client

    # ---------- 관광지 ----------
    def list_spots(self, page=1, size=20):
        """관광지를 id 순서로 쪽을 나눠 돌려줍니다. → (목록, 전체 개수)"""
        query = self.db.table("spots").select("*", count="exact")
        start = (page - 1) * size
        result = query.order("id").range(start, start + size - 1).execute()
        return result.data, result.count or 0

    def get_spot(self, spot_id: int):
        result = self.db.table("spots").select("*").eq("id", spot_id).limit(1).execute()
        return result.data[0] if result.data else None


    # ---------- 실제 가게 목록 (카카오맵) ----------
    PLACE_COLUMNS = "id,name,category,area,kakao_category,address,kakao_url,photo,details,lat,lng"

    def _places_query(self, columns, category, area, q, head=False):
        """분류 · 지역 · 이름 조건을 붙인 places 질의. 목록과 개수 세기에 함께 씁니다."""
        query = self.db.table("places").select(columns, count="exact", head=head)
        if category:
            query = query.eq("category", category)
        if area:
            query = query.eq("area", area)
        if q:
            # % 와 _ 는 ilike 에서 "아무 글자" 뜻이라, 사용자가 친 글자 그대로 찾도록 뺍니다.
            word = q.replace("%", "").replace("_", "").strip()
            if word:
                query = query.ilike("name", f"%{word}%")
        return query

    def list_places(self, category=None, area=None, q=None, page=1, size=50):
        """549곳이라 DB 에서 거르고 쪽을 나눕니다. 순서는 지역 → 이름. → (목록, 전체 개수)"""
        start = (page - 1) * size
        try:
            result = (
                self._places_query(self.PLACE_COLUMNS, category, area, q)
                .order("area").order("name").range(start, start + size - 1).execute()
            )
            return result.data, result.count or 0
        except APIError as error:
            # 마지막 쪽을 넘긴 쪽 번호면 DB 가 오류(PGRST103)를 냅니다. 오류 대신 빈 목록과 전체 개수를 돌려줍니다.
            if error.code == "PGRST103":
                counted = self._places_query("id", category, area, q, head=True).execute()
                return [], counted.count or 0
            # 검색어가 SQL 명령처럼 생기면(예: "'; drop table …") Supabase 앞단 방화벽이 DB 에 닿기 전에 403 으로 막습니다.
            # DB 는 안전하고, 그런 이름의 가게도 없으니 "찾은 것 없음"으로 돌려줍니다.
            if error.code == "403" and q:
                return [], 0
            raise

    def list_place_areas(self, category=None, q=None) -> list[str]:
        """지역 지도용: 조건(종류 · 이름)에 맞는 가게의 area 만 모두(최대 549개) 가져옵니다. 세기는 services/place_areas."""
        try:
            result = self._places_query("area", category, None, q).execute()
        except APIError as error:
            # 검색어가 SQL 명령처럼 생기면 Supabase 앞단 방화벽이 403 으로 막습니다(list_places 와 같은 처리).
            if error.code == "403" and q:
                return []
            raise
        return [row["area"] for row in result.data]

    def get_place(self, place_id: str):
        result = self.db.table("places").select(self.PLACE_COLUMNS).eq("id", place_id).limit(1).execute()
        return result.data[0] if result.data else None

    # ---------- 관리자: 가게 추가 · 고침 · 삭제 (routers/admin.py → services/admin_places.py) ----------

    def create_place(self, row: dict):
        """새 가게 한 줄을 넣고, 들어간 줄을 돌려줍니다."""
        return self.db.table("places").insert(row).execute().data[0]

    def update_place(self, place_id: str, fields: dict):
        """보낸 칸만 고칩니다. 그 id 의 가게가 없으면 None."""
        result = self.db.table("places").update(fields).eq("id", place_id).execute()
        return result.data[0] if result.data else None

    def delete_place(self, place_id: str) -> bool:
        """지웠으면 True, 그런 가게가 없었으면 False."""
        return bool(self.db.table("places").delete().eq("id", place_id).execute().data)

    # ---------- 챗봇 사용 기록 (chat_usage). 항상 user_id 조건을 붙입니다 ----------

    def count_chat_usage(self, user_id: str, since: str | None = None, free_only: bool = False) -> int:
        """이 사람의 사용 횟수. since: 이 시각(ISO) 이후만, free_only: 무료(서버 키)로 쓴 번만."""
        query = self.db.table("chat_usage").select("id", count="exact", head=True).eq("user_id", user_id)
        if free_only:
            query = query.eq("free", True)
        if since:
            query = query.gte("created_at", since)
        return query.execute().count or 0

    def add_chat_usage(self, user_id: str, free: bool) -> None:
        self.db.table("chat_usage").insert({"user_id": user_id, "free": free}).execute()

    # ---------- 개인정보 동의 (user_consents). 항상 user_id 조건을 붙입니다 ----------

    def get_consent(self, user_id: str, version: str):
        result = (
            self.db.table("user_consents").select("privacy,marketing,agreed_at")
            .eq("user_id", user_id).eq("version", version).limit(1).execute()
        )
        return result.data[0] if result.data else None

    def upsert_consent(self, user_id: str, version: str, marketing: bool, agreed_at: str) -> None:
        self.db.table("user_consents").upsert(
            {"user_id": user_id, "version": version, "privacy": True, "marketing": marketing, "agreed_at": agreed_at},
            on_conflict="user_id,version",
        ).execute()

    # ---------- 계정 삭제 ----------

    def delete_user(self, user_id: str) -> None:
        """로그인 서비스(Supabase Auth)에서 사용자를 지웁니다.
        chat_usage · user_consents · favorites · trips 는 auth.users 를 on delete cascade 로 참조해 함께 지워집니다."""
        self.db.auth.admin.delete_user(user_id)


def get_repo() -> SupabaseRepo:
    return SupabaseRepo(get_client())
