import 'package:flutter/material.dart';

import '../brand.dart';
import '../legal.dart';
import '../theme.dart';
import '../widgets/state_views.dart';

/// 처리방침 · 동의서를 그대로 보여 주는 읽기 전용 화면. (웹의 /privacy · /consent)
/// 문구는 legal.dart 에 있고, 로그인 없이 누구나 볼 수 있습니다.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.doc});
  final LegalDoc doc;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(doc.title)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CenteredBody(
              maxWidth: 760,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.sticker,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Text(
                      legalNotice,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.stickerInk,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    doc.title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ConsentText.docVersion(legalVersion),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  for (final section in doc.sections) _section(section),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(LegalSection section) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          for (final text in section.body ?? const <String>[]) _paragraph(text),
          if (section.table != null) _table(section.table!),
          for (final text in section.after ?? const <String>[])
            _paragraph(text),
          for (final text in section.items ?? const <String>[]) _bullet(text),
        ],
      ),
    );
  }

  Widget _paragraph(String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(text, style: const TextStyle(fontSize: 14, height: 1.6)),
  );

  Widget _bullet(String text) => Padding(
    padding: const EdgeInsets.only(top: 6, left: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('• ', style: TextStyle(fontSize: 14, height: 1.6)),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 14, height: 1.6)),
        ),
      ],
    ),
  );

  // 폰 폭에서는 표가 좁으니 줄마다 "머리글: 값" 으로 풀어 보여 줍니다.
  Widget _table(LegalTable table) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          for (final row in table.rows)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < row.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${table.head[i]}  ',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(text: row[i]),
                          ],
                        ),
                        style: const TextStyle(fontSize: 13, height: 1.5),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
