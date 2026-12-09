# 시스템 아키텍처 (MeetBooks v3.0 · 오프라인 우선)

```text
[UI]  SplashScreen → BookshelfScreen ⇄ PlanStatsScreen
                       ├─ ReaderScreen (划词工具栏 · AI 사전 · 챕터 이동 · 검색)
                       └─ WordBookScreen (전체 단어장: 책별 필터 · 검색 · 看词忆义)
          │ context.watch / read
          ▼
[State]  ReadingProvider (ChangeNotifier)  ← L10n (ko / zh / en / ja)
          │                     │
          ▼ (주 DB, 즉시 저장)    ▼ (선택 동기화, 실패해도 무시)
[Local]  LocalStore             [Remote] ApiService → json-server
         shared_preferences              (개발 PC 에서만)
```

## 데이터 수명주기
- 최초 실행: `data/seed_data.dart` (영문 원서 6권·통계·계획) + `data/dictionary.dart` 로 기본 단어장 생성 → 로컬 저장.
- 모든 변경(추가·수정·삭제)은 메모리 → 400ms 디바운스 후 shared_preferences 에 JSON 저장.
- `syncNow()`: 서버에 없는 항목은 POST, 로컬에 없는 항목은 가져오기, 로컬에서 삭제한 항목은 서버에서도 DELETE (tombstone).
  책·계획·통계는 로컬 우선으로 PUT. 서버 연결 실패 시 `syncStatus='offline'` 만 표시하고 예외는 노출하지 않음.

## 실시간 독서 기록
- 진행률 = (챕터 인덱스 + 스크롤 pixels / maxScrollExtent) / 전체 챕터 수 → 저장·복원.
- 타이머는 1초마다 증가, 앱이 백그라운드로 가면 정지. 30초마다·백그라운드·뒤로가기·dispose 시 `DateTime.now()` 날짜의 통계에 누적.
- 배터리: `battery_plus` (미지원/웹이면 항목 자동 숨김).
