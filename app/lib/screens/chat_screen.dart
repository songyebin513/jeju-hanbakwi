import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../brand.dart';
import '../chat.dart';
import '../consent.dart';
import '../controllers/auth_controller.dart';
import '../controllers/chat_controller.dart';
import '../controllers/consent_controller.dart';
import '../controllers/delete_account_controller.dart';
import '../controllers/location_controller.dart';
import '../key_store.dart';
import '../legal.dart';
import '../models/chat.dart';
import '../theme.dart';
import '../widgets/consent_panel.dart';
import '../widgets/delete_account_panel.dart';
import '../widgets/hero_panel.dart';
import '../widgets/own_key_panel.dart';
import '../widgets/place_card.dart';
import '../widgets/state_views.dart';
import 'legal_screen.dart';

/// 가게 추천 챗봇 화면 (웹의 /chat): [머리 판] → [대화: 인사 → 예시 질문 → 방문객 말 · 챗봇 답 + 추천 가게 카드]
/// → [내 위치 쓰기] → [입력칸]. 화면은 그리기만 하고, 대화는 ChatController, 위치는 LocationController 가 맡습니다.
/// 답을 기다리는 중 · 오류(서버 꺼짐) · 추천 없음(되묻기) · 간단 추천(rule) 상태를 모두 보여 줍니다.
/// [locate] 가 없으면(테스트 등 위치를 넣지 않은 경우) "내 위치 쓰기" 버튼을 숨깁니다. 실제 앱은 main.dart 가 넣습니다.
/// 챗봇은 로그인한 사람만 쓰고([auth]), 무료 3번 뒤에는 본인 Gemini 키([keys], 이 기기에 저장)로 묻습니다.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.api, required this.auth, this.locate, this.keys});
  final ApiClient api;
  final AuthController auth;
  final Locate? locate;
  final KeyStore? keys;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatController chat = ChatController(api: widget.api, keys: widget.keys);
  late final ConsentController consent = ConsentController(api: widget.api);
  late final DeleteAccountController deleteAccount = DeleteAccountController(api: widget.api);
  late final LocationController? me = widget.locate == null ? null : LocationController(locate: widget.locate!);
  final input = TextEditingController();
  final scroll = ScrollController();
  bool keyOpen = false; // "내 API 키" 버튼으로 연 키 칸

  AuthController get auth => widget.auth;
  ChatGate get gate => chatGate(auth.status, consent.status);

  // 로그인했고 동의까지 마쳤을 때만 챗봇을 씁니다. 동의 전에는 토큰을 넘기지 않아 서버를 부르지도 않습니다.
  bool get signedIn => gate == ChatGate.ready;

  @override
  void initState() {
    super.initState();
    chat.addListener(_toBottom);
    me?.addListener(_followLocation);
    auth.addListener(_followAuth);
    consent.addListener(_followAuth);
    chat.loadKey();
    _followAuth();
  }

  // 로그인 토큰으로 동의 상태를 묻고, 동의까지 마쳤으면 토큰을 대화 컨트롤러에 넘겨 남은 무료 횟수를 물어봅니다.
  void _followAuth() {
    consent.setToken(auth.status == AuthStatus.signedIn ? auth.token : null);
    final next = signedIn ? (auth.token ?? '') : '';
    if (next == chat.token) return;
    chat.token = next;
    chat.loadQuota();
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
    auth.removeListener(_followAuth);
    consent.removeListener(_followAuth);
    chat.dispose();
    consent.dispose();
    deleteAccount.dispose();
    me?.dispose();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _submit(String text) {
    if (signedIn && chat.send(text)) input.clear();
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
                listenable: Listenable.merge([chat, auth, consent]),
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
        // 웹처럼 박스 없이: 아주 큰 남색 제목 → 설명 → 가는 줄
        const Text(
          ChatText.title,
          style: TextStyle(fontSize: 40, height: 1.1, fontWeight: FontWeight.w500, letterSpacing: -1, color: AppColors.ink),
        ),
        const SizedBox(height: 12),
        const Text(ChatText.description, style: TextStyle(fontSize: 16, height: 1.6, color: AppColors.muted)),
        const SizedBox(height: 20),
        const Divider(height: 1, color: AppColors.line),
        const SizedBox(height: 16),
        _botBubble(const Text(ChatText.greeting, style: TextStyle(height: 1.6))),
        // 로그인 직후 동의 안 한 사람: 동의 체크 화면
        if (gate == ChatGate.consent) ...[
          const SizedBox(height: 12),
          ConsentPanel(
            saving: consent.saving,
            error: consent.error,
            onAgree: (marketing) => consent.agree(marketing: marketing),
          ),
        ],
        if (chat.turns.isEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final example in ChatText.examples)
                _exampleChip(example),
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
        // 무료를 다 썼거나 키가 틀렸으면(또는 "내 API 키"를 누르면) 키 칸을 엽니다
        if (signedIn && (keyOpen || chat.needKey)) ...[
          const SizedBox(height: 12),
          OwnKeyPanel(savedKey: chat.ownKey, onSave: chat.saveKey),
        ],
        const SizedBox(height: 16),
        const Text(ChatText.note, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted)),
        // 로그인했다면(동의 전이어도) 계정을 지울 수 있어야 합니다
        if (auth.status == AuthStatus.signedIn) ...[
          const SizedBox(height: 8),
          DeleteAccountPanel(controller: deleteAccount, token: auth.token ?? '', onDeleted: _signOut),
        ],
        // 개인정보 문서 링크: 로그인 없이 누구나 볼 수 있습니다
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              onPressed: () => _openDoc(privacyPolicy),
              child: const Text(ConsentText.policyLink, style: TextStyle(fontSize: 12)),
            ),
            TextButton(
              onPressed: () => _openDoc(consentDoc),
              child: const Text(ConsentText.consentLink, style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ],
    );
  }

  // 로그아웃 · 계정을 지운 뒤: 이 기기의 본인 Gemini 키도 지우고 로그아웃합니다.
  // 왜: 키는 계정이 아니라 기기에 남아서, 같은 폰으로 다음 사람이 로그인하면 앞사람 키로 묻게 됩니다.
  Future<void> _signOut() async {
    await chat.saveKey('');
    await auth.signOut();
  }

  void _openDoc(LegalDoc doc) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LegalScreen(doc: doc)));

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

  // 예시 질문: 웹처럼 각진 옅은 칸에 흐린 글씨 (로그인 전에는 눌리지 않음)
  Widget _exampleChip(String text) => InkWell(
    onTap: signedIn ? () => _submit(text) : null,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: AppColors.surface, border: Border.all(color: AppColors.line)),
      child: Text(text, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
    ),
  );

  // 웹의 어두운 남색 네모 버튼 (보내기 · 로그인)
  static final ButtonStyle _inkButton = FilledButton.styleFrom(
    backgroundColor: AppColors.ink,
    foregroundColor: AppColors.sand,
    disabledBackgroundColor: AppColors.muted.withValues(alpha: 0.7),
    disabledForegroundColor: AppColors.sand,
    shape: const RoundedRectangleBorder(),
  );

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
            listenable: Listenable.merge([chat, auth, consent, input]),
            builder: (context, _) => signedIn ? _inputRow() : _loginCard(),
          ),
        ],
      ),
    );
  }

  // 로그인 전 · 확인 중 · 설정 없음 · 서버 확인 실패 · 동의 전: 입력칸 대신 안내
  Widget _loginCard() {
    final Widget body;
    // 로그인은 됐고 동의만 남았거나 동의 상태를 못 읽은 경우
    if (gate == ChatGate.consent || gate == ChatGate.consentError) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: gate == ChatGate.consent
            ? const Text(ConsentText.composerNeedConsent, style: TextStyle(fontSize: 13))
            : Row(
                children: [
                  const Icon(Icons.error_outline, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('${ConsentText.checkFailed} — ${consent.error}', style: const TextStyle(fontSize: 13)),
                  ),
                  FilledButton(onPressed: consent.retry, child: const Text(ConsentText.retry)),
                ],
              ),
      );
    }
    switch (auth.status) {
      case AuthStatus.checking:
        body = const Row(
          children: [
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 8),
            Text(ChatText.loginChecking, style: TextStyle(color: AppColors.muted)),
          ],
        );
      case AuthStatus.signedOut:
        body = Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ChatText.loginTitle, style: TextStyle(fontWeight: FontWeight.w700)),
                  SizedBox(height: 2),
                  Text(ChatText.loginBody, style: TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              style: _inkButton,
              onPressed: auth.signIn,
              icon: const Icon(Icons.login, size: 16),
              label: const Text(ChatText.signIn),
            ),
          ],
        );
      default:
        body = Text(
          auth.status == AuthStatus.disabled ? ChatText.loginDisabled : ChatText.loginServerError,
          style: const TextStyle(fontSize: 13),
        );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: auth.status == AuthStatus.signedOut && auth.openFailed
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                body,
                const SizedBox(height: 8),
                const Text(ChatText.loginOpenFailed, style: TextStyle(fontSize: 12, color: AppColors.primary)),
              ],
            )
          : body,
    );
  }

  Widget _inputRow() {
    final quota = quotaLabel(chat.freeLeft, hasOwnKey: chat.ownKey.isNotEmpty);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 남은 무료 횟수 · 본인 키 사용 중 + 키 칸 열고 닫기 + 로그아웃
        // 칩이 남는 폭을 모두 쓰고, 그래도 좁으면 말줄임으로 줄어듭니다(버튼은 오른쪽 끝에 그대로).
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (quota.isEmpty) const SizedBox.shrink(),
            if (quota.isNotEmpty)
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.tile, borderRadius: BorderRadius.circular(AppRadius.pill)),
                  child: Text(
                    quota,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton.icon(
                  onPressed: () => setState(() => keyOpen = !keyOpen),
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  icon: const Icon(Icons.key, size: 14),
                  label: const Text(ChatText.keyButton),
                ),
                // 폰 폭에서 칩 글이 잘리지 않게 로그아웃은 아이콘으로 (이름은 툴팁 · 읽어 주기)
                IconButton(
                  onPressed: _signOut,
                  tooltip: ChatText.signOut,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.logout, size: 18),
                ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: input,
                maxLength: chatMaxText,
                textInputAction: TextInputAction.send,
                onSubmitted: _submit,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: AppColors.line)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: AppColors.line)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: AppColors.primary, width: 2)),
                  fillColor: AppColors.surface,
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
              style: _inkButton,
              onPressed: chat.sending || input.text.trim().isEmpty ? null : () => _submit(input.text),
              icon: const Icon(Icons.send, size: 16),
              label: const Text(ChatText.send),
            ),
          ],
        ),
      ],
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
