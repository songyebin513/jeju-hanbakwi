"""소품샵 · 기념품샵 · 공방 · 책방 · 전시 주소: 목록, 상세. 누구나 볼 수 있습니다.

종류 · 지역 · 분위기 · 검색어로 거르는 일은 화면이 합니다(가게가 20곳 정도로 적어서).
가게가 많아지면 여기에 Query 조건을 더하고 repo.list_shops 에서 거르세요.
"""

from fastapi import APIRouter, Depends, HTTPException

from repo import get_repo
from schemas import Shop, ShopList

router = APIRouter(tags=["소품샵"])


@router.get("/shops", response_model=ShopList)
def list_shops(repo=Depends(get_repo)):
    items = repo.list_shops()
    return {"items": items, "total": len(items)}


@router.get("/shops/{shop_id}", response_model=Shop)
def get_shop(shop_id: str, repo=Depends(get_repo)):
    shop = repo.get_shop(shop_id)
    if shop is None:
        raise HTTPException(status_code=404, detail="가게를 찾을 수 없습니다.")
    return shop
