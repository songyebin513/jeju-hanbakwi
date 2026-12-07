import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';

/// 가게 시트 머리에 넣는 "투명한 비눗방울 유리" 종류별 그림. 웹의 components/place/PlaceArt.tsx 와 같은 모양 · 색입니다.
/// 모양은 가게 카드 아이콘과 같습니다: 소품샵 = 쇼핑백, 기념품샵 = 선물, 공방 = 팔레트, 전시 = 액자와 안내 기둥.
/// 비눗방울처럼 보이게: 거의 투명한 몸통 · 가장자리의 진한 테두리 · 분홍 → 보라 → 하늘 → 살구로 흐르는 무지갯빛 막 · 흰 유리 반사.
/// 그림 파일 · 패키지 없이 CustomPainter 로 그립니다. 웹 SVG 선(path)은 아래 [_parsePath] 로 읽어 같은 좌표로 그립니다.
/// 장식이라 화면 읽기 프로그램은 건너뜁니다(종류 이름은 옆 글자로 읽힘).
class PlaceArt extends StatelessWidget {
  const PlaceArt({super.key, required this.category, this.size = 150});
  final String category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: PlaceArtPainter(category)),
      ),
    );
  }
}

/// 한 종류의 모양. 좌표는 lucide 아이콘과 같은 24 × 24 칸.
/// body = 속이 차는 닫힌 모양, lines = 굵은 선으로만 그리는 모양, dots = 물감 방울, specks = 흰 반짝임 [x, y, 가로, 세로, 기울기(도)]
class _Shape {
  const _Shape({
    required this.token,
    required this.body,
    this.lines = const [],
    this.dots = const [],
    required this.specks,
  });
  final Color token;
  final List<String> body;
  final List<String> lines;
  final List<(double, double)> dots;
  final List<(double, double, double, double, double)> specks;
}

const _shapes = <String, _Shape>{
  '소품샵': _Shape(
    token: AppColors.jellyPink,
    body: ['M3.4 5.467a2 2 0 0 0-.4 1.2V20a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6.667a2 2 0 0 0-.4-1.2l-2-2.667A2 2 0 0 0 17 2H7a2 2 0 0 0-1.6.8z'],
    lines: ['M16 10a4 4 0 0 1-8 0', 'M3.103 6.034h17.794'],
    specks: [(6.2, 4.4, 1.7, 0.6, -25), (18, 10, 0.55, 0.55, 0), (5.6, 14, 0.5, 1.6, 0)],
  ),
  '기념품샵': _Shape(
    token: AppColors.jellyLavender,
    body: ['M20 11v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-8', 'M3 8a1 1 0 0 1 1-1h16a1 1 0 0 1 1 1v2a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z'],
    lines: ['M12 7v14', 'M7.5 7a1 1 0 0 1 0-5A4.8 8 0 0 1 12 7a4.8 8 0 0 1 4.5-5 1 1 0 0 1 0 5'],
    specks: [(6, 8.4, 1.7, 0.55, -8), (8.6, 3.2, 1, 0.5, -45), (5.6, 16, 0.5, 1.8, 0)],
  ),
  '공방': _Shape(
    token: AppColors.jellyAqua,
    body: ['M12 22a1 1 0 0 1 0-20 10 9 0 0 1 10 9 5 5 0 0 1-5 5h-2.25a1.75 1.75 0 0 0-1.4 2.8l.3.4a1.75 1.75 0 0 1-1.4 2.8z'],
    dots: [(13.5, 6.5), (17.5, 10.5), (6.5, 12.5), (8.5, 7.5)],
    specks: [(6.6, 5.8, 2.4, 0.85, -40), (19.6, 12.8, 0.6, 0.6, 0), (10, 20, 0.5, 0.5, 0)],
  ),
  // 액자와 안내 기둥 · 줄 (웹 ExhibitIcon.tsx 의 EXHIBIT_SHAPE 와 같은 모양)
  '전시': _Shape(
    token: AppColors.jellyRose,
    body: [
      'M4 2h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V3a1 1 0 0 1 1-1z',
      'M4.5 17.5a1.5 1.5 0 0 1 3 0V20.5a1.5 1.5 0 0 1-3 0z',
      'M16.5 17.5a1.5 1.5 0 0 1 3 0V20.5a1.5 1.5 0 0 1-3 0z',
    ],
    lines: ['M13.6 6a1.6 1.6 0 1 1-3.2 0 1.6 1.6 0 0 1 3.2 0z', 'M3 11l5-3.5 4 3 3-2 6 3.5', 'M7.5 19C9 22.5 15 22.5 16.5 19'],
    specks: [(6, 4, 2.2, 0.8, -12), (5.9, 19.2, 0.5, 1, 0), (17.9, 19.2, 0.5, 1, 0)],
  ),
};

final _numbers = RegExp(r'-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');

/// SVG path 문자열을 Flutter Path 로 읽습니다. lucide 아이콘에 쓰인 M L H V C S A Z (대 · 소문자)만 지원합니다.
Path _parsePath(String d) {
  final path = Path();
  var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
  double? lastCx, lastCy; // 직전 곡선의 두 번째 조절점 (S 가 거울처럼 이어 그릴 때 씀)
  for (final m in RegExp(r'([MmLlHhVvCcSsAaZz])([^MmLlHhVvCcSsAaZz]*)').allMatches(d)) {
    final cmd = m.group(1)!;
    final n = _numbers.allMatches(m.group(2)!).map((e) => double.parse(e.group(0)!)).toList();
    final rel = cmd == cmd.toLowerCase();
    final upper = cmd.toUpperCase();
    if (upper == 'Z') {
      path.close();
      x = startX;
      y = startY;
      lastCx = lastCy = null;
      continue;
    }
    final step = switch (upper) { 'M' || 'L' => 2, 'H' || 'V' => 1, 'C' => 6, 'S' => 4, _ => 7 };
    for (var i = 0; i + step <= n.length; i += step) {
      final a = n.sublist(i, i + step);
      switch (upper) {
        case 'M':
          x = rel ? x + a[0] : a[0];
          y = rel ? y + a[1] : a[1];
          if (i == 0) {
            path.moveTo(x, y);
            startX = x;
            startY = y;
          } else {
            path.lineTo(x, y); // M 뒤에 이어진 쌍은 선
          }
          lastCx = lastCy = null;
        case 'L':
          x = rel ? x + a[0] : a[0];
          y = rel ? y + a[1] : a[1];
          path.lineTo(x, y);
          lastCx = lastCy = null;
        case 'H':
          x = rel ? x + a[0] : a[0];
          path.lineTo(x, y);
          lastCx = lastCy = null;
        case 'V':
          y = rel ? y + a[0] : a[0];
          path.lineTo(x, y);
          lastCx = lastCy = null;
        case 'C':
          final x1 = rel ? x + a[0] : a[0], y1 = rel ? y + a[1] : a[1];
          final x2 = rel ? x + a[2] : a[2], y2 = rel ? y + a[3] : a[3];
          final ex = rel ? x + a[4] : a[4], ey = rel ? y + a[5] : a[5];
          path.cubicTo(x1, y1, x2, y2, ex, ey);
          lastCx = x2;
          lastCy = y2;
          x = ex;
          y = ey;
        case 'S':
          final x1 = lastCx == null ? x : 2 * x - lastCx, y1 = lastCy == null ? y : 2 * y - lastCy;
          final x2 = rel ? x + a[0] : a[0], y2 = rel ? y + a[1] : a[1];
          final ex = rel ? x + a[2] : a[2], ey = rel ? y + a[3] : a[3];
          path.cubicTo(x1, y1, x2, y2, ex, ey);
          lastCx = x2;
          lastCy = y2;
          x = ex;
          y = ey;
        case 'A':
          final ex = rel ? x + a[5] : a[5], ey = rel ? y + a[6] : a[6];
          path.arcToPoint(
            Offset(ex, ey),
            radius: Radius.elliptical(a[0], a[1]),
            rotation: a[2],
            largeArc: a[3] != 0,
            clockwise: a[4] != 0,
          );
          x = ex;
          y = ey;
          lastCx = lastCy = null;
      }
    }
  }
  return path;
}

Color _deepOf(Color token) => Color.lerp(token, Colors.black, 0.2)!; // 토큰 80% + 검정
Color _lightOf(Color token, double whitePart) => Color.lerp(token, Colors.white, whitePart)!;
Color _a(Color color, double opacity) => color.withValues(alpha: opacity);

class PlaceArtPainter extends CustomPainter {
  PlaceArtPainter(this.category);
  final String category;

  // 구형 시트가 쓰던 종류만 인정하고, 모르는 종류는 소품샵 모양으로
  _Shape get _shape => _shapes[category] ?? _shapes['소품샵']!;

  static const _irisColors = [
    AppColors.jellyPink,
    AppColors.jellyLavender,
    AppColors.jellyAqua,
    AppColors.jellyPeach,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final shape = _shape;
    final token = shape.token;
    final deep = _deepOf(token);
    // 웹과 같은 160 × 160 판 기준
    canvas.scale(size.width / 160, size.height / 160);

    // 바닥에 비치는 파스텔 그림자
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(80, 150), width: 84, height: 11),
      Paint()
        ..color = _a(deep, 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    canvas.translate(14, 8);
    canvas.scale(5.5);

    // 무지갯빛 막: 아이콘 전체(24 × 24 칸)를 가로질러 분홍 → 보라 → 하늘 → 살구
    final iris = ui.Gradient.linear(
      const Offset(2, 2),
      const Offset(22, 22),
      _irisColors,
      const [0, 0.35, 0.65, 1],
    );

    final bodies = [for (final d in shape.body) _parsePath(d)];
    final lines = [for (final d in shape.lines) _parsePath(d)];

    // 속이 찬 유리 몸통: 가운데는 하얗게 비치고 가장자리만 색이 짙어짐 + 무지갯빛 막
    for (final p in bodies) {
      final box = p.getBounds();
      canvas.drawPath(
        p,
        Paint()
          ..shader = RadialGradient(
            center: Alignment.center,
            radius: 0.62,
            focal: const Alignment(-0.2, -0.4),
            colors: [
              _a(Colors.white, 0.4),
              _a(_lightOf(token, 0.55), 0.22),
              _a(token, 0.42),
              _a(deep, 0.75),
            ],
            stops: const [0, 0.55, 0.85, 1],
          ).createShader(box),
      );
      canvas.drawPath(p, Paint()..shader = iris..color = const Color(0x4DFFFFFF));
    }

    final outline = [...lines, ...bodies];
    Paint stroke(double width, {Color? color, bool useIris = false, double opacity = 1, double blur = 0}) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (useIris) {
        paint.shader = iris;
        paint.color = Color.fromRGBO(255, 255, 255, opacity);
      } else {
        paint.color = _a(color!, opacity);
      }
      if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      return paint;
    }

    void draw(Paint paint, [Offset shift = Offset.zero]) {
      canvas.save();
      canvas.translate(shift.dx, shift.dy);
      for (final p in outline) {
        canvas.drawPath(p, paint);
      }
      canvas.restore();
    }

    // 유리 선: 얇고 진한 바깥 테두리 → 맑은 색 → 무지갯빛 막 → 아래쪽 안쪽 빛 → 흐린 흰 빛 → 위쪽 날카로운 반사
    draw(stroke(2.8, color: deep, opacity: 0.5));
    draw(stroke(2.2, color: _lightOf(token, 0.3), opacity: 0.55));
    draw(stroke(1.9, useIris: true, opacity: 0.6));
    draw(stroke(0.7, color: Colors.white, opacity: 0.55, blur: 0.3), const Offset(0.3, 0.4));
    draw(stroke(1, color: Colors.white, opacity: 0.4, blur: 0.3), const Offset(-0.25, -0.4));
    draw(stroke(0.3, color: Colors.white, opacity: 0.95), const Offset(-0.45, -0.7));

    // 팔레트의 물감 방울: 작은 비눗방울 구슬
    for (final (x, y) in shape.dots) {
      canvas.drawCircle(Offset(x, y), 1.55, Paint()..shader = iris..color = const Color(0x8CFFFFFF));
      canvas.drawCircle(
        Offset(x, y),
        1.55,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.25
          ..color = _a(deep, 0.45),
      );
      canvas.drawCircle(
        Offset(x, y),
        1.2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.2
          ..color = _a(Colors.white, 0.55),
      );
      canvas.drawCircle(Offset(x - 0.45, y - 0.5), 0.42, Paint()..color = _a(Colors.white, 0.95));
    }

    // 흰 유리 반사
    for (final (x, y, rx, ry, rot) in shape.specks) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rot * 3.1415926535 / 180);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
        Paint()..color = _a(Colors.white, 0.9),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(PlaceArtPainter oldDelegate) => oldDelegate.category != category;
}
