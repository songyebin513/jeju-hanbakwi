import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/area_map.dart';
import 'package:jeju_hanbakwi/places.dart';

void main() {
  test('areaSpots: 지역 칩("전체 지역" 제외)과 같은 13곳, 같은 순서', () {
    expect([for (final s in areaSpots) s.area], placeAreas.sublist(1));
  });

  test('areaSpots: 모든 자리가 지도 칸 안 (0~1)', () {
    for (final s in areaSpots) {
      final at = spotFraction(s.lat, s.lng);
      expect(at.left, inExclusiveRange(0, 1));
      expect(at.top, inExclusiveRange(0, 1));
    }
  });

  test('북쪽(제주시)은 위, 남쪽(서귀포시)은 아래, 서쪽(한경)은 왼쪽, 동쪽(성산)은 오른쪽', () {
    ({double left, double top}) at(String area) {
      final s = areaSpots.firstWhere((s) => s.area == area);
      return spotFraction(s.lat, s.lng);
    }

    expect(at('제주시 시내').top, lessThan(at('서귀포시 시내').top));
    expect(at('제주시 한경면').left, lessThan(at('서귀포시 성산읍').left));
  });

  test('bubbleSize: 0곳은 가장 작게, 가장 많은 곳은 가장 크게, 그 사이는 넓이 비례 (웹과 같은 값)', () {
    expect(bubbleSize(0, 100), 14);
    expect(bubbleSize(100, 100), 46);
    expect(bubbleSize(25, 100), 30);
    expect(bubbleSize(5, 0), 14);
  });

  test('지역 자리 · 짧은 이름이 웹(web/src/lib/areaMap.ts)과 똑같다', () {
    final web = File('../web/src/lib/areaMap.ts').readAsStringSync();
    final pattern = RegExp(r'\{ area: "([^"]+)", short: "([^"]+)", lat: ([\d.]+), lng: ([\d.]+)(?:, island: true)? \}');
    final fromWeb = [
      for (final m in pattern.allMatches(web)) '${m[1]}|${m[2]}|${double.parse(m[3]!)}|${double.parse(m[4]!)}',
    ];
    expect(fromWeb, [for (final s in areaSpots) '${s.area}|${s.short}|${s.lat}|${s.lng}']);
  });
}
