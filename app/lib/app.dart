import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'brand.dart';
import 'controllers/auth_controller.dart';
import 'controllers/location_controller.dart';
import 'key_store.dart';
import 'screens/home_shell.dart';
import 'theme.dart';

/// 앱의 뿌리. api 를 밖에서 받으므로 테스트에서 가짜 서버를 넣을 수 있습니다.
/// 구글 로그인([auth])은 챗봇에만 씁니다. 넣지 않으면 로그인이 꺼진 상태(챗봇은 안내만)입니다.
class JejuApp extends StatefulWidget {
  const JejuApp({
    super.key,
    required this.api,
    this.searchDelay = const Duration(milliseconds: 300),
    this.locate,
    this.auth,
    this.keys,
  });
  final ApiClient api;
  final Duration searchDelay;
  final Locate? locate; // 챗봇의 "내 위치 쓰기"에 쓰는 위치 묻기 (테스트는 가짜)
  final AuthController? auth;
  final KeyStore? keys; // 챗봇 본인 키를 두는 곳 (실제 앱은 이 기기, 테스트는 메모리)

  @override
  State<JejuApp> createState() => _JejuAppState();
}

class _JejuAppState extends State<JejuApp> {
  late final AuthController auth = widget.auth ?? AuthController(api: widget.api);

  @override
  void dispose() {
    if (widget.auth == null) auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Brand.name,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeShell(
        api: widget.api,
        auth: auth,
        searchDelay: widget.searchDelay,
        locate: widget.locate,
        keys: widget.keys,
      ),
    );
  }
}
