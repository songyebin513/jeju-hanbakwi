import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/app.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/consent.dart';
import 'package:jeju_hanbakwi/controllers/auth_controller.dart';
import 'package:jeju_hanbakwi/controllers/consent_controller.dart';
import 'package:jeju_hanbakwi/controllers/delete_account_controller.dart';
import 'package:jeju_hanbakwi/key_store.dart';
import 'package:jeju_hanbakwi/legal.dart';

import 'support.dart';

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

String _allText(LegalDoc doc) => [
  for (final s in doc.sections) ...[
    s.title,
    ...?s.body,
    ...?s.after,
    ...?s.items,
    if (s.table != null) ...[...s.table!.head, ...s.table!.rows.expand((r) => r)],
  ],
].join('\n');

Future<void> _pump(WidgetTester tester, FakeApi api) async {
  tester.view.physicalSize = const Size(400, 5200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    JejuApp(api: api, searchDelay: Duration.zero, auth: signedInAuth(api), keys: MemoryKeyStore()),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip(NavText.openMenu)); // 폰 폭에서는 챗봇 링크가 메뉴 판 안에 있습니다
  await tester.pumpAndSettle();
  await tester.tap(find.text('${ChatText.navLink} ↗'));
  await tester.pumpAndSettle();
}

void main() {
  group('chatGate: 챗봇 화면이 보여 줄 것', () {
    test('로그인 전 · 확인 중 · 설정 문제', () {
      expect(chatGate(AuthStatus.signedOut, ConsentStatus.idle), ChatGate.login);
      expect(chatGate(AuthStatus.checking, ConsentStatus.idle), ChatGate.checking);
      expect(chatGate(AuthStatus.disabled, ConsentStatus.idle), ChatGate.authProblem);
      expect(chatGate(AuthStatus.serverError, ConsentStatus.idle), ChatGate.authProblem);
    });

    test('로그인했어도 동의 전에는 챗봇을 쓸 수 없다', () {
      expect(chatGate(AuthStatus.signedIn, ConsentStatus.needed), ChatGate.consent);
      expect(chatGate(AuthStatus.signedIn, ConsentStatus.loading), ChatGate.checking);
      expect(chatGate(AuthStatus.signedIn, ConsentStatus.idle), ChatGate.checking);
      expect(chatGate(AuthStatus.signedIn, ConsentStatus.error), ChatGate.consentError);
    });

    test('동의했을 때만 ready, 로그아웃 상태에 이전 동의가 남아 있어도 열리지 않는다', () {
      expect(chatGate(AuthStatus.signedIn, ConsentStatus.agreed), ChatGate.ready);
      expect(chatGate(AuthStatus.signedOut, ConsentStatus.agreed), ChatGate.login);
    });
  });

  group('canAgree: 필수 항목을 모두 체크해야 동의', () {
    final required = [for (final i in consentItems) if (i.required) i.id];

    test('아무것도 · 필수 일부 · 선택만 체크하면 안 된다', () {
      expect(canAgree(consentItems, {}), isFalse);
      expect(canAgree(consentItems, {required.first: true}), isFalse);
      expect(canAgree(consentItems, {'marketing': true}), isFalse);
    });

    test('필수를 모두 체크하면 선택은 비워도 된다', () {
      expect(canAgree(consentItems, {for (final id in required) id: true}), isTrue);
    });

    test('필수 2개 · 선택 1개', () {
      expect(consentItems.where((i) => i.required), hasLength(2));
      expect(consentItems.where((i) => !i.required), hasLength(1));
    });
  });

  group('문서 문구', () {
    test('법률 검토 전 초안 안내 · 날짜 모양의 버전', () {
      expect(legalNotice, contains('법률 검토 전 초안'));
      expect(legalVersion, matches(RegExp(r'^\d{4}-\d{2}-\d{2}(\.\d+)?$')));
    });

    test('처리방침에 수집 항목 · 목적 · 보유 · 위탁 · 권리 · 문의처가 있다', () {
      final text = _allText(privacyPolicy);
      for (final word in ['이메일', '사용자 식별 번호', '챗봇 사용 기록', '이용 목적', '보유', 'Supabase', 'Gemini', '열람', '철회', '문의처']) {
        expect(text, contains(word));
      }
    });

    test('정해지지 않은 값은 자리표시자로 남아 있다(추측해서 채우지 않음)', () {
      final text = _allText(privacyPolicy) + _allText(consentDoc);
      expect(text, contains('문의처: songyebin513@gmail.com'));
      expect(text, isNot(contains('[문의 이메일')));
      expect(text, isNot(contains('부터 적용합니다')));
      expect(text, contains('송예빈(이하 "운영자")'));
      expect(text, contains('[개인정보 보호책임자 이름 · 연락처 — 정해 주세요]'));
    });

    test('동의서에 거부할 권리와 둘러보기는 그대로라는 것이 있다', () {
      final text = _allText(consentDoc);
      expect(text, contains('거부'));
      expect(text, contains('가게 둘러보기'));
    });
  });

  group('api_client: 동의', () {
    test('getConsent 는 토큰을 Bearer 로 GET 한다', () async {
      late http.Request seen;
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((req) async {
          seen = req;
          return _json({'version': legalVersion, 'agreed': false, 'marketing': false, 'agreed_at': null});
        }),
      );
      final consent = await api.getConsent('tok');
      expect(seen.method, 'GET');
      expect(seen.url.path, '/me/consent');
      expect(seen.headers['Authorization'], 'Bearer tok');
      expect(consent.agreed, isFalse);
    });

    test('putConsent 는 PUT 으로 버전과 선택 동의만 보낸다(사용자 ID 는 보내지 않음)', () async {
      late http.Request seen;
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((req) async {
          seen = req;
          return _json({'version': legalVersion, 'agreed': true, 'marketing': true, 'agreed_at': 'x'});
        }),
      );
      final consent = await api.putConsent('tok', legalVersion, marketing: true);
      expect(seen.method, 'PUT');
      expect(jsonDecode(seen.body), {'version': legalVersion, 'marketing': true});
      expect(seen.headers['Authorization'], 'Bearer tok');
      expect(consent.agreed, isTrue);
      expect(consent.marketing, isTrue);
    });

    test('버전이 다르면 서버의 409 문구를 그대로 오류로 낸다', () async {
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((req) async => _json({'detail': '문서가 바뀌었어요'}, 409)),
      );
      final error = await api.putConsent('tok', 'old', marketing: false).then<Object>((_) => '', onError: (e) => e);
      expect(error, isA<ApiException>());
      expect((error as ApiException).statusCode, 409);
      expect(error.message, '문서가 바뀌었어요');
    });
  });

  group('ConsentController', () {
    test('토큰이 없으면 묻지 않고, 로그인하면 동의 여부를 묻는다', () async {
      final api = FakeApi()..consentAgreed = false;
      final c = ConsentController(api: api);
      await c.setToken(null);
      expect(c.status, ConsentStatus.idle);
      expect(api.consentCalls, isEmpty);
      await c.setToken('tok');
      expect(c.status, ConsentStatus.needed);
      expect(api.consentCalls, ['tok']);
    });

    test('이미 동의했으면 agreed, 로그아웃하면 처음으로 돌아간다', () async {
      final api = FakeApi();
      final c = ConsentController(api: api);
      await c.setToken('tok');
      expect(c.status, ConsentStatus.agreed);
      await c.setToken(null);
      expect(c.status, ConsentStatus.idle);
    });

    test('서버 오류면 error 와 문구, 다시 시도하면 읽는다', () async {
      final api = FakeApi()..failConsent = true;
      final c = ConsentController(api: api);
      await c.setToken('tok');
      expect(c.status, ConsentStatus.error);
      expect(c.error, FakeApi.offline.message);
      api.failConsent = false;
      await c.retry();
      expect(c.status, ConsentStatus.agreed);
    });

    test('동의하면 현재 문서 버전과 선택 동의를 저장한다', () async {
      final api = FakeApi()..consentAgreed = false;
      final c = ConsentController(api: api);
      await c.setToken('tok');
      await c.agree(marketing: true);
      expect(api.putConsentCalls.single, (token: 'tok', version: legalVersion, marketing: true));
      expect(c.status, ConsentStatus.agreed);
      expect(c.saving, isFalse);
    });

    test('저장이 실패하면(409 등) 동의 전 그대로 두고 문구를 보여 준다', () async {
      final api = FakeApi()
        ..consentAgreed = false
        ..putConsentError = const ApiException('문서가 바뀌었어요', statusCode: 409);
      final c = ConsentController(api: api);
      await c.setToken('tok');
      await c.agree(marketing: false);
      expect(c.status, ConsentStatus.needed);
      expect(c.error, '문서가 바뀌었어요');
      expect(c.saving, isFalse);
    });
  });

  group('챗봇 화면', () {
    testWidgets('동의 전: 동의 화면과 안내만 있고 입력칸 · 예시는 잠기고, 서버 챗봇을 부르지 않는다', (tester) async {
      final api = FakeApi()..consentAgreed = false;
      await _pump(tester, api);
      expect(find.text(ConsentText.title), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text(ConsentText.composerNeedConsent), findsOneWidget);
      expect(api.quotaCalls, isEmpty); // 동의 전에는 무료 횟수도 묻지 않음
      await tester.tap(find.text(ChatText.examples.first));
      await tester.pumpAndSettle();
      expect(api.chatCalls, isEmpty);
    });

    testWidgets('필수 2개를 체크해야 버튼이 켜지고, 동의하면 입력칸이 열린다', (tester) async {
      final api = FakeApi()..consentAgreed = false;
      await _pump(tester, api);
      final button = find.widgetWithText(FilledButton, ConsentText.agree);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);

      final boxes = find.byType(CheckboxListTile);
      await tester.tap(boxes.at(0));
      await tester.pump();
      expect(tester.widget<FilledButton>(button).onPressed, isNull); // 필수 1개만

      await tester.tap(boxes.at(1));
      await tester.pump();
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

      await tester.tap(boxes.at(2)); // 선택 동의도 체크
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(api.putConsentCalls.single.marketing, isTrue);
      expect(find.text(ConsentText.title), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(api.quotaCalls, ['tok']); // 동의한 뒤에 무료 횟수를 물음
    });

    testWidgets('동의하지 않고 둘러보기: 저장하지 않고 안내만, 챗봇은 막힌 채', (tester) async {
      final api = FakeApi()..consentAgreed = false;
      await _pump(tester, api);
      await tester.tap(find.text(ConsentText.decline));
      await tester.pumpAndSettle();
      expect(find.text(ConsentText.declined), findsOneWidget);
      expect(api.putConsentCalls, isEmpty);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('동의 상태를 못 읽으면 오류 안내와 다시 시도, 누르면 다시 읽어 입력칸이 열린다', (tester) async {
      final api = FakeApi()..failConsent = true;
      await _pump(tester, api);
      expect(find.textContaining(ConsentText.checkFailed), findsOneWidget);
      api.failConsent = false;
      await tester.tap(find.text(ConsentText.retry));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('처리방침 · 동의서 링크로 문서 화면이 열리고 법률 검토 전 초안 안내가 맨 위에 있다', (tester) async {
      final api = FakeApi();
      await _pump(tester, api);
      await tester.ensureVisible(find.text(ConsentText.policyLink));
      await tester.tap(find.text(ConsentText.policyLink));
      await tester.pumpAndSettle();
      expect(find.text(privacyPolicy.title), findsWidgets);
      expect(find.text(legalNotice), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('계정 삭제', () {
    test('api: DELETE /me 를 토큰과 함께 보내고 204(본문 없음)여도 성공한다', () async {
      late http.Request seen;
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((req) async {
          seen = req;
          return http.Response('', 204);
        }),
      );
      await api.deleteMe('tok');
      expect(seen.method, 'DELETE');
      expect(seen.url.path, '/me');
      expect(seen.headers['Authorization'], 'Bearer tok');
    });

    test('api: 서버가 지우지 못하면(503) 서버 문구를 오류로 낸다', () async {
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((req) async => _json({'detail': '지우지 못했어요'}, 503)),
      );
      final error = await api.deleteMe('tok').then<Object>((_) => '', onError: (e) => e);
      expect((error as ApiException).statusCode, 503);
      expect(error.message, '지우지 못했어요');
    });

    test('컨트롤러: 누르면 확인 → 삭제하면 onDeleted 를 부르고 idle, 취소하면 idle', () async {
      final api = FakeApi();
      final c = DeleteAccountController(api: api);
      c.ask();
      expect(c.step, DeleteStep.confirm);
      c.cancel();
      expect(c.step, DeleteStep.idle);
      c.ask();
      var done = 0;
      await c.confirm('tok', () async => done++);
      expect(api.deleteCalls, ['tok']);
      expect(done, 1);
      expect(c.step, DeleteStep.idle);
    });

    test('컨트롤러: 실패하면 onDeleted 를 부르지 않고 오류 문구', () async {
      final api = FakeApi()..deleteError = const ApiException('지우지 못했어요', statusCode: 503);
      final c = DeleteAccountController(api: api);
      c.ask();
      var done = 0;
      await c.confirm('tok', () async => done++);
      expect(done, 0);
      expect(c.step, DeleteStep.error);
      expect(c.error, '지우지 못했어요');
    });

    testWidgets('화면: 동의 전에도 "계정 삭제"가 보이고, 확인 후 삭제하면 서버를 부르고 로그아웃된다', (tester) async {
      final api = FakeApi()..consentAgreed = false;
      await _pump(tester, api);
      await tester.ensureVisible(find.text(DeleteText.button));
      await tester.tap(find.text(DeleteText.button));
      await tester.pumpAndSettle();
      expect(find.text(DeleteText.title), findsOneWidget);
      expect(api.deleteCalls, isEmpty); // 확인 전에는 부르지 않음

      await tester.ensureVisible(find.text(DeleteText.confirm));
      await tester.tap(find.text(DeleteText.confirm));
      await tester.pumpAndSettle();
      expect(api.deleteCalls, ['tok']);
      expect(find.text(DeleteText.button), findsNothing); // 로그아웃돼 더는 보이지 않음
      expect(find.text(ChatText.loginTitle), findsOneWidget);
    });

    testWidgets('화면: 서버가 지우지 못하면 오류가 보이고 로그인은 그대로', (tester) async {
      final api = FakeApi()..deleteError = const ApiException('지우지 못했어요', statusCode: 503);
      await _pump(tester, api);
      await tester.ensureVisible(find.text(DeleteText.button));
      await tester.tap(find.text(DeleteText.button));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(DeleteText.confirm));
      await tester.tap(find.text(DeleteText.confirm));
      await tester.pumpAndSettle();
      expect(find.textContaining(DeleteText.failed), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget); // 계속 로그인 상태
    });
  });
}
