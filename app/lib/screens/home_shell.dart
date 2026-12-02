import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../theme.dart';
import 'places_screen.dart';

/// 앱의 틀. 웹의 머리띠처럼 위에는 짙은 띠에 서비스 이름을 두고, 본문은 실제 가게 목록 하나입니다.
/// (예전의 "미리 보기" 탭은 지어낸 가게라 없앴습니다. 화면이 하나라 아래 탭도 두지 않습니다.)
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.api, this.searchDelay = const Duration(milliseconds: 300)});
  final ApiClient api;
  final Duration searchDelay; // 실제 가게 검색을 기다리는 시간 (테스트는 0)

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 56,
        titleSpacing: 16,
        // 왼쪽은 서비스 이름, 오른쪽 위에는 다루는 가게 종류를 작게 (좁은 화면에서는 말줄임)
        title: Row(
          children: [
            const Text(Brand.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                Brand.tagline,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: AppColors.sand.withValues(alpha: 0.75)),
              ),
            ),
          ],
        ),
      ),
      body: PlacesScreen(api: api, searchDelay: searchDelay),
    );
  }
}
