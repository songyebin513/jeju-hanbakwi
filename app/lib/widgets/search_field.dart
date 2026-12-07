import 'package:flutter/material.dart';

import '../theme.dart';

/// 알약 대신 밑줄만 있는 검색창 (웹의 SEARCH & FILTER 검색). 컨트롤러가 가진 검색어가 바뀌면
/// ("조건 모두 지우기") 입력창도 따라 비웁니다.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.hint, required this.query, required this.onQuery});
  final String hint;
  final String query;
  final ValueChanged<String> onQuery;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _text = TextEditingController(text: widget.query);

  @override
  void didUpdateWidget(SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _text.text) _text.text = widget.query;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: _text,
      builder: (context, value, _) => TextField(
        controller: _text,
        onChanged: widget.onQuery,
        maxLength: 50,
        textInputAction: TextInputAction.search,
        style: const TextStyle(color: AppColors.ink, fontSize: 18),
        decoration: InputDecoration(
          counterText: '',
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          border: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.ink)),
          enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.ink)),
          focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary, width: 2)),
          hintText: widget.hint,
          hintStyle: const TextStyle(color: AppColors.muted),
          prefixIcon: const Icon(Icons.search, color: AppColors.ink),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: '검색어 지우기',
                  icon: const Icon(Icons.close, color: AppColors.muted),
                  onPressed: () {
                    _text.clear();
                    widget.onQuery('');
                  },
                ),
        ),
      ),
    );
  }
}
