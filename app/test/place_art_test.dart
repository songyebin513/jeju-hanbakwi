import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/widgets/place_art.dart';

void main() {
  // 네 종류와 모르는 종류 모두 오류 없이 그려지는지 (모르는 종류는 소품샵 그림으로)
  for (final category in ['소품샵', '기념품샵', '공방', '전시', '모르는 종류']) {
    testWidgets('젤리 그림: $category 를 오류 없이 그리고, 화면 읽기에서는 건너뛴다', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(child: PlaceArt(category: category, size: 160)),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(PlaceArt)), const Size(160, 160));
      expect(find.byType(ExcludeSemantics), findsWidgets);
    });
  }

  test('같은 종류면 다시 그리지 않고, 종류가 바뀌면 다시 그린다', () {
    final painter = PlaceArtPainter('공방');
    expect(painter.shouldRepaint(PlaceArtPainter('공방')), isFalse);
    expect(painter.shouldRepaint(PlaceArtPainter('전시')), isTrue);
  });
}
