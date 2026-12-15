import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:meetbooks_v2/main.dart' show MeetBooksReleaseApp;
import 'package:meetbooks_v2/models.dart';
import 'package:meetbooks_v2/providers/reading_provider.dart';
import 'package:meetbooks_v2/screens/bookshelf_screen.dart';
import 'package:meetbooks_v2/screens/dark_pattern.dart';
import 'package:meetbooks_v2/screens/plan_stats_screen.dart';

// 테스트용 공통 래퍼: Provider + MaterialApp
Widget _wrap(ReadingProvider p, Widget home) => ChangeNotifierProvider<ReadingProvider>.value(
      value: p,
      child: MaterialApp(home: home),
    );

// 초기화가 끝난 상태의 Provider (네트워크 없이 필드만 직접 설정)
ReadingProvider _readyProvider({
  List<ReadingPlanItem> plans = const [],
  List<DailyStatItem> stats = const [],
  SyncStatus sync = SyncStatus.success,
}) {
  final p = ReadingProvider();
  p.isInitialized = true;
  p.plans = List.of(plans);
  p.stats = List.of(stats);
  p.syncStatus = sync;
  return p;
}

// 달력과 섹션이 한 화면에 모두 만들어지도록 큰 화면을 사용
void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

const _koWhy = '① 기본값 효과: 사용자 허락 없이 캘린더 연동이 미리 체크되어 있습니다.\n'
    '② 작은 글씨와 옅은 회색으로 권한 접근 안내를 숨깁니다.';

void main() {
  testWidgets('BookshelfScreen renders default category title', (WidgetTester tester) async {
    final provider = ReadingProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: BookshelfScreen()),
      ),
    );
    expect(find.text('전체 도서'), findsOneWidget);
  });

  testWidgets('전환 페이지에 브랜드명·영문명·부제가 표시된다', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<ReadingProvider>.value(
        value: ReadingProvider(),
        child: const MeetBooksReleaseApp(),
      ),
    );
    expect(find.text('물실호BOOK'), findsOneWidget);
    expect(find.text('MeetBooks'), findsOneWidget);
    expect(find.text('좋은 기회를 놓치지 마세요'), findsOneWidget);
    // 스플래시의 최소 대기 타이머(950ms)를 비워 둔다
    await tester.pump(const Duration(seconds: 1));
  });

  group('다크패턴 비교 카드', () {
    Future<void> pumpCompare(WidgetTester tester, {double textScale = 1.0}) async {
      await tester.pumpWidget(
        _wrap(
          ReadingProvider(),
          Builder(
            builder: (ctx) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(textScale)),
              child: const Scaffold(body: SingleChildScrollView(child: DarkPatternCompare())),
            ),
          ),
        ),
      );
    }

    testWidgets('왼쪽은 기본 체크(true), 오른쪽은 기본 해제(false)', (tester) async {
      await pumpCompare(tester);
      final bad = tester.widget<Checkbox>(find.byKey(const Key('dp_bad_checkbox')));
      final good = tester.widget<Checkbox>(find.byKey(const Key('dp_good_checkbox')));
      expect(bad.value, isTrue);
      expect(good.value, isFalse);
    });

    testWidgets('라벨·선택 문구·원리 해설 문구가 요구사항과 일치한다', (tester) async {
      await pumpCompare(tester);
      expect(find.text('다크패턴 예시 (미리 체크된 선택)'), findsOneWidget);
      expect(find.text('정직한 디자인'), findsOneWidget);
      expect(find.text('기기 캘린더 접근 및 독서 일정 자동 동기화 동의'), findsOneWidget);
      expect(find.text('기기 캘린더에 독서 일정 내보내기 (선택)'), findsOneWidget);
      expect(find.text(_koWhy), findsOneWidget);

      // 왼쪽 문구: 작고 옅은 회색 / 오른쪽 문구: 또렷한 짙은 글씨
      final badStyle =
          tester.widget<Text>(find.text('기기 캘린더 접근 및 독서 일정 자동 동기화 동의')).style!;
      final goodStyle =
          tester.widget<Text>(find.text('기기 캘린더에 독서 일정 내보내기 (선택)')).style!;
      expect(badStyle.color, const Color(0xFF9E9E9E));
      expect(badStyle.fontSize, lessThan(goodStyle.fontSize!));
      expect(goodStyle.color, const Color(0xFF212121));
    });

    testWidgets('저장 버튼은 SnackBar로 ON/OFF 데모 결과만 보여준다', (tester) async {
      await pumpCompare(tester);

      await tester.tap(find.byKey(const Key('dp_bad_save')));
      await tester.pump();
      expect(find.text('데모 결과: 기기 캘린더 동기화 = ON'), findsOneWidget);

      // 왼쪽 체크를 해제하고 다시 저장 → OFF
      await tester.tap(find.byKey(const Key('dp_bad_checkbox')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dp_bad_save')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('데모 결과: 기기 캘린더 동기화 = OFF'), findsOneWidget);

      // 오른쪽은 기본 OFF
      await tester.tap(find.byKey(const Key('dp_good_save')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('데모 결과: 기기 캘린더 동기화 = OFF'), findsOneWidget);
    });

    testWidgets('넓은 화면은 좌우 배치', (tester) async {
      await pumpCompare(tester);
      final badX = tester.getTopLeft(find.byKey(const Key('dp_bad_checkbox'))).dx;
      final goodX = tester.getTopLeft(find.byKey(const Key('dp_good_checkbox'))).dx;
      expect(badX, lessThan(goodX));
    });

    testWidgets('큰 글자에서는 상하 배치이며 원리 해설이 가운데에 놓인다', (tester) async {
      await pumpCompare(tester, textScale: 2.0);
      final badY = tester.getTopLeft(find.byKey(const Key('dp_bad_checkbox'))).dy;
      final whyY = tester.getTopLeft(find.byKey(const Key('dp_why_text'))).dy;
      final goodY = tester.getTopLeft(find.byKey(const Key('dp_good_checkbox'))).dy;
      expect(badY, lessThan(whyY));
      expect(whyY, lessThan(goodY));
    });
  });

  group('독서 계획 화면', () {
    final today = ReadingProvider().todayDateKey();
    final plan = ReadingPlanItem(
      id: 't1',
      date: today,
      timeRange: '08:00 - 08:40',
      title: 'Test Morning Reading',
      subtitle: 'Chapter 1',
      color: '#F3D3C8',
      completed: false,
    );

    Future<void> openPlanTab(WidgetTester tester, ReadingProvider p) async {
      _useTallSurface(tester);
      await tester.pumpWidget(_wrap(p, const PlanStatsScreen()));
      await tester.pump();
      await tester.tap(find.text('독서 계획'));
      await tester.pump();
    }

    testWidgets('별도의 다크패턴 탭이 없다', (tester) async {
      await openPlanTab(tester, _readyProvider(plans: [plan]));
      expect(find.text('독서 통계'), findsOneWidget);
      expect(find.text('독서 계획'), findsOneWidget);
      // 상단 탭 필(pill)에는 '다크패턴 비교'가 없고, 하단 섹션 제목으로만 존재
      expect(find.text('다크패턴 비교'), findsOneWidget);
      expect(find.byKey(const Key('dp_section_header')), findsOneWidget);
    });

    testWidgets('데이터 있음: 일정이 보이고 다크패턴 섹션은 접혀 있다가 펼쳐진다', (tester) async {
      await openPlanTab(tester, _readyProvider(plans: [plan]));
      expect(find.text('Test Morning Reading'), findsOneWidget);
      expect(find.byKey(const Key('state_empty')), findsNothing);
      expect(find.byKey(const Key('dp_bad_checkbox')), findsNothing);

      await tester.tap(find.byKey(const Key('dp_section_header')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.widget<Checkbox>(find.byKey(const Key('dp_bad_checkbox'))).value, isTrue);
      expect(tester.widget<Checkbox>(find.byKey(const Key('dp_good_checkbox'))).value, isFalse);
      expect(find.byKey(const Key('dp_demo_note')), findsOneWidget);
    });

    testWidgets('종 아이콘은 계획 탭에서 다크패턴 섹션을 펼친다', (tester) async {
      _useTallSurface(tester);
      await tester.pumpWidget(_wrap(_readyProvider(plans: [plan]), const PlanStatsScreen()));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.notifications_none));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('dp_bad_checkbox')), findsOneWidget);
    });

    testWidgets('로딩 상태', (tester) async {
      final p = _readyProvider(sync: SyncStatus.loading);
      await openPlanTab(tester, p);
      expect(find.byKey(const Key('state_loading')), findsOneWidget);
      expect(find.text('독서 계획을 불러오는 중…'), findsOneWidget);
    });

    testWidgets('초기화 전에도 로딩 상태', (tester) async {
      await openPlanTab(tester, ReadingProvider());
      expect(find.byKey(const Key('state_loading')), findsOneWidget);
    });

    testWidgets('오류 상태: 다시 시도 버튼 표시', (tester) async {
      await openPlanTab(tester, _readyProvider(sync: SyncStatus.error));
      expect(find.byKey(const Key('state_error')), findsOneWidget);
      expect(find.byKey(const Key('state_error_action')), findsOneWidget);
      expect(find.text('다시 시도'), findsOneWidget);
    });

    testWidgets('빈 상태: 안내와 추가 버튼 표시', (tester) async {
      await openPlanTab(tester, _readyProvider());
      expect(find.byKey(const Key('state_empty')), findsOneWidget);
      expect(find.text('아직 독서 계획이 없어요'), findsOneWidget);
    });

    testWidgets('데이터가 있고 동기화 실패면 안내 배너만 표시', (tester) async {
      await openPlanTab(tester, _readyProvider(plans: [plan], sync: SyncStatus.error));
      expect(find.byKey(const Key('sync_notice')), findsOneWidget);
      expect(find.text('Test Morning Reading'), findsOneWidget);
      expect(find.byKey(const Key('state_error')), findsNothing);
    });
  });

  group('독서 통계 화면 상태', () {
    testWidgets('빈 상태', (tester) async {
      _useTallSurface(tester);
      await tester.pumpWidget(_wrap(_readyProvider(), const PlanStatsScreen()));
      await tester.pump();
      expect(find.byKey(const Key('state_empty')), findsOneWidget);
      expect(find.text('아직 독서 기록이 없어요'), findsOneWidget);
    });

    testWidgets('데이터 있음', (tester) async {
      _useTallSurface(tester);
      final p = _readyProvider(
        stats: [
          DailyStatItem(
            date: ReadingProvider().todayDateKey(),
            minutes: 42,
            books: [BookBreakdownItem(title: 'Walden', category: 'Literature', minutes: 42)],
          ),
        ],
      );
      await tester.pumpWidget(_wrap(p, const PlanStatsScreen()));
      await tester.pump();
      expect(find.byKey(const Key('state_empty')), findsNothing);
      expect(find.textContaining('Walden'), findsWidgets);
    });
  });
}
