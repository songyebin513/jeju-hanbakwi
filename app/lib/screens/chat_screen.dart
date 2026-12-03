import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../chat.dart';
import '../controllers/chat_controller.dart';
import '../controllers/location_controller.dart';
import '../models/chat.dart';
import '../theme.dart';
import '../widgets/hero_panel.dart';
import '../widgets/place_card.dart';
import '../widgets/state_views.dart';

/// 가게 추천 챗봇 화면 (웹의 /chat): [머리 판] → [대화: 인사 → 예시 질문 → 방문객 말 · 챗봇 답 + 추천 가게 카드]
/// → [내 위치 쓰기] → [입력칸]. 화면은 그리기만 하고, 대화는 ChatController, 위치는 LocationController 가 맡습니다.
/// 답을 기다리는 중 · 오류(서버 꺼짐) · 추천 없음(되묻기) · 간단 추천(rule) 상태를 모두 보여 줍니다.
/// [locate] 가 없으면(테스트 등 위치를 넣지 않은 경우) "내 위치 쓰기" 버튼을 숨깁니다. 실제 앱은 main.dart 가 넣습니다.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.api, this.locate});
  final ApiClient api;
  final Locate? locate;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatController chat = ChatController(api: widget.api);
  late final LocationController? me = widget.locate == null ? null : LocationController(locate: widget.locate!);
  final input = TextEditingController();
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    chat.addListener(_toBottom);
    me?.addListener(_followLocation);
  }

  // 켜진 위치를 대화 컨트롤러에 넘겨 다음 말부터 함께 보냅니다.
  void _followLocation() => chat.location = me?.location;

  // 말이 늘거나 답을 기다리기 시작하면 맨 아래(새 말)로 내립니다.
  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) {
        scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    chat.removeListener(_toBottom);
    me?.removeListener(_followLocation);
    chat.dispose();
    me?.dispose();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _submit(String text) {
    if (chat.send(text)) input.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(ChatText.navLink)),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListenableBuilder(
                listenable: chat,
                builder: (context, _) => ListView(
                  controller: scroll,
                  padding: const EdgeInsets.all(16),
                  children: [
                    CenteredBody(maxWidth: 760, child: _conversation()),
                  ],
                ),
              ),
            ),
            CenteredBody(maxWidth: 760, child: _composer()),
          ],
        ),
      ),
    );
  }

  Widget _conversation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(AppRadius.hero)),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ChatText.title, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.sand)),
              SizedBox(height: 6),
              Text(ChatText.description, style: TextStyle(fontSize: 14, height: 1.5, color: AppColors.sand)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _botBubble(const Text(ChatText.greeting, style: TextStyle(height: 1.6))),
        if (chat.turns.isEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final example in ChatText.examples)
                ActionChip(label: Text(example), onPressed: () => _submit(example)),
            ],
          ),
        ],
        for (final turn in chat.turns) ...[const SizedBox(height: 12), _turn(turn)],
        if (chat.sending) ...[
          const SizedBox(height: 12),
          const Row(
            children: [
              SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 8),
              Text(ChatText.sending, style: TextStyle(color: AppColors.muted)),
            ],
          ),
        ],
        if (chat.error.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(child: Text('${ChatText.errorTitle} — ${chat.error}', style: const TextStyle(fontSize: 14))),
                const SizedBox(width: 8),
                FilledButton(onPressed: chat.retry, child: const Text(ChatText.resend)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text(ChatText.note, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }

  Widget _turn(ChatTurn turn) {
    if (turn.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(AppRadius.card)),
          child: Text(turn.text, style: const TextStyle(color: AppColors.sand, height: 1.5)),
        ),
      );
    }
    final near = turn.near;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _botBubble(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (turn.mode == 'rule' || near != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (turn.mode == 'rule')
                        const Tooltip(message: ChatText.ruleHint, child: Sticker(text: ChatText.ruleBadge)),
                      if (near != null) _nearChip(near),
                    ],
                  ),
                ),
              Text(turn.text, style: const TextStyle(height: 1.6)),
            ],
          ),
        ),
        for (final place in turn.places) ...[
          const SizedBox(height: 12),
          // 카드는 남은 칸을 채우는 구조라, 대화 목록 안에서는 내용 높이에 맞춥니다.
          IntrinsicHeight(child: PlaceCard(place: place, api: widget.api)),
        ],
      ],
    );
  }

  Widget _nearChip(ChatNear near) => Tooltip(
    message: ChatText.distanceNote,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: AppColors.tile, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.place_outlined, size: 12, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            nearLabel(near),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
          ),
        ],
      ),
    ),
  );

  Widget _botBubble(Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: child,
  );

  Widget _composer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: AppColors.sand,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (me != null) ListenableBuilder(listenable: me!, builder: (context, _) => _locationRow(me!)),
          ListenableBuilder(
            listenable: Listenable.merge([chat, input]),
            builder: (context, _) => Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: input,
                    maxLength: chatMaxText,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _submit,
                    decoration: const InputDecoration(
                      hintText: ChatText.placeholder,
                      labelText: ChatText.inputLabel,
                      floatingLabelBehavior: FloatingLabelBehavior.never,
                      counterText: '',
                      isDense: true,
                    ),
                  ),
                ),
                if (chat.turns.isNotEmpty)
                  IconButton(tooltip: ChatText.reset, onPressed: chat.reset, icon: const Icon(Icons.restart_alt)),
                const SizedBox(width: 4),
                FilledButton.icon(
                  onPressed: chat.sending || input.text.trim().isEmpty ? null : () => _submit(input.text),
                  icon: const Icon(Icons.send, size: 16),
                  label: const Text(ChatText.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 내 위치 쓰기: 누를 때만 위치를 묻고, 켜져 있으면 말을 보낼 때 함께 보냅니다
  Widget _locationRow(LocationController me) {
    final on = me.status == LocationStatus.on;
    final asking = me.status == LocationStatus.asking;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Semantics(
            toggled: on,
            child: on
                ? FilledButton.icon(
                    onPressed: me.turnOff,
                    icon: const Icon(Icons.my_location, size: 16),
                    label: const Text(ChatText.locationOn),
                  )
                : OutlinedButton.icon(
                    onPressed: asking ? null : me.turnOn,
                    icon: asking
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.my_location, size: 16),
                    label: Text(asking ? ChatText.locationAsking : ChatText.locationOff),
                  ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              me.status == LocationStatus.error ? me.error : ChatText.locationHint,
              style: TextStyle(
                fontSize: 11,
                color: me.status == LocationStatus.error ? AppColors.primary : AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
