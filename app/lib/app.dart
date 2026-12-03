import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'brand.dart';
import 'controllers/location_controller.dart';
import 'screens/home_shell.dart';
import 'theme.dart';

/// 앱의 뿌리. api 를 밖에서 받으므로 테스트에서 가짜 서버를 넣을 수 있습니다.
/// (구글 로그인은 웹과 같이 켜지 않기로 해서 넣지 않았습니다)
class JejuApp extends StatelessWidget {
  const JejuApp({super.key, required this.api, this.searchDelay = const Duration(milliseconds: 300), this.locate});
  final ApiClient api;
  final Duration searchDelay;
  final Locate? locate; // 챗봇의 "내 위치 쓰기"에 쓰는 위치 묻기 (테스트는 가짜)

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Brand.name,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeShell(api: api, searchDelay: searchDelay, locate: locate),
    );
  }
}
