"""DB(Supabase)에 묻고 답을 받아 오는 곳. (저장소 패턴)

서버의 다른 파일은 DB 를 직접 만지지 않고 여기 있는 함수만 부릅니다.
=> DB 가 바뀌어도 이 파일만 고치면 되고, 테스트에서는 가짜(tests/fakes.py)로 바꿔 끼울 수 있습니다.

다른 파일이 기대하는 함수는 아래가 전부입니다. 가짜 DB 도 이 이름과 모양만 맞추면 됩니다.
  page_spots(limit, after_id) → (목록 최대 limit줄, 전체 개수). 커서 방식(id 순서)
  get_spot(spot_id) → 한 곳 또는 None
  page_places(category, area, q, limit, after) → (목록 최대 limit줄, 전체 개수). 커서 방식, after=[지역, 이름, id] 다음부터
  list_places(category, area, q, page, size, include_hidden=False) → (목록, 전체 개수). 숨긴 가게는 관리자만(include_hidden)
  get_place(place_id) → 실제 가게 한 곳 또는 None
  list_place_areas(category, q) → 조건에 맞는 가게들의 area 목록 (지역 지도용)
  get_consent(user_id, version) · upsert_consent(...) → 개인정보 동의 (user_consents)
  delete_user(user_id) → 계정 삭제 (딸린 기록은 cascade 로 함께)
  get_suspension(user_id) · list_suspensions() · suspend_user(user_id, reason) · unsuspend_user(user_id) → 사용자 이용 정지 (user_suspensions)
  list_auth_users() · get_auth_user(user_id) → 관리자 화면의 사용자 목록 (로그인 서비스에서 읽음)
  create_place(row) · update_place(place_id, fields) → 관리자의 가게 추가 · 고침 · 숨김(fields 에 hidden). 가게는 진짜로 지우지 않습니다
  upload_place_photo(path, data, content_type) → 공개 주소 · place_photo_path(src) → 버킷 경로 또는 None · remove_place_photo(path)
    → 관리자가 올린 가게 사진 파일 (Supabase Storage 버킷 place-photos)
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
    def page_spots(self, limit=21, after_id=None):
        """관광지를 id 순서로, after_id 다음부터 최대 limit 줄. → (목록, 전체 개수). 커서 방식이라 받는 사이 바뀌어도 겹치거나 빠지지 않습니다."""
        query = self.db.table("spots").select("*", count="exact")
        if after_id is not None:
            query = query.gt("id", after_id)
        result = query.order("id").limit(limit).execute()
        if after_id is None:
            return result.data, result.count or 0
        # 두 번째 묶음부터는 위 개수가 "after_id 이후"만 센 것이라, 전체 개수를 따로 셉니다.
        total = self.db.table("spots").select("id", count="exact", head=True).execute().count or 0
        return result.data, total

    def get_spot(self, spot_id: int):
        result = self.db.table("spots").select("*").eq("id", spot_id).limit(1).execute()
        return result.data[0] if result.data else None


    # ---------- 실제 가게 목록 (카카오맵) ----------
    PLACE_COLUMNS = "id,name,category,area,kakao_category,address,kakao_url,photo,details,lat,lng,hidden"

    def _places_query(self, columns, category, area, q, head=False, include_hidden=False):
        """분류 · 지역 · 이름 조건을 붙인 places 질의. 목록과 개수 세기에 함께 씁니다.
        숨긴 가게(hidden)는 관리자 화면(include_hidden=True)에서만 봅니다."""
        query = self.db.table("places").select(columns, count="exact", head=head)
        if not include_hidden:
            query = query.eq("hidden", False)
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

    @staticmethod
    def _quoted(value: str) -> str:
        """PostgREST 의 or(...) 안에서 글자 값을 안전하게 쓰려고 큰따옴표로 감쌉니다(값 안의 큰따옴표와 역슬래시는 역슬래시를 앞에 붙임). 이름에 쉼표 · 괄호가 있어도 안 깨집니다."""
        return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'

    def page_places(self, category=None, area=None, q=None, limit=51, after=None):
        """커서 방식: 지역 → 이름 → id 순서에서 after=[지역, 이름, id] **다음** 줄부터 최대 limit 줄. → (목록, 조건에 맞는 전체 개수)
        쪽 번호와 달리 "마지막으로 받은 줄 다음부터"라서, 받는 사이 가게가 숨겨지거나 추가돼도 겹치거나 빠지지 않습니다."""
        try:
            query = self._places_query(self.PLACE_COLUMNS, category, area, q)
            if after:
                a, n, i = (self._quoted(v) for v in after)
                query = query.or_(f"area.gt.{a},and(area.eq.{a},name.gt.{n}),and(area.eq.{a},name.eq.{n},id.gt.{i})")
            result = query.order("area").order("name").order("id").limit(limit).execute()
            if not after:
                return result.data, result.count or 0
            # 첫 묶음이 아니면 위 개수는 "커서 이후"만 센 것이라, 같은 조건의 전체 개수를 따로 셉니다.
            counted = self._places_query("id", category, area, q, head=True).execute()
            return result.data, counted.count or 0
        except APIError as error:
            # 검색어(또는 직접 만든 커서)가 SQL 명령처럼 생기면 Supabase 앞단 방화벽이 403 으로 막습니다. "찾은 것 없음"으로 돌려줍니다.
            if error.code == "403" and (q or after):
                return [], 0
            raise

    def list_places(self, category=None, area=None, q=None, page=1, size=50, include_hidden=False):
        """549곳이라 DB 에서 거르고 쪽을 나눕니다. 순서는 지역 → 이름. → (목록, 전체 개수)"""
        start = (page - 1) * size
        try:
            result = (
                self._places_query(self.PLACE_COLUMNS, category, area, q, include_hidden=include_hidden)
                .order("area").order("name").range(start, start + size - 1).execute()
            )
            return result.data, result.count or 0
        except APIError as error:
            # 마지막 쪽을 넘긴 쪽 번호면 DB 가 오류(PGRST103)를 냅니다. 오류 대신 빈 목록과 전체 개수를 돌려줍니다.
            if error.code == "PGRST103":
                counted = self._places_query("id", category, area, q, head=True, include_hidden=include_hidden).execute()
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

    def get_place(self, place_id: str, include_hidden: bool = False):
        """한 곳. 공개용은 숨긴 가게를 없는 것으로 칩니다. (관리자 AI 가 숨긴 가게도 읽을 때만 include_hidden=True)"""
        query = self.db.table("places").select(self.PLACE_COLUMNS).eq("id", place_id)
        if not include_hidden:
            query = query.eq("hidden", False)
        result = query.limit(1).execute()
        return result.data[0] if result.data else None

    # ---------- 관리자: 가게 추가 · 고침 · 숨김 (routers/admin.py → services/admin_places.py) ----------

    def create_place(self, row: dict):
        """새 가게 한 줄을 넣고, 들어간 줄을 돌려줍니다."""
        return self.db.table("places").insert(row).execute().data[0]

    def update_place(self, place_id: str, fields: dict):
        """보낸 칸만 고칩니다. 그 id 의 가게가 없으면 None."""
        result = self.db.table("places").update(fields).eq("id", place_id).execute()
        return result.data[0] if result.data else None

    # ---------- 관리자: 가게 사진 파일 (Supabase Storage 공개 버킷, routers/admin.py → services/admin_photos.py) ----------
    PHOTO_BUCKET = "place-photos"

    def upload_place_photo(self, path: str, data: bytes, content_type: str) -> str:
        """버킷에 파일을 올리고 공개 주소(https)를 돌려줍니다. 같은 이름은 덮지 않습니다(이름은 매번 새 번호)."""
        bucket = self.db.storage.from_(self.PHOTO_BUCKET)
        bucket.upload(path, data, {"content-type": content_type, "upsert": "false"})
        return bucket.get_public_url(path).rstrip("?")

    def place_photo_path(self, src: str):
        """photo.src 가 우리 버킷 파일이면 버킷 안 경로, 아니면(웹 파일 /place-photos/…) None."""
        marker = f"/storage/v1/object/public/{self.PHOTO_BUCKET}/"
        base = settings.supabase_url.rstrip("/")
        if src.startswith(base + marker):
            return src[len(base + marker):]
        return None

    def remove_place_photo(self, path: str) -> None:
        self.db.storage.from_(self.PHOTO_BUCKET).remove([path])

    # ---------- 관리자: 사용자 이용 정지 · 해제 (routers/admin.py → services/admin_users.py) ----------

    @staticmethod
    def _auth_user_row(user) -> dict:
        def iso(value):
            return value.isoformat() if hasattr(value, "isoformat") else (value or None)

        return {"id": str(user.id), "email": user.email, "created_at": iso(user.created_at), "last_sign_in_at": iso(user.last_sign_in_at)}

    def list_auth_users(self, max_users: int = 1000) -> list[dict]:
        """로그인 서비스(Supabase Auth)의 사용자 목록. 한 번에 200명씩, 최대 max_users 명까지 읽습니다."""
        rows, page = [], 1
        while len(rows) < max_users:
            batch = self.db.auth.admin.list_users(page=page, per_page=200)
            rows += [self._auth_user_row(u) for u in batch]
            if len(batch) < 200:
                break
            page += 1
        return rows

    def get_auth_user(self, user_id: str):
        """사용자 한 명. 없는 id 면 None."""
        try:
            response = self.db.auth.admin.get_user_by_id(user_id)
        except Exception:  # 없는 id · 잘못된 id 는 로그인 서비스가 오류로 알려 줍니다
            return None
        return self._auth_user_row(response.user) if response and response.user else None

    def get_suspension(self, user_id: str):
        """이 사람이 정지 상태면 그 줄(reason · suspended_at), 아니면 None. 로그인 확인 때마다 부릅니다."""
        result = self.db.table("user_suspensions").select("reason,suspended_at").eq("user_id", user_id).limit(1).execute()
        return result.data[0] if result.data else None

    def list_suspensions(self) -> dict:
        """정지된 모든 사용자 → {user_id: {reason, suspended_at}}"""
        result = self.db.table("user_suspensions").select("user_id,reason,suspended_at").execute()
        return {row["user_id"]: row for row in result.data}

    def suspend_user(self, user_id: str, reason: str) -> None:
        self.db.table("user_suspensions").upsert({"user_id": user_id, "reason": reason}, on_conflict="user_id").execute()

    def unsuspend_user(self, user_id: str) -> None:
        self.db.table("user_suspensions").delete().eq("user_id", user_id).execute()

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
