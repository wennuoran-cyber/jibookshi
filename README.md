# 🐥 鸡 book 失 (MeetBooks v2.0)

**읽던 흐름을 끊지 않고, 영문 원서 문맥 이해와 독서 습관까지 잇는 한·영 미니멀 독서 앱**

GAI3008-01 응용모바일프로그래밍 기말 프로젝트 · 최종 릴리스 태그: `v2.0`

| 항목 | 내용 |
|---|---|
| 작성자 | WEN NUORAN (2025106121) |
| 기술 스택 | Flutter · Dart, Provider, json-server (REST CRUD), Git · GitHub |
| 마스코트 콘셉트 | **鸡 book 失 (기불가실 / 机不可失)** — 2D 플랫 병아리 캐릭터 UI |

## 1. 핵심 기능 요약
1. **내 서재 & 사용자 정의 분류 (`BookshelfScreen`)**:
   - 한국어 UI + 영어 원서 도서(`The Little Prince`, `The Three-Body Problem` 등) 구성.
   - 도서 표지 우측 상단 별표(`★`)로 전체 도서 즐겨찾기(`즐겨찾기` 카테고리 자동 연동), 좌측 상단 `≡` 메뉴에서 `+ 새 분류 추가하기`로 사용자 정의 책장 생성 가능.
   - `단어장 모아보기`에서 저장된 영단어를 클릭하면 해당 도서·챕터 원문 위치로 즉시 이동(`원문 위치 >`).
   - 하단 중앙 `+` 버튼 클릭 시 반원형 부채꼴 추가 메뉴 전개.
2. **미니멀 영문 독서 뷰어 (`ReaderScreen`)**:
   - 우측 상단 **하트를 안고 있는 병아리** 아이콘으로 현재 읽고 있는 페이지(챕터) 책갈피 저장/해제.
   - 페이지 **좌측 하단**에 배터리(`88%`), 진행률(`%`), 실시간 독서시간(`m s`)을 나란히 표시(설정에서 개별 ON/OFF 가능).
   - 텍스트 선택 시 나타나는 하이라이트·AI사전·노트 플로팅 바는 바깥 영역 아무 곳이나 탭하면 즉시 닫힘.
3. **월별 이동 가능한 병아리 머리 캘린더 (`PlanStatsScreen`)**:
   - **독서 통계** 및 **독서 계획** 탭 모두 상단 좌우 화살표(`<` / `>`)로 `2026년 10월 · 11월 · 12월` 자유 이동 가능.
   - 통계 화면에서 각 날짜를 클릭하면 하단 `독서 상세` 카드의 도서별 독서 시간(분)이 해당 날짜 기록에 맞춰 실시간 갱신.

## 1-2. v3.0 업그레이드 요약
1. 划词 툴바 극简: 현재 언어 한 가지로만 표시, 형광펜/물결선/밑줄은 아이콘 버튼만.
2. 한국어 · 中文 · EN · 日本語 실시간 전환 (책장 ≡ 메뉴 상단의 🌐 캡슐, 통계 화면 우상단 🌐).
3. AI 사전 이중 풀이: ① 단어 본뜻(발음·품사·정의) ② 문맥 해설. 저장 시 본뜻+문맥+책·챕터를 함께 보관.
4. 단어장: 책별 접이식 목록, 스크롤, `전체 단어장 크게 보기` 전체 화면(필터·검색·看词忆义·원문 위치).
5. 戴眼镜 小鸡 슬라이더 旋钮(`ChickThumbShape`) + 실제 배터리·진행률·독서시간.
6. 오프라인 우선: shared_preferences 가 주 DB, json-server 는 선택 동기화.
7. 추가: 스플래시, 이전/다음 챕터, 챕터 내 검색, 삭제/수정 전반, 연속 독서·일일 목표 링, 햅틱, SafeArea.

## 2. 실행 방법

### (선택) 터미널 1 — json-server
```bash
cd mock_server && npm install && npm start
```

### Flutter 앱
```bash
flutter create . --org com.meetbooks --project-name meetbooks_v2   # 최초 1회 (android/ios 폴더 생성)
flutter pub get
flutter run -d chrome        # 또는 연결된 휴대폰
```

### Android / iOS 빌드
```bash
flutter build apk --release          # Android
flutter build ios --release          # iOS (macOS)
```
- 앱 이름: `android/app/src/main/AndroidManifest.xml` 의 `android:label="MeetBooks"`, iOS 는 `Info.plist` 의 `CFBundleDisplayName`.
- `battery_plus`, `shared_preferences` 는 별도 권한이 필요 없습니다.
- 휴대폰 릴리스 빌드는 동기화가 기본 꺼짐(kDebugMode 일 때만 켜짐)이며, 서버 없이 100% 독립 동작합니다.
- 에뮬레이터 → PC 서버: `--dart-define=API_BASE=http://10.0.2.2:3000`
