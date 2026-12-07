import 'package:flutter/material.dart';

import '../theme.dart';

/// 불러오는 중.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
          const SizedBox(width: 10),
          Text(message, style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// 오류 · 결과 없음 상자. 서버가 꺼져 있어도 앱이 죽지 않고 이 상자와 버튼을 보여 줍니다.
/// [error] 가 true 면 오류 아이콘과 실선 테두리, false 면 점선 느낌의 옅은 상자(결과 없음).
class MessageBox extends StatelessWidget {
  const MessageBox({
    super.key,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.error = false,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.hero),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          if (error) ...[
            const Icon(Icons.error_outline, size: 32, color: AppColors.primary),
            const SizedBox(height: 8),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

/// 넓은 화면(웹·태블릿)에서 내용이 너무 퍼지지 않게 가운데로 모아 줍니다.
class CenteredBody extends StatelessWidget {
  const CenteredBody({super.key, required this.child, this.maxWidth = 1100});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// 카드를 화면 폭에 맞춰 1 · 2 · 3 열로 놓습니다. 한 줄씩 그리므로 가게가 많아도 보이는 줄만 만듭니다.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.count, required this.itemBuilder, this.gap = 16, this.maxWidth = 1200});
  final int count;
  final double maxWidth; // 위쪽 CenteredBody 와 같은 폭으로 가운데 모읍니다
  final IndexedWidgetBuilder itemBuilder;
  final double gap;

  /// 폭에 따른 열 수 (웹의 grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 와 같게)
  static int columnsFor(double width) => width >= 1000 ? 4 : (width >= 700 ? 3 : 2);

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent < maxWidth ? constraints.crossAxisExtent : maxWidth;
        final side = (constraints.crossAxisExtent - width) / 2;
        final columns = columnsFor(width);
        final rows = (count + columns - 1) ~/ columns;
        return SliverList.separated(
          itemCount: rows,
          separatorBuilder: (_, _) => SizedBox(height: gap),
          itemBuilder: (context, row) {
            // 한 줄의 카드 높이를 맞춥니다(가장 긴 카드에 맞춤).
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: side),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var c = 0; c < columns; c++) ...[
                      if (c > 0) SizedBox(width: gap),
                      Expanded(
                        child: row * columns + c < count
                            ? itemBuilder(context, row * columns + c)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
