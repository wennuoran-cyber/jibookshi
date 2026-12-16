import 'dart:async';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_strings.dart';
import '../models.dart';
import '../providers/reading_provider.dart';
import '../services/dictionary_engine.dart';
import '../widgets/chick_widgets.dart';

class ReaderScreen extends StatefulWidget {
  final BookItem book;
  final int? initialChapterIndex;
  final String? highlightSearchTerm;

  const ReaderScreen({
    super.key,
    required this.book,
    this.initialChapterIndex,
    this.highlightSearchTerm,
  });

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> with WidgetsBindingObserver {
  int _chapterIdx = 0;
  String _selectedText = '';
  String _activeStyle = 'fill';
  String _activeColor = '#FFF2C2';
  bool _showAiCard = false;

  // 실시간 데이터: 배터리, 스크롤 읽기 진행률, 독서 타이머 (백그라운드에서는 자동 일시정지)
  final Battery _battery = Battery();
  int _batteryLevel = 100;
  bool _isCharging = false;
  double _scrollRatio = 0.0;
  int _sessionSeconds = 0;
  bool _isAppActive = true;
  Timer? _timer;
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final maxIdx = (widget.book.chapters.length - 1).clamp(0, 999);
    _chapterIdx = (widget.initialChapterIndex ?? widget.book.lastChapterIndex).clamp(0, maxIdx);

    _initBatteryMonitor();
    _scrollCtrl.addListener(_onScrollUpdated);

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _isAppActive) {
        setState(() => _sessionSeconds++);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.highlightSearchTerm != null && widget.highlightSearchTerm!.isNotEmpty) {
        setState(() {
          _selectedText = widget.highlightSearchTerm!;
          _showAiCard = true;
        });
      }
    });
  }

  Future<void> _initBatteryMonitor() async {
    try {
      final level = await _battery.batteryLevel;
      final state = await _battery.batteryState;
      if (mounted) {
        setState(() {
          _batteryLevel = level;
          _isCharging = state == BatteryState.charging || state == BatteryState.full;
        });
      }
    } catch (_) {
      // 웹 브라우저·일부 데스크톱 환경에서는 안전하게 기본 동작으로 대체
    }
  }

  void _onScrollUpdated() {
    if (!_scrollCtrl.hasClients) return;
    final maxScroll = _scrollCtrl.position.maxScrollExtent;
    final ratio = maxScroll <= 0 ? 1.0 : (_scrollCtrl.offset / maxScroll).clamp(0.0, 1.0);
    if ((ratio - _scrollRatio).abs() > 0.01) {
      setState(() => _scrollRatio = ratio);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppActive = state == AppLifecycleState.resumed;
  }

  double get _computedBookProgress {
    if (widget.book.chapters.isEmpty) return 1.0;
    final total = widget.book.chapters.length;
    return ((_chapterIdx + _scrollRatio) / total).clamp(0.01, 1.0);
  }

  Future<void> _syncSessionAndPop() async {
    final p = context.read<ReadingProvider>();
    await p.recordReadingSession(
      bookId: widget.book.id,
      newProgress: _computedBookProgress,
      lastChapterIndex: _chapterIdx,
      addedSeconds: _sessionSeconds,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _scrollCtrl.removeListener(_onScrollUpdated);
    _scrollCtrl.dispose();
    super.dispose();
  }

  ChapterItem get _currentChapter {
    if (widget.book.chapters.isEmpty) {
      return ChapterItem(index: 1, title: 'Chapter 1', content: 'No content available.');
    }
    return widget.book.chapters[_chapterIdx];
  }

  void _dismissSelectionOverlay() {
    if (_selectedText.isNotEmpty || _showAiCard) {
      FocusScope.of(context).unfocus();
      setState(() {
        _selectedText = '';
        _showAiCard = false;
      });
    }
  }

  TextSpan _buildAnnotatedTextSpan(ReadingProvider p) {
    final content = _currentChapter.content;
    final baseStyle = TextStyle(
      fontSize: p.fontSize,
      height: p.lineHeight,
      color: p.readerTextColor,
    );

    final chapterHighlights = p
        .highlightsForBook(widget.book.id)
        .where((h) => h.chapterIndex == _currentChapter.index && h.text.isNotEmpty)
        .toList();

    if (chapterHighlights.isEmpty) {
      return TextSpan(text: content, style: baseStyle);
    }

    final List<InlineSpan> spans = [];
    int cursor = 0;

    while (cursor < content.length) {
      int nearestStart = content.length;
      HighlightItem? matched;

      for (final h in chapterHighlights) {
        final idx = content.indexOf(h.text, cursor);
        if (idx != -1 && idx < nearestStart) {
          nearestStart = idx;
          matched = h;
        }
      }

      if (matched == null) {
        spans.add(TextSpan(text: content.substring(cursor), style: baseStyle));
        break;
      }

      if (nearestStart > cursor) {
        spans.add(TextSpan(
          text: content.substring(cursor, nearestStart),
          style: baseStyle,
        ));
      }

      final hlColor = Color(int.parse('FF${matched.color.replaceAll('#', '')}', radix: 16));
      TextStyle hlStyle = baseStyle;
      if (matched.style == 'fill') {
        hlStyle = baseStyle.copyWith(backgroundColor: hlColor.withValues(alpha: 0.78));
      } else if (matched.style == 'wavy') {
        hlStyle = baseStyle.copyWith(
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.wavy,
          decorationColor: const Color(0xFF7FA885),
          decorationThickness: 2.0,
        );
      } else {
        hlStyle = baseStyle.copyWith(
          decoration: TextDecoration.underline,
          decorationColor: const Color(0xFFD88C6A),
          decorationThickness: 2.0,
        );
      }

      spans.add(TextSpan(text: matched.text, style: hlStyle));
      cursor = nearestStart + matched.text.length;
    }

    return TextSpan(children: spans);
  }

  void _openChapterTocSheet(AppStrings s) {
    _dismissSelectionOverlay();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFFAF7F0),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ChickMascot(pose: ChickPose.reading, size: 32),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('${widget.book.title} · ${s.tr('toc_title')}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.book.chapters.length,
                itemBuilder: (_, idx) {
                  final ch = widget.book.chapters[idx];
                  final isCur = idx == _chapterIdx;
                  return ListTile(
                    title: Text(
                      ch.title,
                      style: TextStyle(
                        fontWeight: isCur ? FontWeight.bold : FontWeight.normal,
                        color: isCur ? const Color(0xFFD88C6A) : const Color(0xFF3E352E),
                      ),
                    ),
                    trailing: isCur ? const Icon(Icons.check, color: Color(0xFFD88C6A)) : null,
                    onTap: () {
                      setState(() {
                        _chapterIdx = idx;
                        _scrollRatio = 0.0;
                        _selectedText = '';
                        _showAiCard = false;
                      });
                      if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openNoteDialog(AppStrings s) {
    if (_selectedText.isEmpty) return;
    final formKey = GlobalKey<FormState>();
    final noteCtrl = TextEditingController();
    final quote = _selectedText;
    final pct = (_computedBookProgress * 100).round();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF7F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            const ChickMascot(pose: ChickPose.reading, size: 32),
            const SizedBox(width: 8),
            Text(s.tr('note_dialog_title'),
                style: const TextStyle(fontSize: 17, color: Color(0xFF3E352E))),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF2C2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '“$quote”\n${_currentChapter.title} · $pct%',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF5D4A3E)),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: noteCtrl,
                maxLines: 4,
                maxLength: 300,
                decoration: InputDecoration(
                  hintText: s.tr('note_hint'),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFE57F),
              foregroundColor: const Color(0xFF3E352E),
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await context.read<ReadingProvider>().saveNote(
                    bookId: widget.book.id,
                    chapterIndex: _currentChapter.index,
                    quote: quote,
                    content: noteCtrl.text.trim(),
                    progressText: '${_currentChapter.title} · $pct%',
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              _dismissSelectionOverlay();
            },
            child: Text(s.tr('save_note')),
          ),
        ],
      ),
    );
  }

  void _openSettingsSheet() {
    _dismissSelectionOverlay();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFAF7F0),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Consumer<ReadingProvider>(
        builder: (context, p, _) {
          final s = p.s;
          final bookBookmarks = p.bookmarksForBook(widget.book.id);
          final bookNotes = p.notesForBook(widget.book.id);
          final bookHighlights = p.highlightsForBook(widget.book.id);

          return DraggableScrollableSheet(
            initialChildSize: 0.75,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            expand: false,
            builder: (_, scrollController) {
              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD5CFC4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // 1. 밝기 조절 (안경 쓴 병아리가 슬라이더 손잡이를 겸하므로 옆에 병아리 머리를 중복 배치하지 않음)
                  Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: Text(s.tr('set_brightness'),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                      const Icon(Icons.wb_sunny_outlined, size: 15, color: Color(0xFF7A6A5E)),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: const Color(0xFFD88C6A),
                            inactiveTrackColor: const Color(0xFFE5DEC9),
                            thumbShape: const ChickSliderThumbShape(thumbSize: 26),
                          ),
                          child: Slider(
                            value: p.brightness,
                            min: 0.3,
                            max: 1.0,
                            onChanged: (v) => p.updateReaderSettings(newBrightness: v),
                          ),
                        ),
                      ),
                      Text(s.tr('set_system'),
                          style: const TextStyle(fontSize: 11, color: Color(0xFF6E5D52))),
                      Transform.scale(
                        scale: 0.72,
                        child: Switch(
                          value: p.followSystemBrightness,
                          activeThumbColor: Colors.white,
                          activeTrackColor: const Color(0xFFD88C6A),
                          onChanged: (v) => p.updateReaderSettings(newFollowSystem: v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // 2. 서체
                                    Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 48,
                        child: Text(s.tr('set_font'),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          children: ['Noto Serif', 'Apple Sans', 'Classic'].map((f) {
                            final sel = p.fontFamily == f;
                            return ChoiceChip(
                              label: Text(f, style: const TextStyle(fontSize: 11.5)),
                              selected: sel,
                              selectedColor: const Color(0xFFFFE57F),
                              onSelected: (_) => p.updateReaderSettings(newFont: f),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // 3. 글자 크기 (안경 쓴 병아리가 드래그 손잡이를 겸하므로 불필요한 병아리 머리 제거)
                  Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: Text(s.tr('set_size'),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                      const Text('A-', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: const Color(0xFFD88C6A),
                            inactiveTrackColor: const Color(0xFFE5DEC9),
                            thumbShape: const ChickSliderThumbShape(thumbSize: 30),
                          ),
                          child: Slider(
                            value: p.fontSize,
                            min: 14,
                            max: 24,
                            divisions: 5,
                            onChanged: (v) {
                              HapticFeedback.selectionClick();
                              p.updateReaderSettings(newFontSize: v);
                            },
                          ),
                        ),
                      ),
                      const Text('A+', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 56, right: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('14', style: TextStyle(fontSize: 10, color: Color(0xFF8C7B6E))),
                        Text('16', style: TextStyle(fontSize: 10, color: Color(0xFF8C7B6E))),
                        Text('18', style: TextStyle(fontSize: 10, color: Color(0xFF8C7B6E))),
                        Text('20', style: TextStyle(fontSize: 10, color: Color(0xFF8C7B6E))),
                        Text('22', style: TextStyle(fontSize: 10, color: Color(0xFF8C7B6E))),
                        Text('24', style: TextStyle(fontSize: 10, color: Color(0xFF8C7B6E))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // 4. 줄간격
                  Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: Text(s.tr('set_spacing'),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                      ...[
                        {'label': s.tr('sp_narrow'), 'val': 1.45},
                        {'label': s.tr('sp_normal'), 'val': 1.75},
                        {'label': s.tr('sp_wide'), 'val': 2.05},
                      ].map((item) {
                        final val = item['val'] as double;
                        final sel = (p.lineHeight - val).abs() < 0.05;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(item['label'] as String, style: const TextStyle(fontSize: 12)),
                            selected: sel,
                            selectedColor: const Color(0xFFFFE57F),
                            onSelected: (_) => p.updateReaderSettings(newLineHeight: val),
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // 5. 배경 테마
                  Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: Text(s.tr('set_theme'),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                      ...[
                        {'idx': 0, 'name': s.tr('th_ivory'), 'color': const Color(0xFFFAF7F0)},
                        {'idx': 1, 'name': s.tr('th_parchment'), 'color': const Color(0xFFF4EBD9)},
                        {'idx': 2, 'name': s.tr('th_green'), 'color': const Color(0xFFE5EFE6)},
                        {'idx': 3, 'name': s.tr('th_dark'), 'color': const Color(0xFF1F1F22)},
                      ].map((t) {
                        final idx = t['idx'] as int;
                        final sel = p.themeIndex == idx;
                        return GestureDetector(
                          onTap: () => p.updateReaderSettings(newTheme: idx),
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: t['color'] as Color,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: sel ? const Color(0xFFD88C6A) : const Color(0xFFD5CFC4),
                                width: sel ? 2 : 1,
                              ),
                            ),
                            child: Text(
                              t['name'] as String,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: idx == 3 ? Colors.white : const Color(0xFF3E352E),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // 6. 여백 표시
                  Row(
                    children: [
                      Text(s.tr('set_margin'),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                      const SizedBox(width: 6),
                      _miniSwitch(s.tr('m_battery'), p.showBattery,
                          (v) => p.updateReaderSettings(newBattery: v)),
                      _miniSwitch(s.tr('m_progress'), p.showProgress,
                          (v) => p.updateReaderSettings(newProgress: v)),
                      _miniSwitch(s.tr('m_duration'), p.showDuration,
                          (v) => p.updateReaderSettings(newDuration: v)),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      Text(
                        '${s.tr('book_records')} (${bookBookmarks.length + bookNotes.length + bookHighlights.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(width: 6),
                      const ChickMascot(pose: ChickPose.reading, size: 28),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...bookBookmarks.map(
                    (bm) => Card(
                      color: const Color(0xFFFFF8EE),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFF3D3C8)),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.favorite, color: Color(0xFFEF6B6B), size: 18),
                        title: Text(bm.chapterTitle,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: Text(bm.snippet, maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () {
                          Navigator.pop(ctx);
                          final idx = widget.book.chapters
                              .indexWhere((c) => c.index == bm.chapterIndex);
                          if (idx != -1) setState(() => _chapterIdx = idx);
                        },
                      ),
                    ),
                  ),
                  ...bookNotes.map(
                    (note) => Card(
                      color: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFE5DEC9)),
                      ),
                      child: ListTile(
                        title: Text('“${note.quote}”',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: Text('${note.content}\n${note.progressText}',
                            style: const TextStyle(fontSize: 12)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 16, color: Color(0xFF8C7B6E)),
                          onPressed: () => p.removeNote(note.id),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          final idx = widget.book.chapters
                              .indexWhere((c) => c.index == note.chapterIndex);
                          if (idx != -1) setState(() => _chapterIdx = idx);
                        },
                      ),
                    ),
                  ),
                  ...bookHighlights.map(
                    (hl) => Card(
                      color: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFE5DEC9)),
                      ),
                      child: ListTile(
                        title: Text('“${hl.text}”',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        subtitle: Text(hl.progressText, style: const TextStyle(fontSize: 11)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 16, color: Color(0xFF8C7B6E)),
                          onPressed: () => p.removeHighlight(hl.id),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          final idx = widget.book.chapters
                              .indexWhere((c) => c.index == hl.chapterIndex);
                          if (idx != -1) setState(() => _chapterIdx = idx);
                        },
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _miniSwitch(String label, bool val, ValueChanged<bool> onChanged) {
    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label, style: const TextStyle(fontSize: 10.5))),
          Transform.scale(
            scale: 0.65,
            child: Switch(
              value: val,
              activeThumbColor: Colors.white,
              activeTrackColor: const Color(0xFFD88C6A),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  String _formatSessionTimer() {
    final mins = _sessionSeconds ~/ 60;
    final secs = _sessionSeconds % 60;
    return '${mins}m ${secs.toString().padLeft(2, '0')}s';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReadingProvider>();
    final s = p.s;
    final isCurrentPageBookmarked = p.bookmarksForBook(widget.book.id).any(
      (bm) => bm.chapterIndex == _currentChapter.index,
    );
    final livePercent = (_computedBookProgress * 100).round();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _syncSessionAndPop();
      },
      child: Scaffold(
        backgroundColor: p.readerBgColor,
        appBar: AppBar(
          backgroundColor: p.readerBgColor,
          elevation: 0,
          leadingWidth: 96,
          leading: Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back_ios_new, size: 18, color: p.readerTextColor),
                onPressed: _syncSessionAndPop,
              ),
              IconButton(
                icon: Icon(Icons.format_list_bulleted, size: 20, color: p.readerTextColor),
                onPressed: () => _openChapterTocSheet(s),
              ),
            ],
          ),
          title: Text(
            _currentChapter.title,
            style: TextStyle(fontSize: 14, color: p.readerTextColor.withValues(alpha: 0.78)),
          ),
          centerTitle: true,
          actions: [
            // 우측 상단 하트 병아리: 현재 페이지 책갈피 저장/해제
            GestureDetector(
              onTap: () async {
                HapticFeedback.lightImpact();
                final snippet = _currentChapter.content.length > 36
                    ? '${_currentChapter.content.substring(0, 36)}...'
                    : _currentChapter.content;
                final added = await p.togglePageBookmark(
                  bookId: widget.book.id,
                  chapterIndex: _currentChapter.index,
                  chapterTitle: _currentChapter.title,
                  snippet: snippet,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        added ? s.tr('page_bookmarked') : s.tr('page_unbookmarked'),
                      ),
                    ),
                  );
                }
              },
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  Opacity(
                    opacity: isCurrentPageBookmarked ? 1.0 : 0.65,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: ChickMascot(pose: ChickPose.heart, size: 38),
                    ),
                  ),
                  if (isCurrentPageBookmarked)
                    Positioned(
                      right: 4,
                      top: 6,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEF6B6B),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            GestureDetector(
              onTap: _openSettingsSheet,
              child: const Padding(
                padding: EdgeInsets.only(right: 12, left: 4),
                child: ChickMascot(pose: ChickPose.gear, size: 38),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _dismissSelectionOverlay,
            child: Stack(
              children: [
                Positioned.fill(
                  child: SingleChildScrollView(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(24, 18, 24, 180),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText.rich(
                          _buildAnnotatedTextSpan(p),
                          onTap: _dismissSelectionOverlay,
                          onSelectionChanged: (selection, cause) {
                            if (selection.isValid && !selection.isCollapsed) {
                              final text = selection.textInside(_currentChapter.content).trim();
                              if (text.isNotEmpty) {
                                setState(() {
                                  _selectedText = text;
                                  _showAiCard = false;
                                });
                              }
                            }
                          },
                        ),
                        const SizedBox(height: 36),
                        // 이전 챕터 / 다음 챕터 빠른 이동 버튼
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (_chapterIdx > 0)
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _chapterIdx--;
                                    _scrollRatio = 0.0;
                                    _dismissSelectionOverlay();
                                  });
                                  _scrollCtrl.jumpTo(0);
                                },
                                child: Text(s.tr('prev_chapter'),
                                    style: const TextStyle(color: Color(0xFFD88C6A))),
                              )
                            else
                              const SizedBox.shrink(),
                            if (_chapterIdx < widget.book.chapters.length - 1)
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _chapterIdx++;
                                    _scrollRatio = 0.0;
                                    _dismissSelectionOverlay();
                                  });
                                  _scrollCtrl.jumpTo(0);
                                },
                                child: Text(s.tr('next_chapter'),
                                    style: const TextStyle(color: Color(0xFFD88C6A))),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // 화면 왼쪽 아래에 나란히 자동 기록: 실제 배터리 · 실시간 진행률 · 독서 타이머
                if (p.showBattery || p.showProgress || p.showDuration)
                  Positioned(
                    left: 22,
                    bottom: 12,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (p.showBattery) ...[
                          Icon(
                            _isCharging
                                ? Icons.battery_charging_full_rounded
                                : Icons.battery_5_bar_rounded,
                            size: 14,
                            color: p.readerTextColor.withValues(alpha: 0.55),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '$_batteryLevel%',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.readerTextColor.withValues(alpha: 0.55),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        if (p.showProgress) ...[
                          Text(
                            '${s.tr('progress_prefix')} $livePercent%',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.readerTextColor.withValues(alpha: 0.55),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        if (p.showDuration)
                          Text(
                            '${s.tr('duration_prefix')} ${_formatSessionTimer()}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.readerTextColor.withValues(alpha: 0.55),
                            ),
                          ),
                      ],
                    ),
                  ),

                // 미니멀 단어 선택 툴바 (단일 언어 제목 + 아이콘 버튼, 불필요한 글자 없음)
                if (_selectedText.isNotEmpty)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: _showAiCard ? 198 : 40,
                    child: GestureDetector(
                      onTap: () {},
                      child: _buildMinimalSelectionBar(p, s, livePercent),
                    ),
                  ),

                // 2단 풀이 AI 사전 카드 (단어 본의 + 문맥 풀이)
                if (_selectedText.isNotEmpty && _showAiCard)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 40,
                    child: GestureDetector(
                      onTap: () {},
                      child: _buildDualAiDictionaryCard(p, s),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMinimalSelectionBar(ReadingProvider p, AppStrings s, int livePercent) {
    final colors = ['#FFF2C2', '#B7DFB9', '#F5B5AE', '#B6D5F2'];
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(18),
      color: const Color(0xFFFAF7F0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF8C7B6E), width: 1.2),
        ),
        child: Row(
          children: [
            // 1. 밑줄 (단일 언어 제목 + 아이콘)
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(s.tr('tool_highlight'),
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _pureIconStyleBtn('fill', Icons.format_color_fill_rounded),
                      _pureIconStyleBtn('wavy', Icons.waves_rounded),
                      _pureIconStyleBtn('underline', Icons.format_underlined_rounded),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: colors.map((hex) {
                      final c = Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
                      return GestureDetector(
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          setState(() => _activeColor = hex);
                          await p.saveHighlight(
                            bookId: widget.book.id,
                            chapterIndex: _currentChapter.index,
                            text: _selectedText,
                            style: _activeStyle,
                            color: hex,
                            progressText: '${_currentChapter.title} · $livePercent%',
                          );
                        },
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _activeColor == hex
                                  ? const Color(0xFF3E352E)
                                  : Colors.black26,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            Container(
                width: 1,
                height: 62,
                color: const Color(0xFFE0D6C5),
                margin: const EdgeInsets.symmetric(horizontal: 8)),
            // 2. AI 사전 (단일 언어 제목 + 통일된 병아리 아이콘)
            Expanded(
              flex: 3,
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _showAiCard = !_showAiCard);
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.tr('tool_dict'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    const ChickMascot(pose: ChickPose.glassesHead, size: 36),
                  ],
                ),
              ),
            ),
            Container(
                width: 1,
                height: 62,
                color: const Color(0xFFE0D6C5),
                margin: const EdgeInsets.symmetric(horizontal: 8)),
            // 3. 노트 (단일 언어 제목 + 통일된 병아리 아이콘)
            Expanded(
              flex: 3,
              child: GestureDetector(
                onTap: () => _openNoteDialog(s),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.tr('tool_note'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    const ChickMascot(pose: ChickPose.reading, size: 36),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pureIconStyleBtn(String key, IconData icon) {
    final sel = _activeStyle == key;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _activeStyle = key);
      },
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFFFE57F) : const Color(0xFFF0E9DC),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: const Color(0xFF3E352E)),
      ),
    );
  }

  Widget _buildDualAiDictionaryCard(ReadingProvider p, AppStrings s) {
    final result = AiDictionaryEngine.lookup(_selectedText, _currentChapter.content);
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(16),
      color: const Color(0xFFFAF7F0),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD5CFC4)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ChickMascot(pose: ChickPose.glassesHead, size: 24),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${result.word}  ${result.phonetic} (${result.pos})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFE57F),
                    foregroundColor: const Color(0xFF3E352E),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () async {
                    HapticFeedback.lightImpact();
                    await p.saveWord(
                      bookId: widget.book.id,
                      bookTitle: widget.book.title,
                      chapterIndex: _currentChapter.index,
                      word: result.word,
                      phonetic: result.phonetic,
                      pos: result.pos,
                      coreMeaning: result.coreMeaning,
                      contextMeaning: result.contextMeaning,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.tr('word_saved'))),
                      );
                    }
                  },
                  child: Text(s.tr('save_word'),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // 1. 단어 본의
            Text(
              '• ${s.tr('ai_core_label')}: ${result.coreMeaning}',
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF3E352E)),
            ),
            const SizedBox(height: 4),
            // 2. 문맥을 반영한 풀이
            Text(
              '• ${s.tr('ai_ctx_label')}: ${result.contextMeaning}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF6E5D52)),
            ),
          ],
        ),
      ),
    );
  }
}
