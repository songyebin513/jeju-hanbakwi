import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/area_counts_controller.dart';
import 'package:jeju_hanbakwi/controllers/load_status.dart';
import 'package:jeju_hanbakwi/models/place.dart';

import '../support.dart';

void main() {
  test('follow: 종류 · 검색어가 바뀔 때만 다시 세고, 지역별 수 · 가장 큰 수를 준다', () async {
    final api = FakeApi(
      areaCounts: const [
        AreaCount(area: '제주시 애월읍', count: 81),
        AreaCount(area: '제주시 우도면', count: 6),
      ],
    );
    final c = AreaCountsController(api: api);
    c.follow(category: '전체', q: '');
    await pumpEventQueue();
    c.follow(category: '전체', q: ''); // 같은 조건 → 다시 부르지 않음
    await pumpEventQueue();
    expect(api.areaCalls, hasLength(1));
    expect(c.status, LoadStatus.ready);
    expect(c.countOf('제주시 애월읍'), 81);
    expect(c.countOf('서귀포시 표선면'), 0);
    expect(c.maxCount, 81);

    c.follow(category: '공방', q: '귤');
    await pumpEventQueue();
    expect(api.areaCalls.last, (category: '공방', q: '귤'));
  });

  test('서버가 꺼져 있으면 오류 상태, 다시 시도하면 받아 온다', () async {
    final api = FakeApi(failAreas: true, areaCounts: const [AreaCount(area: '제주시 시내', count: 3)]);
    final c = AreaCountsController(api: api);
    c.follow(category: '전체', q: '');
    await pumpEventQueue();
    expect(c.status, LoadStatus.error);
    expect(c.error, contains('서버에 연결할 수 없어요'));

    api.failAreas = false;
    await c.reload();
    expect(c.status, LoadStatus.ready);
    expect(c.countOf('제주시 시내'), 3);
  });
}
