import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../theme.dart';
import 'places_screen.dart';
import 'shops_screen.dart';

/// 두 화면(미리 보기 · 실제 가게)을 담는 틀. 웹의 머리띠 메뉴처럼 위에는 짙은 띠에 서비스 이름,
/// 화면 사이 이동은 좁은 화면은 하단 탭, 넓은 화면은 왼쪽 메뉴로 합니다.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.api, this.searchDelay = const Duration(milliseconds: 300)});
  final ApiClient api;
  final Duration searchDelay; // 실제 가게 검색을 기다리는 시간 (테스트는 0)

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;

  static const _tabs = [
    (icon: Icons.auto_awesome_mosaic_outlined, selected: Icons.auto_awesome_mosaic, label: NavText.preview),
    (icon: Icons.storefront_outlined, selected: Icons.storefront, label: NavText.places),
  ];

  @override
  Widget build(BuildContext context) {
    // IndexedStack: 탭을 바꿔도 각 화면이 상태(고른 칩, 받아 온 목록)를 유지합니다.
    final body = IndexedStack(
      index: tab,
      children: [
        ShopsScreen(api: widget.api),
        PlacesScreen(api: widget.api, searchDelay: widget.searchDelay),
      ],
    );
    final wide = MediaQuery.sizeOf(context).width >= 768;
    final appBar = AppBar(
      toolbarHeight: 56,
      titleSpacing: 16,
      title: const Text(Brand.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      actions: [
        if (wide)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(Brand.tagline, style: TextStyle(fontSize: 13, color: AppColors.sand.withValues(alpha: 0.75))),
          ),
      ],
    );

    if (wide) {
      return Scaffold(
        appBar: appBar,
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              labelType: NavigationRailLabelType.all,
              backgroundColor: AppColors.surface,
              indicatorColor: AppColors.primary,
              selectedIconTheme: const IconThemeData(color: AppColors.sand),
              destinations: [
                for (final t in _tabs)
                  NavigationRailDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: Text(t.label)),
              ],
            ),
            const VerticalDivider(width: 1, color: AppColors.line),
            Expanded(child: body),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: appBar,
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          for (final t in _tabs)
            NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: t.label),
        ],
      ),
    );
  }
}
