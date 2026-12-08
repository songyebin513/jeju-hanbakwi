# 스토어 배포 안내 (구글 플레이 · 앱 스토어)

> 비용·정책은 자주 바뀝니다. 아래 금액·기준은 작성 시점(2026-12) 알고 있는 내용이니 **신청 전에 각 공식 문서에서 다시 확인**하세요. 법률 검토 전 초안인 개인정보 문서와 마찬가지로, 실제 제출 전에 사람이 확인해야 합니다.

## 1. 한눈에 비교

| | 구글 플레이 (Android) | 앱 스토어 (iOS) |
|---|---|---|
| 개발자 등록비 | 한 번 25달러 | 해마다 99달러(한국 약 12만 9천 원) |
| 가입 조건 | 구글 계정, 본인 확인(개인은 신분증, 조직은 사업자 확인). 조직 계정은 D-U-N-S 번호 필요 | Apple ID(2단계 인증), 본인 확인. 조직은 D-U-N-S 번호·법인 확인 |
| 필요한 장비 | Windows·Mac·Linux 어디서나 빌드 가능 | **Mac + Xcode 필수** (Windows에서는 iOS 빌드·제출 불가) |
| 올리는 파일 | `.aab`(앱 번들) | Xcode/Transporter 로 `.ipa` 업로드 (App Store Connect) |
| 심사 | 보통 수 시간~며칠 | 보통 1~3일, 거절 잦음 |
| 이 저장소의 상태 | `android/` 있음 | **`ios/` 폴더가 아직 없음** |

개인 계정으로 구글 플레이에 처음 올리는 경우, **비공개 테스트(12명 이상의 테스터가 14일 연속 참여)를 마쳐야 정식 출시 신청**이 가능한 정책이 있었습니다(2023년 11월 이후 만든 개인 계정). 현재 기준을 Play Console 에서 확인하세요. 조직 계정은 면제입니다.

## 2. 이 앱이 아직 못 맞추는 것 (코드로 확인함)

스토어에 올리기 전에 해결해야 합니다. 우선순위 순.

1. ~~**계정 삭제 기능이 없음.**~~ → **2026-12-04 구현함**(서버 `DELETE /me`, 웹·앱 "계정 삭제" 버튼). 단 진짜 Supabase 에서의 삭제 확인과, 구글 플레이 양식에 넣을 **삭제 요청 웹 주소**(예: 웹에 안내 페이지)는 아직 남아 있습니다. 배경: 구글 로그인으로 계정이 만들어지는 앱은 애플(가이드라인 5.1.1(v))과 구글 플레이 모두 **앱 안에서 계정을 삭제하는 방법**을 요구합니다. 구글 플레이는 삭제 요청 웹 주소도 입력해야 합니다. 지금은 "문의로 삭제"뿐이라 거절될 가능성이 큽니다. → 서버에 `DELETE /me`(Supabase 사용자 삭제, 모든 테이블이 `on delete cascade`)와 웹·앱 버튼이 필요합니다. 새 기능이라 따로 진행하는 것을 권합니다.
2. **iOS 로그인 규칙.** 구글 같은 외부 로그인만 제공하면 애플은 "Apple로 로그인"(또는 같은 수준의 개인정보 보호를 하는 대안)을 요구해 왔습니다. 로그인이 챗봇 한 곳에만 쓰이므로, 로그인 없이 쓸 수 있는 부분이 많다는 점을 심사 메모에 적으면 도움이 되지만 보장되지는 않습니다.
3. **개인정보 처리방침 웹 주소(필수).** 두 스토어 모두 공개 URL 을 요구합니다. 웹의 `/privacy` 를 배포하면 되는데, 지금 문서는 자리표시자(운영자·문의처·시행일)가 남아 있고 "법률 검토 전 초안"입니다. **자리표시자를 채우고 검토한 뒤** 제출하세요.
4. **업로드 키 만들기.** `build.gradle.kts` 는 `android/key.properties` 가 있으면 그 키로, 없으면 디버그 키로 release 를 서명합니다(빌드 때 ⚠ 경고가 나옴). 디버그 키로 서명한 파일은 플레이가 받지 않습니다. → 업로드 키 만들기(아래 3-2).
5. **앱 이름 불일치.** 안드로이드 라벨은 "제주 한 바퀴", 서비스 이름은 JEJU EDIT 입니다(`AndroidManifest.xml`의 `android:label`, `lib/brand.dart`). 스토어 이름과 맞추세요.
6. **패키지명**이 `com.goldmagnet.jeju_hanbakwi` 입니다. **한 번 올리면 바꿀 수 없으니** 지금 정하세요.
7. **아이콘·스크린샷·소개글**이 필요합니다. 기본 Flutter 아이콘인지 확인하세요(`android/app/src/main/res/mipmap-*`).
8. 데이터 안전/개인정보 입력 양식(아래 4)에 적을 내용은 `docs/privacy-basis.md` 의 표를 그대로 쓰면 됩니다.

## 3. 구글 플레이 튜토리얼

### 3-1. 계정
1. https://play.google.com/console 에서 개발자 계정 등록 → 25달러 결제 → 본인(또는 조직) 확인.
2. 앱 만들기: 이름, 기본 언어(한국어), 앱/게임, 무료/유료(**무료 → 유료 전환은 불가**).

### 3-2. 업로드 키와 서명 (한 번만)
```powershell
keytool -genkey -v -keystore $env:USERPROFILE\jeju-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
- `.jks` 와 비밀번호는 **저장소에 올리지 않고 안전한 곳에 백업**합니다. 잃어버리면 업데이트가 어려워집니다.
- `android/key.properties.example` 을 `android/key.properties`(git 제외) 로 복사해 `storePassword`, `keyPassword`, `storeFile` 을 채웁니다. `build.gradle.kts` 가 이 파일을 읽어 release 를 서명합니다. 공식: https://docs.flutter.dev/deployment/android
- 확인: 빌드 때 "디버그 키로 서명합니다" 경고가 **안 나오면** 업로드 키로 서명된 것입니다.
- 플레이 앱 서명(Play App Signing)을 켜면 구글이 최종 키를 보관합니다(기본).

### 3-3. 빌드
`app/env.json` 의 `API_URL` 을 **배포한 서버 주소**로 바꾸고(`SUPABASE_URL`, `SUPABASE_ANON_KEY` 포함. 공개 키만, 비밀 키는 절대 넣지 않음):
```powershell
flutter build appbundle --release --dart-define-from-file=env.json
```
결과: `build/app/outputs/bundle/release/app-release.aab`. 올릴 때마다 `pubspec.yaml` 의 `version: 1.0.0+1` 에서 `+` 뒤 숫자(빌드 번호)를 올려야 합니다.

### 3-4. Play Console 에서 채울 것
- 스토어 등록정보: 앱 이름, 짧은 설명(80자), 자세한 설명, 아이콘 512×512, 대표 이미지 1024×500, 폰 스크린샷 2장 이상.
- **개인정보처리방침 URL**.
- **데이터 보안(Data safety)**: 수집 항목(이메일, 사용자 ID, 앱 활동), 목적, 제3자 공유(Google Gemini), 전송 중 암호화(HTTPS), **삭제 요청 방법**.
- 앱 콘텐츠: 광고 여부(없음), 콘텐츠 등급 설문, 타겟 연령(만 13세 미만 제외 권장), 위치 권한 사용 설명(챗봇 "내 위치 쓰기"가 위치 권한을 쓰면 용도 신고).
- 대상 API 수준: 신규 앱은 해마다 올라가는 최소 `targetSdkVersion` 을 맞춰야 합니다. Flutter 를 최신으로 두면 대체로 충족하지만 Play Console 경고를 확인하세요.

### 3-5. 테스트 → 출시
내부 테스트(즉시, 100명) → 비공개 테스트(개인 계정은 위 12명·14일 조건) → 프로덕션 신청 → 심사.

## 4. 앱 스토어(iOS) 튜토리얼

1. **Mac 준비**: Xcode 설치. Mac 이 없으면 클라우드 빌드(Codemagic 등)를 쓸 수 있지만 계정·서명은 그대로 필요합니다(외부 서비스라 쓰기 전에 따로 상의).
2. https://developer.apple.com/programs 에서 가입(99달러/년). 승인에 하루~며칠 걸릴 수 있습니다.
3. 이 저장소에 `ios/` 가 없으므로 `app/` 에서 `flutter create --platforms=ios .` 로 만든 뒤, 로그인 되돌아오기 주소(`jejuhanbakwi://login-callback`)를 `ios/Runner/Info.plist` 의 URL Types 에 등록하고 Supabase Redirect URL 에도 넣어야 합니다.
4. Xcode 에서 Bundle Identifier 설정, 팀 선택, Signing 자동 관리.
5. https://appstoreconnect.apple.com 에서 앱 레코드 생성(이름, 번들 ID, SKU).
6. 빌드·업로드: `flutter build ipa --release --dart-define-from-file=env.json` → Xcode Organizer 또는 Transporter 로 업로드.
7. TestFlight 로 내부 테스트 → 심사 제출.
8. 입력할 것: 스크린샷(필수 기기 크기별), 설명, 키워드, **개인정보처리방침 URL**, **앱 개인정보 보호(Privacy Nutrition Label)**, 심사용 안내(로그인 방법·테스트 계정이 필요하면 그 계정), 위치 권한 사용 문구(`NSLocationWhenInUseUsageDescription`), 연령 등급.
9. 자주 거절되는 이유: 계정 삭제 없음, 로그인 방식 규정, 개인정보 문서·라벨 불일치, 웹 사이트를 감싼 것처럼 보이는 앱(이 앱은 네이티브 UI 라 해당 없음), 심사자가 쓸 수 없는 로그인.

## 5. 이 저장소에서 할 일 순서(제안)

1. 개인정보 문서 자리표시자 채우고 법률 검토 → 웹 `/privacy` 배포(공개 URL 확보)
2. ~~계정 삭제 기능~~ 구현함 → 진짜 Supabase 로 삭제 확인, 플레이용 삭제 안내 웹 주소 준비
3. 앱 이름·패키지명·아이콘·소개글 확정
4. 안드로이드: 업로드 키 → 서명 설정 → `.aab` → 비공개 테스트 → 출시
5. iOS: 계정·Mac 준비 → `ios/` 생성 → 로그인 규칙 대응 → TestFlight → 심사
