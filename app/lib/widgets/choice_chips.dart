import 'package:flutter/material.dart';

import '../shops.dart';
import '../theme.dart';
import 'kind_style.dart';

/// 하나만 고르는 칩 한 줄(종류 · 지역). 좁은 화면에서는 가로로 밀어 봅니다. (웹의 PlaceChips · ShopAreaList)
/// [icons] 를 켜면 종류 아이콘을, [counts] 를 주면 이름 옆에 개수를 붙입니다.
class ChoiceChipRow extends StatelessWidget {
  const ChoiceChipRow({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.counts,
    this.icons = false,
  });

  final String label;
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  final Map<String, int>? counts;
  final bool icons;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final option in options) ...[_chip(option), const SizedBox(width: 8)],
            ],
          ),
        ),
      ],
    );
  }

  Widget _chip(String option) {
    final active = option == value;
    final color = active ? AppColors.sand : AppColors.ink;
    final count = counts?[option];
    return ChoiceChip(
      selected: active,
      onSelected: (_) => onChanged(option),
      avatar: icons ? Icon(categoryIcon(option), size: 16, color: color) : null,
      label: Text(count == null ? option : '$option $count'),
      labelStyle: TextStyle(fontFamily: 'Pretendard', fontSize: 14, fontWeight: FontWeight.w700, color: color),
    );
  }
}

/// 분위기 거르기 칩. 여러 개를 함께 고를 수 있고, 고른 칩은 그 분위기 색으로 칠해지고 체크 표시가 붙습니다.
class MoodChips extends StatelessWidget {
  const MoodChips({super.key, required this.selected, required this.onToggle});
  final List<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: [for (final m in shopMoods) _chip(m.mood, m.label)]);
  }

  Widget _chip(String mood, String label) {
    final on = selected.contains(mood);
    final colors = moodColors(mood);
    return FilterChip(
      selected: on,
      onSelected: (_) => onToggle(mood),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: on ? colors.ink : AppColors.line),
      ),
      selectedColor: colors.panel,
      backgroundColor: AppColors.surface,
      avatar: on
          ? Icon(Icons.check, size: 16, color: colors.ink)
          : Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: colors.ink, shape: BoxShape.circle),
            ),
      label: Text(label),
      labelStyle: TextStyle(
        fontFamily: 'Pretendard',
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: on ? colors.ink : AppColors.ink,
      ),
    );
  }
}
