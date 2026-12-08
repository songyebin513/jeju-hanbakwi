import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../controllers/auth_controller.dart';
import '../config.dart';
import '../controllers/location_controller.dart';
import '../key_store.dart';
import '../legal.dart';
import '../open_link.dart';
import '../theme.dart';
import 'chat_screen.dart';
import 'legal_screen.dart';
import 'places_screen.dart';

/// 앱의 틀. 웹의 얇은 머리띠처럼: 왼쪽 로고 · (넓은 화면은 챗봇 · 관리자 글자) · 오른쪽 검색 · 메뉴 아이콘.
/// 메뉴 아이콘을 누르면 SHOP / CRAFT / EXHIBITION(종류 걸러 보기)과 챗봇 · 관리자 · 개인정보 문서가 담긴 판이 위에서 펼쳐집니다.
/// 본문은 실제 가게 목록 하나입니다. (화면이 하나라 아래 탭은 두지 않습니다.)
/// 관리자 화면은 웹에만 있어서 "관리자" 를 누르면 웹의 /admin 을 브라우저로 엽니다.
class HomeShell extends StatefulWidget {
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
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final jump = ValueNotifier<PlacesJump?>(null);

  @override
  void dispose() {
    jump.dispose();
    super.dispose();
  }

  void _openChat(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChatScreen(api: widget.api, auth: widget.auth, locate: widget.locate, keys: widget.keys),
    ),
  );

  void _openAdmin(BuildContext context) => openLink(context, '${Config.webUrl}/admin');

  void _openDoc(BuildContext context, LegalDoc doc) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LegalScreen(doc: doc)));

  // 메뉴 판: 머리띠 바로 아래에서 펼쳐지고, 바깥을 누르면 닫힙니다.
  void _openMenu(BuildContext context) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: NavText.closeMenu,
      barrierColor: AppColors.ink.withValues(alpha: 0.3),
      pageBuilder: (dialogContext, _, _) {
        void close() => Navigator.of(dialogContext).pop();
        Widget link(String text, VoidCallback onTap, {bool muted = false}) => InkWell(
          onTap: () {
            close();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(text, style: TextStyle(fontSize: 14, color: muted ? AppColors.muted : AppColors.ink)),
          ),
        );
        return SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Material(
              color: AppColors.sand,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.line)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(tooltip: NavText.closeMenu, onPressed: close, icon: const Icon(Icons.close)),
                    ),
                    for (var i = 0; i < NavText.menu.length; i++)
                      InkWell(
                        onTap: () {
                          close();
                          final category = NavText.menu[i].category;
                          jump.value = category == null ? PlacesJump(curated: true) : PlacesJump(category: category);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: const BoxDecoration(
                            border: Border(bottom: BorderSide(color: AppColors.line)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                '0${i + 1}',
                                style: const TextStyle(fontSize: 12, letterSpacing: 1, color: AppColors.muted),
                              ),
                              const SizedBox(width: 16),
                              // 좁은 화면에서 긴 이름(EXHIBITION)이 넘치지 않게 줄어듭니다
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    NavText.menu[i].label,
                                    style: const TextStyle(
                                      fontSize: 36,
                                      height: 1.1,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: -1,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    link('${ChatText.navLink} ↗', () => _openChat(context)),
                    link(AdminText.navLink, () => _openAdmin(context)),
                    // 로그인했거나 서버 확인이 실패한 때만 (둘 다 로그아웃은 할 수 있어야 해서)
                    if (widget.auth.status == AuthStatus.signedIn || widget.auth.status == AuthStatus.serverError)
                      link(ChatText.signOut, () => widget.auth.signOut()),
                    const Divider(height: 24, color: AppColors.line),
                    link(ConsentText.policyLink, () => _openDoc(context, privacyPolicy), muted: true),
                    link(ConsentText.consentLink, () => _openDoc(context, consentDoc), muted: true),
                    const SizedBox(height: 8),
                    const Text(Brand.tagline, style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 768;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: 20,
        // 웹 머리띠처럼 로고만 (소개 줄은 메뉴 판 맨 아래로)
        title: Text(
          Brand.name.toUpperCase(),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500, letterSpacing: -0.5, height: 1),
        ),
        actions: [
          if (wide) ...[
            TextButton(
              onPressed: () => _openChat(context),
              style: TextButton.styleFrom(foregroundColor: AppColors.ink),
              child: const Text('${ChatText.navLink} ↗'),
            ),
            OutlinedButton(
              onPressed: () => _openAdmin(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.ink),
                shape: const RoundedRectangleBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(AdminText.navLink, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 8),
          ],
          IconButton(
            tooltip: NavText.search,
            onPressed: () => jump.value = PlacesJump(top: true),
            icon: const Icon(Icons.search, size: 22),
          ),
          IconButton(
            tooltip: NavText.openMenu,
            onPressed: () => _openMenu(context),
            icon: const Icon(Icons.menu, size: 24),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PlacesScreen(api: widget.api, searchDelay: widget.searchDelay, jump: jump),
    );
  }
}
