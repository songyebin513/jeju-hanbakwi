// 개인정보 처리방침 · 수집·이용 동의서의 문구. 웹의 web/src/lib/legal.ts 와 같은 내용입니다.
// 문서를 고치면 웹 · 앱 · 서버(api/services/consent.py)의 버전을 함께 올립니다. 근거는 docs/privacy-basis.md.
// 정해지지 않은 값(보호책임자 등)은 대괄호 자리표시자로 남겨 둡니다. (추측해서 채우지 않음)
// 운영자 이름 · 문의처는 운영자가 정해 준 값. 시행일은 아직 비워 두어 "~부터 적용" 문장 없이 버전만 적습니다(웹과 같음).

/// 서버의 CONSENT_VERSION 과 같아야 합니다. 다르면 서버가 저장을 거절(409)합니다.
const String legalVersion = '2026-12-04.2';

const String legalNotice = '법률 검토 전 초안입니다. 법률 자문이 아니며, 실제로 운영하기 전에 전문가의 검토를 받아야 해요.';

class LegalTable {
  const LegalTable({required this.head, required this.rows});
  final List<String> head;
  final List<List<String>> rows;
}

/// 보이는 순서: body → table → after(표 아래 글) → items
class LegalSection {
  const LegalSection({required this.title, this.body, this.table, this.after, this.items});
  final String title;
  final List<String>? body;
  final LegalTable? table;
  final List<String>? after;
  final List<String>? items;
}

class LegalDoc {
  const LegalDoc({required this.title, required this.sections});
  final String title;
  final List<LegalSection> sections;
}

/// 동의 화면의 동의 항목. required 는 하나라도 체크하지 않으면 동의를 저장할 수 없습니다.
class ConsentItem {
  const ConsentItem({required this.id, required this.required, required this.title, required this.summary});
  final String id; // collect · transfer · marketing
  final bool required;
  final String title;
  final List<String> summary;
}

const LegalDoc privacyPolicy = LegalDoc(
  title: '개인정보 처리방침',
  sections: [
    LegalSection(
      title: '1. 이 방침에 대해',
      body: [
        '송예빈(이하 "운영자")는 JEJU EDIT(이하 "서비스")를 이용하는 분의 개인정보를 소중히 다루고, 아래와 같이 처리합니다.',
        '가게를 둘러보는 것은 로그인 없이 할 수 있고, 이때는 개인정보를 받지 않습니다. 구글 로그인은 챗봇을 쓸 때만 필요합니다.',
      ],
    ),
    LegalSection(
      title: '2. 수집하는 항목과 방법',
      table: LegalTable(
        head: [
          '구분',
          '항목',
          '언제 · 어떻게',
          '필수 여부',
        ],
        rows: [
          [
            '구글 로그인',
            '이메일 주소, 사용자 식별 번호(자동으로 만들어지는 번호)',
            '구글로 로그인할 때 로그인 서비스(Supabase)가 받아 보관',
            '필수',
          ],
          [
            '챗봇 사용 기록',
            '사용자 식별 번호, 서버 키로 답한 번인지 여부, 사용한 시각',
            '챗봇에 한 번 물을 때마다 한 줄 저장',
            '필수',
          ],
          [
            '동의 기록',
            '동의한 문서 버전, 동의한 시각, 선택 동의 여부',
            '동의 화면에서 동의할 때 저장',
            '필수',
          ],
        ],
      ),
      after: [
        '구글 로그인을 할 때 로그인 서비스(Supabase)는 구글 계정의 이름 · 프로필 사진 같은 공개 프로필 정보를 함께 받아 보관할 수 있습니다. 서비스 코드는 이 값을 읽거나 쓰지 않습니다.',
        '아래 정보는 서버에 저장하지 않습니다.',
      ],
      items: [
        '챗봇에 보낸 질문과 챗봇의 답: 답을 만들기 위해 Google(Gemini)에 보내지만 우리 DB 에는 남기지 않습니다. 그래서 질문에 이름 · 연락처 같은 개인정보를 쓰지 말아 주세요.',
        '"내 위치 쓰기"로 보낸 위치: 거리를 재는 데만 쓰고 저장하지 않습니다. Google(Gemini)에는 좌표 대신 "내 위치에서 몇 km"만 보냅니다.',
        '내 Gemini API 키: 이용자의 기기(브라우저 · 앱)에만 저장합니다. 서버는 그 키로 Google 에 묻는 동안에만 쓰고 저장하지 않습니다.',
      ],
    ),
    LegalSection(
      title: '3. 이용 목적',
      items: [
        '로그인한 분이 누구인지 확인하고 챗봇을 쓰게 하기 위해',
        '무료 3번 제한과 1분에 5번 제한을 지키고 마구잡이 호출을 막기 위해 (챗봇 사용 기록)',
        '어떤 문서에 언제 동의했는지 증명하기 위해 (동의 기록)',
        '선택 동의를 한 경우에 한해 새 소식을 알리기 위해. 지금은 보내는 기능이 없고, 보내게 되면 동의한 분께만 보냅니다.',
      ],
    ),
    LegalSection(
      title: '4. 보유 · 이용 기간',
      body: [
        '이용자가 삭제를 요청하거나 서비스를 그만두는 때까지 보유하고, 요청을 받으면 지체 없이 파기합니다. 계정을 지우면 이메일 · 챗봇 사용 기록 · 동의 기록이 함께 지워지도록 만들어 두었습니다.',
        '법령에 따라 따로 보관해야 하는 정보는 현재 없습니다. (법률 검토 때 확인이 필요합니다)',
        '삭제는 웹 · 앱의 챗봇 화면 맨 아래 "계정 삭제" 버튼으로 직접 할 수 있고, 되돌릴 수 없습니다. 아래 문의처로 요청해도 됩니다.',
      ],
    ),
    LegalSection(
      title: '5. 처리 위탁 · 국외 이전 · 제3자 제공',
      body: [
        '운영자는 개인정보를 제3자에게 팔거나 광고 목적으로 제공하지 않습니다. 서비스를 운영하려고 아래 업체의 서비스를 씁니다.',
      ],
      table: LegalTable(
        head: [
          '받는 곳',
          '맡기는 일 · 보내는 정보',
          '위치',
        ],
        rows: [
          [
            'Supabase',
            '구글 로그인, 이메일 · 사용자 식별 번호 · 챗봇 사용 기록 · 동의 기록 저장',
            '[Supabase 프로젝트 지역 — 확인해 주세요]',
          ],
          [
            'Google LLC (Google 로그인)',
            '로그인 본인 확인',
            '미국 등 (Google 의 방침을 따름)',
          ],
          [
            'Google LLC (Gemini API)',
            '챗봇 답을 만들기 위해 이용자가 쓴 질문 글과 추천 후보 가게 정보를 전송. 이메일 · 사용자 식별 번호는 보내지 않음',
            '미국 등 (Google 의 방침을 따름)',
          ],
          [
            'Vercel',
            '웹 · 서버를 실행하는 데 쓰는 배포 서비스. 접속 기록(IP 주소 등)이 남을 수 있음',
            '[배포 지역 — 확인해 주세요]',
          ],
        ],
      ),
      after: [
        'Google(Gemini)로 보내는 정보가 Google 의 서비스 개선에 쓰일 수 있는지는 Google 의 약관과 이용자가 쓰는 키(서버 키 · 본인 키)의 요금 구분에 따라 달라질 수 있습니다. 이 부분은 법률 검토 전에 확인이 필요합니다.',
      ],
    ),
    LegalSection(
      title: '6. 파기 절차와 방법',
      body: [
        '보유 기간이 끝나거나 삭제 요청을 받으면 DB 에서 해당 줄을 지웁니다. 지운 정보는 복구하지 않습니다.',
      ],
    ),
    LegalSection(
      title: '7. 이용자의 권리',
      items: [
        '언제든지 내 개인정보를 보여 달라고(열람), 고쳐 달라고(정정), 지워 달라고(삭제), 쓰지 말라고(처리 정지) 요청할 수 있습니다.',
        '동의를 철회할 수 있습니다. 필수 동의를 철회하면 챗봇을 쓸 수 없습니다. 선택 동의는 철회해도 챗봇 이용에 영향이 없습니다.',
        '필수 동의의 철회는 "계정 삭제" 버튼으로 직접 할 수 있습니다. 선택 동의의 변경과 그 밖의 열람 · 정정 · 처리 정지 요청은 화면에 기능이 없어 아래 문의처로 요청해 주세요.',
        '동의하지 않아도 가게 둘러보기는 그대로 쓸 수 있습니다.',
      ],
    ),
    LegalSection(
      title: '8. 안전하게 지키기 위한 조치',
      items: [
        'DB 는 화면(웹 · 앱)의 공개 키로는 읽거나 쓸 수 없고, 비밀 키를 가진 서버만 접근합니다.',
        '비밀 키는 서버 설정에만 두고 화면 코드에 넣지 않습니다.',
        '로그인이 필요한 요청은 서버가 토큰을 로그인 서비스에 물어 확인하고, 그 토큰의 주인 번호로만 정보를 읽고 씁니다.',
      ],
    ),
    LegalSection(
      title: '9. 만 14세 미만',
      body: [
        '만 14세 미만 아동의 개인정보는 받지 않으며, 만 14세 미만은 구글 로그인으로 챗봇을 쓸 수 없습니다. [법률 검토 때 확인이 필요합니다]',
      ],
    ),
    LegalSection(
      title: '10. 기기에 저장되는 것',
      items: [
        '로그인 상태를 유지하려고 로그인 서비스(Supabase)가 로그인 정보를 기기에 둡니다(웹은 브라우저 저장소, 앱은 암호화 저장소). 로그아웃하면 지워집니다.',
        '내 Gemini API 키를 저장하면 그 기기에만 남습니다(웹은 그 탭에만, 앱은 암호화 저장소). 로그아웃하면 함께 지워지고, 웹은 탭을 닫아도 지워집니다.',
      ],
    ),
    LegalSection(
      title: '11. 문의처',
      body: [
        '개인정보 보호책임자: [개인정보 보호책임자 이름 · 연락처 — 정해 주세요]',
        '문의 · 열람 · 삭제 요청: songyebin513@gmail.com',
        '개인정보 침해 신고나 상담은 개인정보침해신고센터(privacy.kisa.or.kr, 국번 없이 118)에서도 받을 수 있습니다.',
      ],
    ),
    LegalSection(
      title: '12. 방침의 변경',
      body: [
        '문서 버전 2026-12-04.2',
        '내용이 바뀌면 문서 버전을 올리고, 이미 동의한 분께는 다음 로그인 때 바뀐 문서에 다시 동의를 받습니다.',
      ],
    ),
  ],
);

const List<ConsentItem> consentItems = [
  ConsentItem(
    id: 'collect',
    required: true,
    title: '개인정보 수집 · 이용에 동의합니다',
    summary: [
      '항목: 이메일 주소, 사용자 식별 번호, 챗봇 사용 기록(언제 · 무료 여부), 동의 기록',
      '목적: 로그인 확인, 챗봇 이용, 무료 횟수 · 1분 제한 관리, 동의 증명',
      '보유 기간: 삭제를 요청하거나 서비스를 그만두는 때까지 (요청하면 지체 없이 파기)',
    ],
  ),
  ConsentItem(
    id: 'transfer',
    required: true,
    title: '챗봇 질문의 Google(Gemini) 전송 · 처리 위탁에 동의합니다',
    summary: [
      '챗봇에 쓴 질문 글이 답을 만들려고 Google(Gemini)에 전송됩니다. 이메일 · 사용자 식별 번호는 보내지 않아요.',
      '로그인 · 사용 기록은 Supabase 에 저장됩니다.',
      '질문에 이름 · 연락처 같은 개인정보는 쓰지 말아 주세요.',
    ],
  ),
  ConsentItem(
    id: 'marketing',
    required: false,
    title: '새 소식 안내 받기에 동의합니다 (선택)',
    summary: [
      '서비스의 새 소식을 이메일로 알려 드려요. 지금은 보내는 기능이 없고, 동의한 분께만 보냅니다.',
      '동의하지 않아도 챗봇을 쓸 수 있어요.',
    ],
  ),
];

const LegalDoc consentDoc = LegalDoc(
  title: '개인정보 수집 · 이용 동의서',
  sections: [
    LegalSection(
      title: '1. 동의가 필요한 이유',
      body: [
        '챗봇은 구글 로그인으로 사용자를 확인하고, 사람마다 무료 3번 · 1분에 5번 제한을 지키기 위해 사용 기록을 남깁니다. 그래서 아래 개인정보를 받아야 합니다.',
      ],
    ),
    LegalSection(
      title: '2. [필수] 개인정보 수집 · 이용',
      table: LegalTable(
        head: [
          '항목',
          '목적',
          '보유 기간',
        ],
        rows: [
          [
            '이메일 주소, 사용자 식별 번호',
            '로그인 확인 · 챗봇 이용',
            '삭제 요청 또는 서비스 종료 때까지',
          ],
          [
            '챗봇 사용 기록 (사용자 식별 번호, 무료 여부, 시각)',
            '무료 3번 · 1분 5번 제한 관리',
            '삭제 요청 또는 서비스 종료 때까지',
          ],
          [
            '동의 기록 (문서 버전, 시각, 선택 동의 여부)',
            '동의 증명',
            '삭제 요청 또는 서비스 종료 때까지',
          ],
        ],
      ),
    ),
    LegalSection(
      title: '3. [필수] 챗봇 질문의 Google(Gemini) 전송 · 처리 위탁',
      body: [
        '챗봇에 쓴 질문 글과 추천 후보 가게 정보가 답을 만들려고 Google LLC(Gemini API)에 전송됩니다. 이메일 · 사용자 식별 번호는 보내지 않고, 우리 DB 에도 질문 내용을 남기지 않습니다.',
        '로그인 정보 · 사용 기록 · 동의 기록은 Supabase 에 저장됩니다. 받는 곳과 위치는 개인정보 처리방침 5번을 보세요.',
      ],
    ),
    LegalSection(
      title: '4. [선택] 새 소식 안내 받기',
      body: [
        '이메일로 새 소식을 알려 드립니다. 지금은 보내는 기능이 없고, 선택 동의한 분께만 보냅니다. 동의하지 않아도 불이익이 없습니다.',
      ],
    ),
    LegalSection(
      title: '5. 동의를 거부할 권리와 불이익',
      items: [
        '동의를 거부할 수 있습니다. 필수 항목에 동의하지 않으면 챗봇을 쓸 수 없습니다.',
        '가게 둘러보기(목록 · 검색 · 지역 지도 · 근처 가게)는 동의하지 않아도 그대로 쓸 수 있습니다.',
        '동의한 뒤에도 "계정 삭제" 버튼으로 철회할 수 있고, 문의처로 요청해도 됩니다.',
      ],
    ),
    LegalSection(
      title: '6. 문서 버전',
      body: [
        '문서 버전 2026-12-04.2. 문의처: songyebin513@gmail.com',
      ],
    ),
  ],
);
