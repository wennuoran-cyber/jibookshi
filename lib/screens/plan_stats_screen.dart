import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/reading_provider.dart';
import '../widgets/chick_widgets.dart';
import 'bookshelf_screen.dart';

class PlanStatsScreen extends StatefulWidget {
  const PlanStatsScreen({super.key});

  @override
  State<PlanStatsScreen> createState() => _PlanStatsScreenState();
}

class _PlanStatsScreenState extends State<PlanStatsScreen> {
  int _topTab = 0; // 0: 독서 통계, 1: 독서 계획
  late DateTime _currentMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now(); // 실제 시스템 날짜
    _currentMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  String _key(DateTime dt) => ReadingProvider.dateKey(dt);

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

  void _openLanguageDialog() {
    showDialog(
      context: context,
      builder: (ctx) => const AlertDialog(
        backgroundColor: Color(0xFFFAF7F0),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [LangCapsule()],
        ),
      ),
    );
  }

  /// 계획 추가 / 수정 공용 다이얼로그
  void _openPlanDialog({ReadingPlanItem? edit}) {
    final p = context.read<ReadingProvider>();
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: edit?.title ?? '');
    final subCtrl = TextEditingController(text: edit?.subtitle ?? '');
    final timeCtrl = TextEditingController(text: edit?.timeRange ?? '20:00 - 20:45');
    final targetDateStr = edit?.date ?? _key(_selectedDate);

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
                edit == null
                    ? p.tf('addPlanTitle', {'m': _selectedDate.month, 'd': _selectedDate.day})
                    : p.t('editPlan'),
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                      labelText: p.t('planTitleLabel'), hintText: p.t('planTitleHint')),
                  validator: (v) => (v == null || v.trim().isEmpty) ? p.t('planTitleRequired') : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: subCtrl,
                  decoration: InputDecoration(
                      labelText: p.t('planSubLabel'), hintText: p.t('planSubHint')),
                  validator: (v) => (v == null || v.trim().isEmpty) ? p.t('planSubRequired') : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: timeCtrl,
                  decoration: InputDecoration(labelText: p.t('planTime'), hintText: '20:00 - 20:45'),
                  validator: (v) {
                    final ok = RegExp(r'^\s*\d{1,2}:\d{2}\s*[-~–]\s*\d{1,2}:\d{2}\s*$')
                        .hasMatch(v ?? '');
                    return ok ? null : p.t('planTimeInvalid');
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(p.t('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFE57F),
              foregroundColor: const Color(0xFF3E352E),
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              if (edit == null) {
                await p.createPlan(
                  date: targetDateStr,
                  title: titleCtrl.text.trim(),
                  subtitle: subCtrl.text.trim(),
                  timeRange: timeCtrl.text.trim(),
                  tag: '',
                );
              } else {
                p.updatePlan(edit,
                    title: titleCtrl.text.trim(),
                    subtitle: subCtrl.text.trim(),
                    timeRange: timeCtrl.text.trim());
              }
              HapticFeedback.lightImpact();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(edit == null ? p.t('addPlanBtn') : p.t('saveBtn')),
          ),
        ],
      ),
    );
  }

  void _openGoalDialog() {
    final p = context.read<ReadingProvider>();
    final ctrl = TextEditingController(text: '${p.dailyGoalMinutes}');
    final formKey = GlobalKey<FormState>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF7F0),
        title: Text(p.t('dailyGoal'), style: const TextStyle(fontSize: 16)),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(suffixText: p.t('unitMin')),
            validator: (v) {
              final n = int.tryParse(v ?? '');
              return (n == null || n < 5 || n > 600) ? p.t('goalInvalid') : null;
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(p.t('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFE57F),
              foregroundColor: const Color(0xFF3E352E),
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              p.setDailyGoal(int.parse(ctrl.text));
              Navigator.pop(ctx);
            },
            child: Text(p.t('saveBtn')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReadingProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF7F0),
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Language',
            icon: const Icon(Icons.public, color: Color(0xFF6E5D52)),
            onPressed: _openLanguageDialog,
          ),
        ],
        leading: const SizedBox(),
        title: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFEDE6D8),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _tabPill(0, p.t('tabStats')),
              _tabPill(1, p.t('tabPlan')),
            ],
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: _topTab == 1 ? _buildPlanView(p) : _buildStatsView(p),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFAF7F0),
          border: Border(top: BorderSide(color: Color(0xFFE8E0D2))),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 76,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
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
                      child: ChickMascot(pose: ChickPose.reading, size: 42),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _openPlanDialog();
                    },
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
                    child: const ChickMascot(pose: ChickPose.alarm, size: 42),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabPill(int idx, String text) {
    final sel = _topTab == idx;
    return GestureDetector(
      onTap: () => setState(() => _topTab = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFE5B8A8) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontWeight: sel ? FontWeight.bold : FontWeight.normal,
            color: const Color(0xFF3E352E),
          ),
        ),
      ),
    );
  }

  Widget _buildChickCalendar(
    ReadingProvider p, {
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
            Text(
              p.tf('yearMonth', {'y': _currentMonth.year, 'm': _currentMonth.month}),
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF3E352E)),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right, color: Color(0xFF5D4A3E)),
              onPressed: _nextMonth,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(
            7,
            (i) => Text(p.t('wd${i + 1}'),
                style: const TextStyle(fontSize: 11, color: Color(0xFF7A6A5E))),
          ),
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

  void _select(DateTime date) {
    HapticFeedback.selectionClick();
    setState(() => _selectedDate = date);
  }

  // ───────── 독서 계획 ─────────
  Widget _buildPlanView(ReadingProvider p) {
    final selectedKey = _key(_selectedDate);
    final dayPlans = p.plans.where((item) => item.date == selectedKey).toList()
      ..sort((a, b) => a.timeRange.compareTo(b.timeRange));
    final md = {'m': _selectedDate.month, 'd': _selectedDate.day};

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        _buildChickCalendar(
          p,
          cellBuilder: (date, isSelected) {
            final plansForDay = p.plans.where((pl) => pl.date == _key(date)).toList();
            final doneCount = plansForDay.where((pl) => pl.completed).length;
            var fillColor = const Color(0xFFF6EFE2);
            var textColor = const Color(0xFF4A3B32);
            var sub = '';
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
              onTap: () => _select(date),
            );
          },
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                p.tf('timelineTitle', {...md, 'n': dayPlans.length}),
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF3E352E)),
              ),
            ),
          ],
        ),
        Text(p.t('tapToCheck'),
            style: TextStyle(fontSize: 11, color: const Color(0xFF7A6A5E).withValues(alpha: 0.85))),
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
              p.t('noPlans'),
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
                    width: 52,
                    child: Text(
                      plan.timeRange.replaceAll(RegExp(r'\s*[-~–]\s*'), '\n'),
                      style: const TextStyle(fontSize: 11, color: Color(0xFF7A6A5E)),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        p.togglePlan(plan);
                      },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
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
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                          decoration: plan.completed
                                              ? TextDecoration.lineThrough
                                              : null)),
                                  const SizedBox(height: 4),
                                  Text(plan.subtitle,
                                      style: const TextStyle(
                                          fontSize: 11.5, color: Color(0xFF5D4A3E))),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: plan.completed ? 0.9 : 0.55),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(plan.completed ? p.t('done') : p.t('checkIn'),
                                  style: const TextStyle(fontSize: 11)),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert, size: 18, color: Color(0xFF6E5D52)),
                              onSelected: (v) {
                                if (v == 'edit') {
                                  _openPlanDialog(edit: plan);
                                } else {
                                  HapticFeedback.lightImpact();
                                  p.removePlan(plan);
                                }
                              },
                              itemBuilder: (_) => [
                                PopupMenuItem(value: 'edit', child: Text(p.t('edit'))),
                                PopupMenuItem(value: 'delete', child: Text(p.t('delete'))),
                              ],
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
              onTap: () => _openPlanDialog(),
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
                    Expanded(
                      child: Text(p.tf('addPlanTitle', md),
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ),
            ),
            const Positioned(
              right: 20,
              top: -22,
              child: ChickMascot(pose: ChickPose.sleeping, size: 42),
            ),
          ],
        ),
      ],
    );
  }

  String _fmt(ReadingProvider p, int mins) {
    final h = mins ~/ 60;
    final m = mins % 60;
    if (h > 0 && m > 0) return '${h}h ${m}m';
    if (h > 0) return '${h}h';
    return '$m${p.t('unitMin')}';
  }

  // ───────── 독서 통계 ─────────
  Widget _buildStatsView(ReadingProvider p) {
    final statByDate = {for (final s in p.stats) s.date: s};
    final selectedStat = statByDate[_key(_selectedDate)];
    final totalSelectedMins = selectedStat?.minutes ?? 0;
    final monthPrefix =
        '${_currentMonth.year}-${_currentMonth.month.toString().padLeft(2, '0')}';
    final monthActiveDays =
        p.stats.where((s) => s.date.startsWith(monthPrefix) && s.minutes > 0).length;

    final today = p.todayMinutes;
    final goal = p.dailyGoalMinutes;
    final progress = (today / goal).clamp(0.0, 1.0);
    final streak = p.streak;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
      children: [
        // 연속 독서 + 일일 목표 링
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5DEC9)),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: _openGoalDialog,
                child: SizedBox(
                  width: 78,
                  height: 78,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 78,
                        height: 78,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: progress),
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, __) => CircularProgressIndicator(
                            value: v,
                            strokeWidth: 8,
                            backgroundColor: const Color(0xFFF0E9DC),
                            color: progress >= 1 ? const Color(0xFF9BB89E) : const Color(0xFFD88C6A),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$today',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('/ $goal${p.t('unitMin')}',
                              style: const TextStyle(fontSize: 9.5, color: Color(0xFF8C7B6E))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.tf('streak', {'n': streak}),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      progress >= 1
                          ? p.t('goalReached')
                          : p.tf('goalRemain', {'n': goal - today}),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF7A6A5E)),
                    ),
                    const SizedBox(height: 2),
                    Text(p.t('tapGoalEdit'),
                        style: const TextStyle(fontSize: 10.5, color: Color(0xFFB0A394))),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _buildChickCalendar(
          p,
          cellBuilder: (date, isSelected) {
            final mins = statByDate[_key(date)]?.minutes ?? 0;
            var fillColor = const Color(0xFFF6EFE2);
            var textColor = const Color(0xFF4A3B32);
            if (mins >= 240) {
              fillColor = const Color(0xFF6B3E2E);
              textColor = Colors.white;
            } else if (mins >= 120) {
              fillColor = const Color(0xFFB36D56);
              textColor = Colors.white;
            } else if (mins > 0) {
              fillColor = const Color(0xFFE3A593);
            }
            return ChickHeadDayCell(
              day: date.day,
              subLabel: mins > 0 ? _fmt(p, mins) : '',
              fillColor: fillColor,
              textColor: textColor,
              isSelected: isSelected,
              onTap: () => _select(date),
            );
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _legendDot(const Color(0xFFF6EFE2), '0'),
            const SizedBox(width: 8),
            _legendDot(const Color(0xFFE3A593), '1m+'),
            const SizedBox(width: 8),
            _legendDot(const Color(0xFFB36D56), '2h+'),
            const SizedBox(width: 8),
            _legendDot(const Color(0xFF6B3E2E), '4h+'),
            const Spacer(),
            Text(p.tf('activeDays', {'n': monthActiveDays}),
                style: const TextStyle(fontSize: 10.5, color: Color(0xFF7A6A5E))),
          ],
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
              _StatMetric(val: _fmt(p, p.todayMinutes), label: p.t('mToday')),
              _StatMetric(val: _fmt(p, p.weekMinutes), label: p.t('mWeek')),
              _StatMetric(val: _fmt(p, p.monthMinutes), label: p.t('mMonth')),
              _StatMetric(val: _fmt(p, p.totalMinutes), label: p.t('mTotal')),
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
                p.tf('detailTitle', {
                  'm': _selectedDate.month,
                  'd': _selectedDate.day,
                  'n': totalSelectedMins,
                }),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
              const Divider(height: 16),
              if (selectedStat == null || selectedStat.books.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(p.t('noReadingRecord'),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8C7B6E))),
                )
              else
                ...selectedStat.books.asMap().entries.map((entry) {
                  final b = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${entry.key + 1}. ${b.title} · ${p.catLabel(b.category)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF3E352E)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${b.minutes}${p.t('unitMin')}',
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFD88C6A)),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF7D6B5D), width: 0.7),
          ),
        ),
        const SizedBox(width: 2),
        Text(text, style: const TextStyle(fontSize: 9.5, color: Color(0xFF7A6A5E))),
      ],
    );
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
        Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5)),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(fontSize: 9.5, color: Color(0xFF8C7B6E))),
      ],
    );
  }
}
