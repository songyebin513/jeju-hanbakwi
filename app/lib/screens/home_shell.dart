import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../controllers/auth_controller.dart';
import '../config.dart';
import '../controllers/location_controller.dart';
import '../key_store.dart';
import '../open_link.dart';
import '../theme.dart';
import 'chat_screen.dart';
import 'places_screen.dart';

/// 앱의 틀. 웹의 머리띠처럼 위에는 짙은 띠에 서비스 이름을 두고, 본문은 실제 가게 목록 하나입니다.
/// (예전의 "미리 보기" 탭은 지어낸 가게라 없앴습니다. 화면이 하나라 아래 탭도 두지 않습니다.)
/// 웹처럼 오른쪽 위 "챗봇에게 묻기" 버튼으로 챗봇 화면을, "관리자" 버튼으로 웹의 관리자 화면(/admin)을 엽니다.
class HomeShell extends StatelessWidget {
  const HomeShell({
    super.key,
    required this.api,
    required this.auth,
    this.searchDelay = const Duration(milliseconds: 300),
    this.locate,
    this.keys,
  });
  final ApiClient api;
  final AuthController auth; // 챗봇 로그인
  final KeyStore? keys; // 챗봇 본인 키를 두는 곳 (없으면 메모리)
  final Duration searchDelay; // 실제 가게 검색을 기다리는 시간 (테스트는 0)
  final Locate? locate; // 챗봇의 "내 위치 쓰기" (없으면 버튼을 숨김)

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 16,
        // 웹 머리띠처럼: 큰 이름 아래 작은 소개 줄 (대문자 느낌)
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Brand.name.toUpperCase(),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w500,
                letterSpacing: -0.5,
                height: 1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              Brand.tagline,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.ink),
            ),
          ],
        ),
        actions: [
          // 웹처럼 버튼이 아니라 글자 링크
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ChatScreen(
                  api: api,
                  auth: auth,
                  locate: locate,
                  keys: keys,
                ),
              ),
            ),
            style: TextButton.styleFrom(foregroundColor: AppColors.ink),
            child: const Text('${ChatText.navLink} ↗'),
          ),
          // 관리자 화면은 웹에만 있어서 웹의 /admin 을 브라우저로 엽니다. 관리자인지는 그 화면이 서버에 물어 정합니다.
          OutlinedButton(
            onPressed: () => openLink(context, '${Config.webUrl}/admin'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              side: const BorderSide(color: AppColors.ink),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(AdminText.navLink, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 12),
        ],
      ),

      body: PlacesScreen(api: api, searchDelay: searchDelay),
    );
  }
}
