"""소품샵 주소와 임시 데이터. docs/api.md 의 약속을 지키는지 확인합니다."""

import re
from pathlib import Path

ROOT = Path(__file__).parent.parent.parent
SHOP_FIELDS = {"id", "name", "category", "area", "mood", "one_liner", "atmosphere", "keywords", "items", "stay", "tip", "photo"}


def test_shops_list(client):
    body = client.get("/shops").json()
    assert body["total"] == 3
    assert [s["id"] for s in body["items"]] == ["shop-01", "shop-02", "shop-03"]
    first = body["items"][0]
    assert set(first) == SHOP_FIELDS
    assert first["items"] == [{"name": "엽서", "price": "2천 원 안팎"}]
    assert set(first["photo"]) == {"src", "alt", "credit", "license", "source_url"}


def test_shop_without_photo_is_null(client):
    assert client.get("/shops/shop-03").json()["photo"] is None


def test_shop_detail_and_404(client):
    assert client.get("/shops/shop-02").json()["category"] == "전시"
    missing = client.get("/shops/shop-99")
    assert missing.status_code == 404
    assert "detail" in missing.json()


def test_seed_has_20_shops_with_photo_files():
    """seed_shops.sql 의 가게 20곳이 겹치지 않고, 사진 파일이 웹에 실제로 있어야 합니다."""
    sql = (ROOT / "supabase" / "seed_shops.sql").read_text(encoding="utf-8")
    ids = re.findall(r"^  \('(shop-\d+)'", sql, flags=re.M)
    assert len(ids) == 20 and len(set(ids)) == 20
    for src in re.findall(r'"src": "(/shops/[^"]+)"', sql):
        assert (ROOT / "web" / "public" / src.lstrip("/")).exists(), src
