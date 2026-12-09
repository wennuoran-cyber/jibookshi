# AGENTS.md — GAI3008 기말 프로젝트: 실제로 동작하는 Flutter 앱 v2.0

## 목적
이 프로젝트는 중간고사 UI 프로토타입(`MeetBooks v2 · 鸡 book 失`)을 한·영 크로스 랭귀지 독서 및 일정 관리 풀스택 Flutter 앱(v2.0)으로 고도화한 개인 프로젝트이다.
기준 문서: 응용모바일프로그래밍(GAI3008-01) 기말 프로젝트 가이드라인 v2.3 (2026-12-03).

## 기술 스택 및 규칙 (MUST)
- **언어 구성**: UI 인터페이스(메뉴, 설정, 독서 계획·통계)는 **한국어(Korean)** 중심, 도서 본문 및 단어장 원문은 **영어(English)** 원서 콘텐츠로 구성한다.
- **상태관리**: `Provider` (`ChangeNotifierProvider` in `lib/providers/reading_provider.dart`)를 사용해 책장 분류·즐겨찾기, 페이지 책갈피, 읽기 여백 표시, 하이라이트·메모, 단어장 및 날짜별 독서 통계를 전역 동기화한다.
- **서버 연동**: 로컬 `json-server`(`mock_server/db.json`, `http://localhost:3000` / Android `http://10.0.2.2:3000`)와 `GET`, `POST`, `PATCH`, `DELETE` 메서드로 실제 데이터를 주고받는다. (Firebase 미사용)
- **비동기 처리 및 3상태**: 모든 네트워크 요청은 `async/await` 및 `Future.wait`로 처리하며, 로딩·오류·빈 상태를 모두 구현한다.
- **입력 검증**: 새 도서/분류 추가, 독서 메모 작성(300자 이내 비어있지 않음 검증), 날짜별 독서 계획 추가 시 `Form` + `TextFormField(validator)`를 적용한다.

## v3.0 변경 규칙
- 데이터 저장은 **로컬 우선**: `LocalStore`(shared_preferences) 가 주 DB, `ApiService`/json-server 는 선택 동기화.
- UI 문구는 반드시 `ReadingProvider.t('key')` 를 사용 (ko/zh/en/ja 4개 언어 동시 등록, `lib/l10n.dart`).
