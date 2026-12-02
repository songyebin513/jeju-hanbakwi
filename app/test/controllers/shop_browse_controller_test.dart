import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/shop_browse_controller.dart';

import '../support.dart';

void main() {
  final shops = [
    shopOf(id: 'a', category: '소품샵', mood: '귤빛'),
    shopOf(id: 'b', category: '공방', mood: '바다'),
    shopOf(id: 'c', category: '공방', mood: '오름'),
  ];

  test('불러오면 ready, 종류별 개수와 목록이 생긴다', () async {
    final c = ShopBrowseController(api: FakeApi(shops: shops));
    expect(c.status, LoadStatus.loading);
    await c.load();
    expect(c.status, LoadStatus.ready);
    expect(c.items.length, 3);
    expect(c.counts['공방'], 2);
  });

  test('서버가 꺼져 있으면 error 와 문구, 다시 시도하면 ready', () async {
    final api = FakeApi(shops: shops, failShops: true);
    final c = ShopBrowseController(api: api);
    await c.load();
    expect(c.status, LoadStatus.error);
    expect(c.error, contains('서버에 연결할 수 없어요'));

    api.failShops = false;
    await c.load();
    expect(c.status, LoadStatus.ready);
  });

  test('종류 · 분위기를 고르면 목록이 줄고, reset 하면 처음으로', () async {
    final c = ShopBrowseController(api: FakeApi(shops: shops));
    await c.load();
    c.setCategory('공방');
    c.toggleMood('바다');
    expect(c.items.map((s) => s.id), ['b']);

    c.reset();
    expect(c.category, '전체');
    expect(c.moods, isEmpty);
    expect(c.items.length, 3);
  });

  test('화면이 닫힌 뒤 응답이 와도 오류가 나지 않는다', () async {
    final c = ShopBrowseController(api: FakeApi(shops: shops));
    final loading = c.load();
    c.dispose();
    await loading;
  });
}
