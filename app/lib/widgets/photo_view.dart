import 'package:flutter/material.dart';

import '../config.dart';
import '../models/photo.dart';
import '../open_link.dart';
import '../theme.dart';

/// 가게 사진. 사진 파일은 웹(public/)이 내주므로 WEB_URL 을 앞에 붙여 받아 옵니다(config.dart 의 photoUrl).
/// 받는 동안 · 받지 못하면(웹이 꺼져 있음) [fallback] 을 그대로 보여 줘 화면이 비거나 죽지 않습니다.
class NetworkPhoto extends StatelessWidget {
  const NetworkPhoto({super.key, required this.photo, required this.fallback});
  final Photo photo;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      photoUrl(photo.src, webUrl: Config.webUrl),
      fit: BoxFit.cover,
      semanticLabel: photo.alt,
      // 크롬 실행에서 웹 서버가 CORS 머리글을 주지 않아도 <img> 로 그리게 합니다.
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      loadingBuilder: (context, child, progress) => progress == null ? child : fallback,
      errorBuilder: (context, error, stack) => fallback,
    );
  }
}

/// 사진 아래 출처 줄: "사진: 찍은 사람 · 라이선스 · 원본". 라이선스가 요구하는 표시라 사진이 있으면 반드시 붙입니다.
class PhotoCredit extends StatelessWidget {
  const PhotoCredit({
    super.key,
    required this.photo,
    required this.label,
    required this.sourceLabel,
    this.fontSize = 11,
  });
  final Photo photo;
  final String label;
  final String sourceLabel;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: fontSize, color: AppColors.muted);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('$label: ${photo.credit} · ${photo.license}', style: style),
        if (photo.sourceUrl.isNotEmpty) ...[
          Text(' · ', style: style),
          InkWell(
            onTap: () => openLink(context, photo.sourceUrl),
            child: Text(sourceLabel, style: style.copyWith(decoration: TextDecoration.underline)),
          ),
        ],
      ],
    );
  }
}
