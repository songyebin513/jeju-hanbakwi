import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'brand.dart';

/// 카카오맵 · 사진 원본 같은 바깥 주소를 기기의 브라우저(또는 카카오맵 앱)로 엽니다.
/// 열지 못해도 앱이 죽지 않고 아래에 짧은 안내만 띄웁니다.
Future<void> openLink(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  final messenger = ScaffoldMessenger.maybeOf(context);
  var opened = false;
  if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
  }
  if (!opened) messenger?.showSnackBar(const SnackBar(content: Text(PlaceText.linkError)));
}
