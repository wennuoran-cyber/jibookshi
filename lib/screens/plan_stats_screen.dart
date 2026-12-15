import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_strings.dart';
import '../models.dart';
import '../providers/reading_provider.dart';
import '../widgets/chick_widgets.dart';
import '../widgets/state_views.dart';
import 'bookshelf_screen.dart';
import 'dark_pattern.dart';
import 'settings_screen.dart';

class PlanStatsScreen extends StatefulWidget {
  const PlanStatsScreen({super.key});

  @override
  State<PlanStatsScreen> createState() => _PlanStatsScreenState();
}

class _PlanStatsScreenState extends State<PlanStatsScreen> {
  int _topTab = 0; // 0: 독서 통계, 1: 독서 계획 (다크패턴 비교는 계획 화면 하단에 통합)
  late DateTime _currentMonth;
  late DateTime _selectedDate;

  // 독서 계획 화면 하단의 다크패턴 비교 섹션 펼침 여부
  bool _dpOpen = false;
  final ScrollController _planScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _planScroll.dispose();
    super.dispose();
  }

  String _formatDateKey(DateTime dt) {
    final y = dt.year.toString();
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  void _prevMonth() {
    HapticFeedback.selectionClick();
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
      _selectedDate = DateTime(_currentMonth.year, _currentMonth.month, 1);
    });
  }

  void _nextMonth() {
    HapticFeedback.selectionClick();
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
      _selectedDate = DateTime(_currentMonth.year, _currentMonth.month, 1);
    });
  }

  Future<void> _openYearMonthPicker(AppStrings s) async {
    HapticFeedback.selectionClick();
    int tempYear = _currentMonth.year;
    int tempMonth = _currentMonth.month;
    final currentYear = DateTime.now().year;
    final startYear = 2020;
    final endYear = currentYear + 10;
    final years = List.generate(endYear - startYear + 1, (i) => startYear + i);
    final initialIndex = (tempYear - startYear).clamp(0, years.length - 1);
    final yearScrollCtrl = ScrollController(
      initialScrollOffset: (initialIndex * 40.0 - 60.0).clamp(0.0, double.infinity),
    );

    const monthShortEn = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    String formatYearLabel(int y) {
      final suffix = s.tr('year_suffix');
      return suffix.isEmpty ? '$y' : '$y$suffix';
    }

    String formatMonthLabel(int m) {
      final suffix = s.tr('month_suffix');
      return suffix.isEmpty ? monthShortEn[m - 1] : '$m$suffix';
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFFFAF7F0),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const ChickMascot(pose: ChickPose.reading, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.tr('select_year_month'),
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3E352E),
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 290,
            height: 224,
            child: Row(
              children: [
                // 왼쪽: 연도 스크롤 목록
                Expanded(
                  flex: 4,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5DEC9)),
                    ),
                    child: ListView.builder(
                      controller: yearScrollCtrl,
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      itemCount: years.length,
                      itemBuilder: (_, idx) {
                        final y = years[idx];
                        final isSel = y == tempYear;
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setDialogState(() => tempYear = y);
                          },
                          child: Container(
                            height: 38,
                            margin: const EdgeInsets.symmetric(vertical: 1),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSel ? const Color(0xFFD88C6A) : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              formatYearLabel(y),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                                color: isSel ? Colors.white : const Color(0xFF3E352E),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // 오른쪽: 1~12월 그리드
                Expanded(
                  flex: 6,
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 12,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1.25,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 6,
                    ),
                    itemBuilder: (_, idx) {
                      final m = idx + 1;
                      final isSel = m == tempMonth;
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setDialogState(() => tempMonth = m);
                        },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSel
                                ? const Color(0xFFFFE57F)
                                : Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSel
                                  ? const Color(0xFFD88C6A)
                                  : const Color(0xFFE5DEC9),
                              width: isSel ? 1.3 : 1.0,
                            ),
                          ),
                          child: Text(
                            formatMonthLabel(m),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                              color: const Color(0xFF3E352E),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                s.tr('cancel'),
                style: const TextStyle(color: Color(0xFF7A6A5E)),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFFE57F),
                foregroundColor: const Color(0xFF3E352E),
              ),
              onPressed: () {
                setState(() {
                  _currentMonth = DateTime(tempYear, tempMonth, 1);
                  final maxDay = DateTime(tempYear, tempMonth + 1, 0).day;
                  final targetDay = _selectedDate.day.clamp(1, maxDay);
                  _selectedDate = DateTime(tempYear, tempMonth, targetDay);
                });
                Navigator.pop(ctx);
              },
              child: Text(
                s.tr('confirm'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
    yearScrollCtrl.dispose();
  }

  /// 종 아이콘: 독서 계획 탭으로 이동 → 다크패턴 섹션 펼침 → 맨 아래로 스크롤
  void _openDarkPattern() {
    HapticFeedback.selectionClick();
    setState(() {
      _topTab = 1;
      _dpOpen = true;
    });
    // 펼침 애니메이션이 끝난 뒤 최종 높이 기준으로 맨 아래까지 스크롤
    final wait = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260);
    Future.delayed(wait, () {
      if (!mounted || !_planScroll.hasClients) return;
      final end = _planScroll.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _planScroll.jumpTo(end);
      } else {
        _planScroll.animateTo(end,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  /// 화면 상태 판정: 로딩 / 오류 / 빈 상태 / 데이터 있음
  ViewStatus _statusOf(ReadingProvider p, {required bool isEmpty}) {
    if (!p.isInitialized || (p.syncStatus == SyncStatus.loading && isEmpty)) {
      return ViewStatus.loading;
    }
    if (isEmpty) {
      return p.syncStatus == SyncStatus.error ? ViewStatus.error : ViewStatus.empty;
    }
    return ViewStatus.data;
  }

  /// 데이터가 있을 때만 보이는 동기화 안내 (진행 막대 또는 오프라인 배너)
  List<Widget> _syncNotice(ReadingProvider p, AppStrings s, ViewStatus status) {
    if (status != ViewStatus.data) return const [];
    if (p.syncStatus == SyncStatus.loading) {
      return const [
        Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: LinearProgressIndicator(
            minHeight: 2,
            color: Color(0xFFD88C6A),
            backgroundColor: Color(0xFFF0E9DC),
          ),
        ),
      ];
    }
    if (p.syncStatus == SyncStatus.error) {
      return [
        Container(
          key: const Key('sync_notice'),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.only(left: 12, right: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3E0),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.cloud_off_outlined, size: 16, color: Color(0xFF8C7B6E)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.tr('state_sync_failed'),
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF5D4A3E)),
                ),
              ),
              TextButton(
                onPressed: p.syncServer,
                child: Text(s.tr('st_retry'), style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ];
    }
    return const [];
  }

  void _openAddPlanDialog(AppStrings s) {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final subCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '20:00 - 20:45');
    final targetDateStr = _formatDateKey(_selectedDate);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF7F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const ChickMascot(pose: ChickPose.alarm, size: 32),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${_selectedDate.month}/${_selectedDate.day} · ${s.tr('add_plan_btn')}',
                style: const TextStyle(fontSize: 15.5),
              ),
            ),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Title *'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: subCtrl,
                decoration: const InputDecoration(labelText: 'Chapter / Goal *'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: timeCtrl,
                decoration: const InputDecoration(labelText: 'Time'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.tr('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFE57F),
              foregroundColor: const Color(0xFF3E352E),
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await context.read<ReadingProvider>().createPlan(
                    date: targetDateStr,
                    title: titleCtrl.text.trim(),
                    subtitle: subCtrl.text.trim(),
                    timeRange: timeCtrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(s.tr('add')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReadingProvider>();
    final s = p.s;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF7F0),
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            tooltip: s.tr('dp_section_title'),
            onPressed: _openDarkPattern,
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: s.tr('st_title'),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
        title: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFEDE6D8),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _tabPill(0, s.tr('tab_stats')),
              _tabPill(1, s.tr('tab_plan')),
            ],
          ),
        )),
      ),
      body: SafeArea(
        child: _topTab == 1 ? _buildPlanView(p, s) : _buildStatsView(p, s),
      ),
      bottomNavigationBar: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 28),
        decoration: const BoxDecoration(
          color: Color(0xFFFAF7F0),
          border: Border(top: BorderSide(color: Color(0xFFE8E0D2))),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (_, __, ___) => const BookshelfScreen(),
                    transitionDuration: Duration.zero,
                  ),
                );
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: ChickMascot(pose: ChickPose.reading, size: 40),
              ),
            ),
            GestureDetector(
              onTap: () => _openAddPlanDialog(s),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFD88C6A), width: 1.5),
                ),
                child: const Icon(Icons.add, color: Color(0xFF3E352E), size: 26),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF3D3C8).withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const ChickMascot(pose: ChickPose.alarm, size: 40),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabPill(int idx, String text) {
    final sel = _topTab == idx;
    return GestureDetector(
      onTap: () => setState(() => _topTab = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFE5B8A8) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: sel ? FontWeight.bold : FontWeight.normal,
            color: const Color(0xFF3E352E),
          ),
        ),
      ),
    );
  }

  Widget _buildChickCalendar({
    required AppStrings s,
    required Widget Function(DateTime date, bool isSelected) cellBuilder,
  }) {
    final firstDay = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final daysInMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1;
    final totalCells = leadingBlanks + daysInMonth;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left, color: Color(0xFF5D4A3E)),
              onPressed: _prevMonth,
            ),
            GestureDetector(
              onTap: () => _openYearMonthPicker(s),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE5DEC9)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${_currentMonth.year}-${_currentMonth.month.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF3E352E)),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: Color(0xFF7A6A5E),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right, color: Color(0xFF5D4A3E)),
              onPressed: _nextMonth,
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Text('Mon', style: TextStyle(fontSize: 10.5, color: Color(0xFF7A6A5E))),
            Text('Tue', style: TextStyle(fontSize: 10.5, color: Color(0xFF7A6A5E))),
            Text('Wed', style: TextStyle(fontSize: 10.5, color: Color(0xFF7A6A5E))),
            Text('Thu', style: TextStyle(fontSize: 10.5, color: Color(0xFF7A6A5E))),
            Text('Fri', style: TextStyle(fontSize: 10.5, color: Color(0xFF7A6A5E))),
            Text('Sat', style: TextStyle(fontSize: 10.5, color: Color(0xFF7A6A5E))),
            Text('Sun', style: TextStyle(fontSize: 10.5, color: Color(0xFF7A6A5E))),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 4,
            childAspectRatio: 0.85,
          ),
          itemCount: totalCells,
          itemBuilder: (context, index) {
            if (index < leadingBlanks) return const SizedBox.shrink();
            final day = index - leadingBlanks + 1;
            final date = DateTime(_currentMonth.year, _currentMonth.month, day);
            final isSel = date.year == _selectedDate.year &&
                date.month == _selectedDate.month &&
                date.day == _selectedDate.day;
            return cellBuilder(date, isSel);
          },
        ),
      ],
    );
  }

  Widget _buildPlanView(ReadingProvider p, AppStrings s) {
    final status = _statusOf(p, isEmpty: p.plans.isEmpty);

    return ListView(
      controller: _planScroll,
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        ..._syncNotice(p, s, status),
        if (status == ViewStatus.loading)
          StateMessageView(status: status, title: s.tr('state_loading_plan'))
        else if (status == ViewStatus.error)
          StateMessageView(
            status: status,
            title: s.tr('state_error_title'),
            message: s.tr('state_error_body'),
            actionLabel: s.tr('st_retry'),
            onAction: p.syncServer,
            secondaryLabel: s.tr('add_plan_btn'),
            onSecondary: () => _openAddPlanDialog(s),
          )
        else if (status == ViewStatus.empty)
          StateMessageView(
            status: status,
            title: s.tr('state_empty_plan_title'),
            message: s.tr('state_empty_plan_body'),
            actionLabel: s.tr('add_plan_btn'),
            onAction: () => _openAddPlanDialog(s),
          )
        else
          ..._buildPlanData(p, s),
        const SizedBox(height: 28),
        // 다크패턴 비교: 독서 계획 화면 맨 아래 접이식 섹션 (모든 상태에서 접근 가능)
        DarkPatternSection(
          expanded: _dpOpen,
          onToggle: () => setState(() => _dpOpen = !_dpOpen),
        ),
      ],
    );
  }

  /// 계획 화면 — 데이터 있음 상태의 본문 (달력 + 일정 타임라인)
  List<Widget> _buildPlanData(ReadingProvider p, AppStrings s) {
    final selectedKey = _formatDateKey(_selectedDate);
    final dayPlans = p.plans.where((item) => item.date == selectedKey).toList();

    return [
      _buildChickCalendar(
        s: s,
        cellBuilder: (date, isSelected) {
          final key = _formatDateKey(date);
          final plansForDay = p.plans.where((pl) => pl.date == key).toList();
          final doneCount = plansForDay.where((pl) => pl.completed).length;

          Color fillColor = const Color(0xFFF6EFE2);
          Color textColor = const Color(0xFF4A3B32);
          String sub = '';
          if (plansForDay.isNotEmpty) {
            sub = '$doneCount/${plansForDay.length}';
            if (doneCount == plansForDay.length) {
              fillColor = const Color(0xFF9BB89E);
              textColor = Colors.white;
            } else {
              fillColor = const Color(0xFFFFE57F);
            }
          }

          return ChickHeadDayCell(
            day: date.day,
            subLabel: sub,
            fillColor: fillColor,
            textColor: textColor,
            isSelected: isSelected,
            onTap: () => setState(() => _selectedDate = date),
          );
        },
      ),
      const SizedBox(height: 12),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${_selectedDate.month}/${_selectedDate.day} ${s.tr('plan_timeline')} (${dayPlans.length})',
            style: const TextStyle(
                fontSize: 14.5, fontWeight: FontWeight.bold, color: Color(0xFF3E352E)),
          ),
          Text(
            s.tr('tap_checkin'),
            style: TextStyle(fontSize: 11, color: const Color(0xFF7A6A5E).withValues(alpha: 0.85)),
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (dayPlans.isEmpty)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5DEC9)),
          ),
          child: Text(
            s.tr('no_plan'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF7A6A5E)),
          ),
        )
      else
        ...dayPlans.map((plan) {
          final cardColor = Color(int.parse('FF${plan.color.replaceAll('#', '')}', radix: 16));
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 56,
                  child: Text(
                    plan.timeRange.replaceAll(' - ', '\n'),
                    style: const TextStyle(fontSize: 11, color: Color(0xFF7A6A5E)),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      p.togglePlan(plan);
                    },
                    onLongPress: () => p.removePlan(plan.id),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(plan.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold, fontSize: 13.5)),
                                const SizedBox(height: 4),
                                Text(plan.subtitle,
                                    style: const TextStyle(
                                        fontSize: 11.5, color: Color(0xFF5D4A3E))),
                              ],
                            ),
                          ),
                          Chip(
                            label: Text(plan.completed ? s.tr('done') : s.tr('checkin'),
                                style: const TextStyle(fontSize: 11)),
                            backgroundColor: plan.completed
                                ? Colors.white.withValues(alpha: 0.85)
                                : Colors.white54,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      const SizedBox(height: 16),
      Stack(
        clipBehavior: Clip.none,
        children: [
          GestureDetector(
            onTap: () => _openAddPlanDialog(s),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF3ECE0),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFD5CFC4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.add, size: 18),
                  const SizedBox(width: 8),
                  Text('${_selectedDate.month}/${_selectedDate.day} · ${s.tr('add_plan_btn')}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
          const Positioned(
            right: 20,
            top: -22,
            child: ChickMascot(pose: ChickPose.sleeping, size: 40),
          ),
        ],
      ),
    ];
  }

  Widget _buildStatsView(ReadingProvider p, AppStrings s) {
    final status = _statusOf(p, isEmpty: p.stats.isEmpty);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
      children: [
        ..._syncNotice(p, s, status),
        if (status == ViewStatus.loading)
          StateMessageView(status: status, title: s.tr('st_loading'))
        else if (status == ViewStatus.error)
          StateMessageView(
            status: status,
            title: s.tr('state_error_title'),
            message: s.tr('state_error_body'),
            actionLabel: s.tr('st_retry'),
            onAction: p.syncServer,
          )
        else if (status == ViewStatus.empty)
          StateMessageView(
            status: status,
            title: s.tr('state_empty_stats_title'),
            message: s.tr('state_empty_stats_body'),
          )
        else
          ..._buildStatsData(p, s),
      ],
    );
  }

  /// 통계 화면 — 데이터 있음 상태의 본문
  List<Widget> _buildStatsData(ReadingProvider p, AppStrings s) {
    final Map<String, DailyStatItem> statByDate = {
      for (final st in p.stats) st.date: st,
    };

    final selectedKey = _formatDateKey(_selectedDate);
    final selectedStat = statByDate[selectedKey];
    final totalSelectedMins = selectedStat?.minutes ?? 0;

    final goalRatio = (p.todayMinutes / p.dailyGoalMinutes).clamp(0.0, 1.0);
    final totalHours = p.totalMinutes ~/ 60;
    final totalRemMins = p.totalMinutes % 60;

    String formatShort(int mins) {
      final h = mins ~/ 60;
      final m = mins % 60;
      if (h > 0 && m > 0) return '${h}h${m}m';
      if (h > 0) return '${h}h';
      return '${m}m';
    }

    return [
      // 긍정 피드백 카드: 연속 독서 일수 + 오늘 목표 진행 링
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5DEC9)),
        ),
        child: Row(
          children: [
            const ChickMascot(pose: ChickPose.heart, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🔥 ${s.tr('streak_label')}: ${p.streakDays} ${s.tr('days_unit')}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF3E352E)),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${s.tr('daily_goal')}: ${p.todayMinutes} / ${p.dailyGoalMinutes} ${s.tr('mins_unit')}',
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF7A6A5E)),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 42,
              height: 42,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: goalRatio,
                    strokeWidth: 4.5,
                    backgroundColor: const Color(0xFFF0E9DC),
                    color: const Color(0xFFD88C6A),
                  ),
                  Text(
                    '${(goalRatio * 100).round()}%',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      _buildChickCalendar(
        s: s,
        cellBuilder: (date, isSelected) {
          final key = _formatDateKey(date);
          final stat = statByDate[key];
          final mins = stat?.minutes ?? 0;

          Color fillColor = const Color(0xFFF6EFE2);
          Color textColor = const Color(0xFF4A3B32);
          if (mins >= 180) {
            fillColor = const Color(0xFF6B3E2E);
            textColor = Colors.white;
          } else if (mins >= 90) {
            fillColor = const Color(0xFFB36D56);
            textColor = Colors.white;
          } else if (mins > 0) {
            fillColor = const Color(0xFFE3A593);
          }

          return ChickHeadDayCell(
            day: date.day,
            subLabel: mins > 0 ? formatShort(mins) : '',
            fillColor: fillColor,
            textColor: textColor,
            isSelected: isSelected,
            onTap: () => setState(() => _selectedDate = date),
          );
        },
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5DEC9)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _StatMetric(val: '${p.todayMinutes}${s.tr('mins_unit')}', label: s.tr('today_time')),
            _StatMetric(val: '${totalHours}h ${totalRemMins}m', label: s.tr('total_time')),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5DEC9)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_selectedDate.month}/${_selectedDate.day} ${s.tr('reading_detail')} · $totalSelectedMins ${s.tr('mins_unit')}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
            ),
            const Divider(height: 16),
            if (selectedStat == null || selectedStat.books.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  s.tr('no_detail'),
                  style: const TextStyle(fontSize: 12, color: Color(0xFF8C7B6E)),
                ),
              )
            else
              ...selectedStat.books.asMap().entries.map((entry) {
                final idx = entry.key + 1;
                final b = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '$idx. ${b.title} · ${b.category}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF3E352E)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${b.minutes} ${s.tr('mins_unit')}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD88C6A),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    ];
  }
}

class _StatMetric extends StatelessWidget {
  final String val;
  final String label;
  const _StatMetric({required this.val, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF8C7B6E))),
      ],
    );
  }
}
