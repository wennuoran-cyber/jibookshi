# 🐥 물실호BOOK · MeetBooks (v4.1 Release)

**좋은 기회를 놓치지 마세요**

## 1. 앱 소개 (Abstract)
- 앱 이름: 물실호BOOK (MeetBooks)
- 한 줄 목적: 영어 원서를 흐름을 끊지 않고 읽고, 모르는 단어를 바로 저장하며, 매일 읽은 책과 독서 시간을 기록해 꾸준한 습관을 만드는 미니멀 독서·학습 앱
- 지원 언어: 한국어 · 简体中文 · English · 日本語
- 스크린샷: (작성 필요: 책장 / 리더 / 통계·계획 화면 3장)

## 2. 문제와 목적 (Introduction)
- 누구의 어떤 순간: 영어 원서를 혼자 읽다가 모르는 단어를 만나 사전을 보러 다른 앱으로 넘어가는 순간, 읽던 흐름이 끊깁니다. 또 매일 어떤 책을 읽었는지 기록하고 싶습니다.
- 근거: 샤오훙수(RedNote)의 Kindle 사용자 후기에서 "Kindle의 유일한 단점은 독서 시간을 통계로 볼 수 없다는 것"이라는 의견을 확인했습니다. 그렇다고 전자책 기기를 탈옥(루팅)하고 싶지는 않다는 내용이었습니다.
- 성공 판단 기준: 독서 시간이 자동으로 통계에 쌓이고, 매일 기록이 이어져 규칙적인 출석(체크)이 만들어진다.

## 3. 사용 기술 (Background)
| 기술 | 사용한 곳 |
|---|---|
| Future · async/await | 서버 통신, 로컬 저장 |
| Stateless · Stateful 구분 | Stateful: `BookshelfScreen` · `ReaderScreen` · `PlanStatsScreen` · `SettingsScreen`(상태가 바뀌는 화면) / Stateless: `ChickMascot` · `DarkPatternLab`(보여주기만 하는 위젯) |
| Form · 입력 검증 | 설정 화면의 하루 목표(1~600만 저장) |
| FutureBuilder | 설정 화면의 서버 계획 목록(로딩 · 오류 · 빈 · 데이터) |
| Provider | `ReadingProvider` — 여러 화면이 같은 상태를 공유 |
| json-server | 독서 계획 읽기·쓰기·삭제, 독서 통계 읽기·쓰기 |
| shared_preferences | 오프라인 저장 |

## 4. 설계와 구현 (Architecture & Implementation)
### 시스템 구조
```mermaid
flowchart LR
    U[사용자] --> S[화면 6개 + 팝업 1개]
    S --> P[ReadingProvider]
    P --> L[(shared_preferences)]
    P -->|GET POST PATCH DELETE| J[(json-server db.json)]
```

### 데이터 흐름
1. 앱 시작 → 로컬 데이터를 먼저 불러와 화면에 표시
2. 서버가 켜져 있으면 계획·통계를 합쳐 동기화 (연결 실패 시 조용히 로컬만 사용)
3. 계획 추가·수정·삭제와 독서 기록은 로컬에 저장한 뒤 서버에 보냄

### 화면 구성
서재(책장) → 리더 → 단어장 → 통계·계획 → 다크패턴 비교 → 설정, 그리고 책 가져오기 팝업

## 5. 검증과 고찰 (Results & Discussion)
### 5-1. 실기기 결과
- 기기: 삼성 Galaxy Z Flip3 (Android 15)
- 설치 사진 · 30초 데모 영상: (작성 필요: 파일 이름, 실제 설치 후 촬영)

### 5-2. 화면 상태 (로딩 · 오류 · 빈 상태 · 데이터 있음)
- 로딩: 초기화 또는 서버 동기화 중 (데이터가 없으면 안내 카드, 있으면 얇은 진행 막대)
- 오류: 서버 연결 실패. 저장된 데이터가 없으면 `다시 시도` 카드, 있으면 상단 안내 배너
- 빈 상태: 저장된 계획·기록이 없을 때 안내와 추가 버튼
- 데이터 있음: 달력과 일정·통계 본문

### 5-3. 사용자 리뷰와 반영
| 사용자 | 받은 의견 | 처리 (반영 / 보류 / 안 함) | 이유 |
|---|---|---|---|
| 사용자 A | (작성 필요) | | |
| 사용자 B | (작성 필요) | | |

실명과 연락처는 적지 않습니다.

### 5-4. 다크패턴 예시 (미리 체크된 선택)
`독서 계획` 탭 맨 아래 `다크패턴 비교` 섹션에서 좌우 비교로 확인합니다. 오른쪽 위 종 아이콘을 누르면 바로 펼쳐집니다.

| | 다크패턴 예시 | 정직한 디자인 |
|---|---|---|
| 체크 상태 | 미리 체크됨 | 체크 해제 |
| 글씨 | 옅은 회색 작은 글씨 | 또렷한 글씨, "(선택)" 표시 |

- 무엇이 사용자를 속이나: ① 기본값 효과: 미리 체크해 사용자 대신 선택해 버립니다. ② 작은 글씨와 낮은 대비로 무엇에 동의하는지 보이지 않게 합니다.
- 데모 전용: 실제 기기 캘린더에 접근하지 않고, 데이터를 저장하거나 전송하지 않습니다. `저장`을 누르면 `데모 결과: 기기 캘린더 동기화 = ON/OFF`만 표시됩니다.

### 5-5. 알려진 한계
오프라인에서 삭제한 계획은 다음 온라인 동기화 때 서버에서 복원됩니다. 오프라인 중의 수정은 서버 기준으로 덮어써집니다.

## 6. 실행 방법
### 로컬 실행
```bash
flutter create --project-name meetbooks_v2 .
flutter pub get
flutter run -d chrome
```

### json-server 읽기/쓰기
```bash
cd mock_server && npm install && npm start
adb reverse tcp:3000 tcp:3000   # Android 실기기 / 에뮬레이터
```
- iOS 실기기: `flutter run --dart-define=API=http://PC의_IP:3000`
- `flutter create` 실행 후 `android/app/src/main/AndroidManifest.xml`에 추가합니다.
  - `<uses-permission android:name="android.permission.INTERNET"/>` (release 빌드에 필요)
  - `<application>` 태그 속성 `android:usesCleartextTraffic="true"`
- iOS는 `Info.plist`의 `NSAppTransportSecurity`에서 `NSAllowsArbitraryLoads`를 true로 설정합니다.

### Android 설치 파일(APK)
```bash
flutter build apk --release
```
`build/app/outputs/flutter-apk/app-release.apk`를 Android 폰에 설치합니다. 서버 없이도 오프라인으로 실행되며, 서버 동기화는 PC에서 json-server가 켜져 있을 때만 됩니다.

## 7. 참고 자료와 AI 사용 기록 (References)
- 참고한 문서: Flutter 공식 문서, 수업 자료(GAI3008-01)
- AI 도구: Claude
- 받아들임: 내가 손으로 그린 페이지 UI의 개성 있는 디자인을 바탕으로 한 화면 다듬기·최적화, 테마 마스코트(병아리) 디자인, 다크패턴 예시 화면
- 고침: UX 설계 부분과 샘플 내용을 직접 수정했습니다.
- 버림: (작성 필요: AI 제안 중 쓰지 않은 것 1개)
