"""repo.list_places 가 DB 쪽 오류를 어떻게 다루는지. (진짜 Supabase 대신 흉내 낸 질의 묶음을 씁니다)

가짜 DB(fakes.py)는 repo 를 통째로 바꾸므로 이 오류 처리를 거치지 않습니다. 그래서 여기서 따로 확인합니다.
"""

import pytest
from postgrest.exceptions import APIError

from repo import SupabaseRepo


class StubQuery:
    """table().select().eq().ilike().order().range() 처럼 이어 부르는 질의를 흉내 냅니다.
    execute() 를 부를 때마다 outcomes 에서 하나씩 꺼내, 예외면 던지고 아니면 돌려줍니다."""

    def __init__(self, outcomes):
        self.outcomes = list(outcomes)

    def __getattr__(self, name):  # table, select, eq, ilike, order, range …
        return lambda *args, **kwargs: self

    def execute(self):
        outcome = self.outcomes.pop(0)
        if isinstance(outcome, Exception):
            raise outcome
        return outcome


class Result:
    def __init__(self, data=None, count=None):
        self.data, self.count = data or [], count


def firewall_block():
    # Supabase 앞단(Cloudflare)이 막으면 postgrest 라이브러리는 code "403" 으로 만듭니다(배포 로그에서 확인한 모양).
    return APIError({"message": "Forbidden", "code": "403", "hint": None, "details": "<!DOCTYPE html>…"})


def test_firewall_block_on_search_word_is_empty_list():
    repo = SupabaseRepo(StubQuery([firewall_block()]))
    assert repo.list_places(q="'; drop table places; --") == ([], 0)


def test_firewall_block_without_search_word_is_still_an_error():
    """검색어가 없는데 403 이면 키·설정 문제일 수 있으니 숨기지 않습니다."""
    repo = SupabaseRepo(StubQuery([firewall_block()]))
    with pytest.raises(APIError):
        repo.list_places()


def test_page_past_end_returns_total():
    past_end = APIError({"message": "Requested range not satisfiable", "code": "PGRST103", "hint": None, "details": ""})
    repo = SupabaseRepo(StubQuery([past_end, Result(count=549)]))
    assert repo.list_places(page=12) == ([], 549)


def test_other_db_errors_are_not_hidden():
    other = APIError({"message": "relation does not exist", "code": "42P01", "hint": None, "details": ""})
    repo = SupabaseRepo(StubQuery([other]))
    with pytest.raises(APIError):
        repo.list_places(q="귤")
