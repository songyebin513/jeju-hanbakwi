import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/places_controller.dart';
import 'package:jeju_hanbakwi/controllers/load_status.dart';
import 'package:jeju_hanbakwi/models/place.dart';

import '../support.dart';

List<Place> manyPlaces(int n) => [for (var i = 1; i <= n; i++) placeOf('$i')];

PlacePage pageOf(String id, String name) => PlacePage(items: [placeOf(id, name)], total: 1, nextCursor: null, size: 30);

void main() {
  test('첫 쪽을 받고 "더 보기" 로 이어 붙인다', () async {
    final c = PlacesController(api: FakeApi(places: manyPlaces(45)));
    await c.reload();
    expect(c.status, LoadStatus.ready);
    expect(c.items.length, 30);
    expect(c.total, 45);
    expect(c.hasMore, isTrue);

    await c.loadMore();
    expect(c.items.length, 45);
    expect(c.hasMore, isFalse);
  });

  test('조건을 바꾸면 첫 쪽부터 그 조건으로 다시 받는다', () async {
    final api = FakeApi(places: manyPlaces(45));
    final c = PlacesController(api: api);
    await c.reload();
    await c.loadMore();
    await c.setCategory('공방');
    expect(api.placeCalls.last, (category: '공방', area: '전체 지역', q: '', cursor: null)); // 조건이 바뀌면 cursor 를 버리고 처음부터
    expect(c.items.length, 30);
  });

  test('"더 보기" 가 실패하면 목록은 두고 moreError 만 채운다', () async {
    final api = FakeApi(places: manyPlaces(45));
    final c = PlacesController(api: api);
    await c.reload();
    api.failPlaces = true;
    await c.loadMore();
    expect(c.items.length, 30);
    expect(c.moreError, contains('서버에 연결할 수 없어요'));
    expect(c.loadingMore, isFalse);
  });

  test('서버가 꺼져 있으면 error, reset 은 조건을 비우고 다시 받는다', () async {
    final api = FakeApi(places: manyPlaces(3), failPlaces: true);
    final c = PlacesController(api: api);
    await c.reload();
    expect(c.status, LoadStatus.error);

    api.failPlaces = false;
    await c.setArea('제주시 애월읍');
    await c.reset();
    expect(c.area, '전체 지역');
    expect(c.status, LoadStatus.ready);
    expect(api.placeCalls.last.area, '전체 지역');
  });

  test('늦게 온 옛 조건의 응답은 버린다 (A → B 를 누르고 B 가 먼저 와도 B 가 남는다)', () async {
    final api = FakeApi()..gated = true;
    final c = PlacesController(api: api);
    final a = c.setCategory('공방');
    final b = c.setCategory('전시');
    api.pending[1].complete(pageOf('b', 'B결과'));
    await b;
    api.pending[0].complete(pageOf('a', 'A결과'));
    await a;
    expect(c.items.single.name, 'B결과');
  });

  test('"더 보기" 도중 조건이 바뀌면 옛 조건의 다음 쪽은 섞이지 않는다', () async {
    final api = FakeApi(places: manyPlaces(45));
    final c = PlacesController(api: api);
    await c.reload();
    api.gated = true;
    final more = c.loadMore();
    final changed = c.setCategory('전시');
    api.pending[1].complete(pageOf('new', '새 조건'));
    await changed;
    api.pending[0].complete(PlacePage(items: manyPlaces(45).sublist(30), total: 45, nextCursor: null, size: 30));
    await more;
    expect(c.items.map((p) => p.name), ['새 조건']);
    expect(c.loadingMore, isFalse);
  });

  test('처음 요청은 cursor 없이, "더 보기" 는 받은 cursor 와 같은 조건으로 보낸다', () async {
    final api = FakeApi(places: manyPlaces(45));
    final c = PlacesController(api: api);
    await c.setCategory('공방');
    expect(api.placeCalls.last.cursor, isNull);
    await c.loadMore();
    expect(api.placeCalls.last, (category: '공방', area: '전체 지역', q: '', cursor: '30'));
  });

  test('"더 보기" 를 빠르게 두 번 눌러도 요청은 한 번이고 같은 묶음이 두 번 붙지 않는다', () async {
    final api = FakeApi(places: manyPlaces(100));
    final c = PlacesController(api: api);
    await c.reload();
    final before = api.placeCalls.length;
    final first = c.loadMore();
    final second = c.loadMore(); // 첫 요청이 끝나기 전에 또 누름
    await Future.wait([first, second]);
    expect(api.placeCalls.length, before + 1);
    expect(c.items.length, 60);
    expect(c.items.map((p) => p.id).toSet().length, 60);
  });

  test('끝까지 따라가면 전체가 겹침 · 빠짐 없이 오고 next_cursor 가 null 이라 더 보기가 사라진다', () async {
    final c = PlacesController(api: FakeApi(places: manyPlaces(70)));
    await c.reload();
    var guard = 0;
    while (c.hasMore && guard++ < 10) {
      await c.loadMore();
    }
    expect(c.items.length, 70);
    expect(c.items.map((p) => p.id).toSet().length, 70);
    expect(c.total, 70);
    expect(c.hasMore, isFalse);
    await c.loadMore(); // 더 없을 때 눌러도 아무 일 없음
    expect(c.items.length, 70);
  });

  test('검색어는 입력이 멈추고 기다린 뒤 한 번만 보낸다', () async {
    final api = FakeApi(places: manyPlaces(3));
    final c = PlacesController(api: api, searchDelay: const Duration(milliseconds: 50));
    await c.reload();
    c.setQuery('귤');
    c.setQuery('귤빛'); // 기다리는 사이 또 치면 앞의 것은 보내지 않습니다
    expect(c.q, '귤빛');
    expect(api.placeCalls.length, 1); // 아직 첫 불러오기만
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(api.placeCalls.length, 2);
    expect(api.placeCalls.last.q, '귤빛');
    c.dispose();
  });
}
