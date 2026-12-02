/// 자유 이용 사진(CC0 · 퍼블릭 도메인 · CC BY-SA 등). 사진 아래에 찍은 사람 · 라이선스 · 원본 링크를 반드시 보여 줍니다.
class Photo {
  final String src; // 웹의 public/ 아래 경로, 예: /place-photos/8229205.jpg (앱은 config.dart 의 photoUrl 로 주소를 만듭니다)
  final String alt;
  final String credit;
  final String license;
  final String sourceUrl;

  const Photo({
    required this.src,
    required this.alt,
    required this.credit,
    required this.license,
    required this.sourceUrl,
  });

  /// 사진이 없거나(null) 경로가 비어 있으면 null — 화면은 색 판을 그립니다.
  static Photo? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final src = (json['src'] ?? '') as String;
    if (src.isEmpty) return null;
    return Photo(
      src: src,
      alt: (json['alt'] ?? '') as String,
      credit: (json['credit'] ?? '') as String,
      license: (json['license'] ?? '') as String,
      sourceUrl: (json['source_url'] ?? '') as String,
    );
  }
}
