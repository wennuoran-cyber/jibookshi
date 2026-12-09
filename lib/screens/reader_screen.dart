import 'dart:async';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../data/dictionary.dart';
import '../models.dart';
import '../providers/reading_provider.dart';
import '../widgets/chick_widgets.dart';

class ReaderScreen extends StatefulWidget {
  final BookItem book;
  final int? initialChapterIndex; // chapters 리스트 내 위치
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

class _Mark {
  final int start;
  final int end;
  final HighlightItem? h; // null → 검색 결과
  _Mark(this.start, this.end, this.h);
}

class _ReaderScreenState extends State<ReaderScreen> with WidgetsBindingObserver {
  late final ReadingProvider _provider;
  int _chapterIdx = 0;

  String _selectedText = '';
  int _selStart = 0;
  int _selEnd = 0;
  String _activeStyle = 'fill';
  String _activeColor = '#FFF2C2';
  bool _showAiCard = false;
  DictAnalysis? _analysis;

  // 실시간 독서 시간 / 진행률 (ValueNotifier → 본문 재빌드 없이 상태바만 갱신)
  final ValueNotifier<int> _secondsVN = ValueNotifier<int>(0);
  final ValueNotifier<double> _ratioVN = ValueNotifier<double>(0);
  int _committedSeconds = 0;
  bool _paused = false;
  Timer? _timer;
  final ScrollController _scrollCtrl = ScrollController();

  // 챕터 내 검색
  bool _showSearch = false;
  String _searchTerm = '';
  int _matchPtr = 0;
  final TextEditingController _searchCtrl = TextEditingController();

  // 실제 배터리 (웹/미지원 환경에서는 null → 항목 숨김)
  Battery? _battery;
  int? _batteryLevel;
  bool _charging = false;
  Timer? _batteryTimer;

  @override
  void initState() {
    super.initState();
    _provider = context.read<ReadingProvider>();
    WidgetsBinding.instance.addObserver(this);

    final saved = _provider.positionOf(widget.book.id);
    final last = (widget.book.chapters.length - 1).clamp(0, 9999);
    if (widget.initialChapterIndex != null) {
      _chapterIdx = widget.initialChapterIndex!.clamp(0, last);
    } else if (saved != null) {
      _chapterIdx = ((saved['c'] as num?)?.toInt() ?? 0).clamp(0, last);
    }

    _scrollCtrl.addListener(_onScroll);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_paused || !mounted) return;
      _secondsVN.value++;
      if (_secondsVN.value % 30 == 0) _commitReading(notify: false);
    });
    _initBattery();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _provider.loadBookAnnotations(widget.book.id);
      final term = widget.highlightSearchTerm;
      if (term != null && term.isNotEmpty) {
        final content = _currentChapter.content;
        final idx = content.toLowerCase().indexOf(term.toLowerCase());
        setState(() {
          _searchTerm = term;
          _selectedText = term;
          _selStart = idx == -1 ? 0 : idx;
          _selEnd = idx == -1 ? term.length : idx + term.length;
          _openAiCard();
        });
        _scrollToOffset(idx);
      } else if (widget.initialChapterIndex == null && saved != null) {
        _restoreScroll((saved['r'] as num?)?.toDouble() ?? 0);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (!active && !_paused) {
      _commitReading(notify: false);
      _provider.flush();
    }
    _paused = !active;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _batteryTimer?.cancel();
    _commitReading(notify: false); // 退出时累加到今天的统计
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    _secondsVN.dispose();
    _ratioVN.dispose();
    super.dispose();
  }

  void _commitReading({required bool notify}) {
    final delta = _secondsVN.value - _committedSeconds;
    if (delta > 0) {
      _committedSeconds = _secondsVN.value;
      _provider.addReadingSeconds(widget.book, delta, notify: notify);
    }
  }

  Future<void> _initBattery() async {
    try {
      _battery = Battery();
      await _refreshBattery();
      _batteryTimer = Timer.periodic(const Duration(seconds: 60), (_) => _refreshBattery());
    } catch (_) {
      _battery = null;
    }
  }

  Future<void> _refreshBattery() async {
    try {
      final level = await _battery!.batteryLevel;
      final state = await _battery!.batteryState;
      if (!mounted) return;
      setState(() {
        _batteryLevel = level;
        _charging = state == BatteryState.charging || state == BatteryState.full;
      });
    } catch (_) {
      // Web 등 미지원 플랫폼: 조용히 숨김
      _batteryTimer?.cancel();
      if (mounted) setState(() => _batteryLevel = null);
    }
  }

  // ───────── 스크롤 · 진행률 ─────────
  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final max = _scrollCtrl.position.maxScrollExtent;
    final r = max <= 0 ? 1.0 : (_scrollCtrl.offset / max).clamp(0.0, 1.0);
    if ((r - _ratioVN.value).abs() < 0.004) return;
    _ratioVN.value = r;
    _provider.saveReadingPosition(widget.book, _chapterIdx, r);
  }

  void _restoreScroll(double ratio) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final max = _scrollCtrl.position.maxScrollExtent;
      _scrollCtrl.jumpTo((ratio * max).clamp(0.0, max));
      _ratioVN.value = max <= 0 ? 1.0 : ratio;
    });
  }

  void _scrollToOffset(int charIdx) {
    if (charIdx < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final len = _currentChapter.content.length.clamp(1, 1 << 30);
      final max = _scrollCtrl.position.maxScrollExtent;
      _scrollCtrl.animateTo((charIdx / len * max).clamp(0.0, max),
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  double get _overallProgress {
    final n = widget.book.chapters.length.clamp(1, 9999);
    return ((_chapterIdx + _ratioVN.value) / n).clamp(0.0, 1.0);
  }

  int get _pct => (_overallProgress * 100).round();

  ChapterItem get _currentChapter {
    if (widget.book.chapters.isEmpty) {
      return ChapterItem(index: 1, title: 'Chapter 1', content: 'No content available.');
    }
    return widget.book.chapters[_chapterIdx];
  }

  void _goChapter(int i) {
    if (i < 0 || i >= widget.book.chapters.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _chapterIdx = i;
      _selectedText = '';
      _showAiCard = false;
      _ratioVN.value = 0;
    });
    _provider.saveReadingPosition(widget.book, i, 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
    });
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

  void _openAiCard() {
    final content = _currentChapter.content;
    final sentence = DictionaryService.sentenceAround(content, _selStart, _selEnd);
    _analysis = DictionaryService.analyze(_selectedText, sentence);
    _showAiCard = true;
  }

  // ───────── 본문 (하이라이트 + 검색 표시) ─────────
  List<int> _searchMatches() {
    final q = _searchTerm.trim().toLowerCase();
    if (q.isEmpty) return [];
    final lower = _currentChapter.content.toLowerCase();
    final out = <int>[];
    var i = lower.indexOf(q);
    while (i != -1) {
      out.add(i);
      i = lower.indexOf(q, i + q.length);
    }
    return out;
  }

  Color _hex(String hex) => Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));

  TextSpan _buildAnnotatedTextSpan(ReadingProvider p) {
    final content = _currentChapter.content;
    final baseStyle = TextStyle(
      fontSize: p.fontSize,
      height: p.lineHeight,
      color: p.readerTextColor,
      fontFamily: p.readerFontName,
    );

    final marks = <_Mark>[];
    for (final h in p.currentHighlights.where(
        (h) => h.chapterIndex == _currentChapter.index && h.text.isNotEmpty)) {
      var i = content.indexOf(h.text);
      while (i != -1) {
        marks.add(_Mark(i, i + h.text.length, h));
        i = content.indexOf(h.text, i + h.text.length);
      }
    }
    marks.sort((a, b) => a.start.compareTo(b.start));
    final cleaned = <_Mark>[];
    var lastEnd = 0;
    for (final m in marks) {
      if (m.start >= lastEnd) {
        cleaned.add(m);
        lastEnd = m.end;
      }
    }
    final q = _searchTerm.trim();
    if (q.isNotEmpty) {
      for (final s in _searchMatches()) {
        final e = s + q.length;
        final overlap = cleaned.any((m) => s < m.end && e > m.start);
        if (!overlap) cleaned.add(_Mark(s, e, null));
      }
      cleaned.sort((a, b) => a.start.compareTo(b.start));
    }
    if (cleaned.isEmpty) return TextSpan(text: content, style: baseStyle);

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final m in cleaned) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: content.substring(cursor, m.start), style: baseStyle));
      }
      TextStyle st = baseStyle;
      final h = m.h;
      if (h == null) {
        st = baseStyle.copyWith(backgroundColor: const Color(0xFFFFB86B).withValues(alpha: 0.55));
      } else if (h.style == 'fill') {
        st = baseStyle.copyWith(backgroundColor: _hex(h.color).withValues(alpha: 0.78));
      } else if (h.style == 'wavy') {
        st = baseStyle.copyWith(
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.wavy,
          decorationColor: _hex(h.color),
          decorationThickness: 2.0,
        );
      } else {
        st = baseStyle.copyWith(
          decoration: TextDecoration.underline,
          decorationColor: _hex(h.color),
          decorationThickness: 2.0,
        );
      }
      spans.add(TextSpan(text: content.substring(m.start, m.end), style: st));
      cursor = m.end;
    }
    if (cursor < content.length) {
      spans.add(TextSpan(text: content.substring(cursor), style: baseStyle));
    }
    return TextSpan(children: spans);
  }

  HighlightItem? _matchingHighlight(ReadingProvider p) {
    if (_selectedText.isEmpty) return null;
    for (final h in p.currentHighlights) {
      if (h.chapterIndex != _currentChapter.index) continue;
      if (h.text == _selectedText ||
          h.text.contains(_selectedText) ||
          _selectedText.contains(h.text)) {
        return h;
      }
    }
    return null;
  }

  // ───────── 다이얼로그 / 시트 ─────────
  void _openChapterTocSheet() {
    _dismissSelectionOverlay();
    final p = _provider;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFFAF7F0),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: Padding(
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
                      child: Text('${widget.book.title} · ${p.t('toc')}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: widget.book.chapters.asMap().entries.map((e) {
                      final isCur = e.key == _chapterIdx;
                      return ListTile(
                        title: Text(
                          e.value.title,
                          style: TextStyle(
                            fontWeight: isCur ? FontWeight.bold : FontWeight.normal,
                            color: isCur ? const Color(0xFFD88C6A) : const Color(0xFF3E352E),
                          ),
                        ),
                        trailing: isCur ? const Icon(Icons.check, color: Color(0xFFD88C6A)) : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          _goChapter(e.key);
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openNoteDialog() {
    if (_selectedText.isEmpty) return;
    final p = _provider;
    final formKey = GlobalKey<FormState>();
    final noteCtrl = TextEditingController();
    final quote = _selectedText;
    final chapter = _currentChapter;
    final progressText = '${chapter.title} · $_pct%';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF7F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            const ChickMascot(pose: ChickPose.reading, size: 34),
            const SizedBox(width: 8),
            Expanded(
              child: Text(p.t('noteTitle'),
                  style: const TextStyle(fontSize: 17, color: Color(0xFF3E352E))),
            ),
          ],
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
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
                  child: Text('“$quote”\n${chapter.title}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF5D4A3E))),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: noteCtrl,
                  maxLines: 4,
                  maxLength: 300,
                  decoration: InputDecoration(
                    hintText: p.t('noteHint'),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? p.t('noteEmpty') : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx), child: Text(p.t('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFE57F),
              foregroundColor: const Color(0xFF3E352E),
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await p.saveNote(
                bookId: widget.book.id,
                chapterIndex: chapter.index,
                quote: quote,
                content: noteCtrl.text.trim(),
                progressText: progressText,
              );
              HapticFeedback.lightImpact();
              if (ctx.mounted) Navigator.pop(ctx);
              _dismissSelectionOverlay();
              if (mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(p.t('noteSavedMsg'))));
              }
            },
            child: Text(p.t('noteSave')),
          ),
        ],
      ),
    );
  }

  SliderThemeData _chickSlider(BuildContext context) => SliderTheme.of(context).copyWith(
        trackHeight: 5,
        activeTrackColor: const Color(0xFFD88C6A),
        inactiveTrackColor: const Color(0xFFE5DEC9),
        thumbShape: const ChickThumbShape(size: 38),
        overlayColor: Colors.transparent,
        overlayShape: SliderComponentShape.noOverlay,
        tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 1.6),
        activeTickMarkColor: Colors.white70,
        inactiveTickMarkColor: const Color(0xFFD5CFC4),
      );

  void _openSettingsSheet() {
    _dismissSelectionOverlay();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFAF7F0),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => Consumer<ReadingProvider>(
        builder: (context, p, _) {
          return DraggableScrollableSheet(
            initialChildSize: 0.74,
            minChildSize: 0.45,
            maxChildSize: 0.94,
            expand: false,
            builder: (_, scrollController) {
              return SafeArea(
                top: false,
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                            color: const Color(0xFFD5CFC4), borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // 밝기 — 戴眼镜的小鸡就是滑块旋钮
                    Row(
                      children: [
                        SizedBox(
                            width: 52,
                            child: Text(p.t('brightness'),
                                style: const TextStyle(fontWeight: FontWeight.w600))),
                        const Icon(Icons.brightness_low, size: 16, color: Color(0xFF8C7B6E)),
                        Expanded(
                          child: SliderTheme(
                            data: _chickSlider(context),
                            child: Slider(
                              value: p.brightness,
                              min: 0.3,
                              max: 1.0,
                              onChanged: p.followSystemBrightness
                                  ? null
                                  : (v) => p.updateReaderSettings(newBrightness: v),
                              onChangeEnd: (_) => HapticFeedback.lightImpact(),
                            ),
                          ),
                        ),
                        const Icon(Icons.brightness_high, size: 16, color: Color(0xFF8C7B6E)),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(p.t('systemSetting'),
                            style: const TextStyle(fontSize: 11.5, color: Color(0xFF6E5D52))),
                        Transform.scale(
                          scale: 0.75,
                          child: Switch(
                            value: p.followSystemBrightness,
                            activeThumbColor: Colors.white,
                            activeTrackColor: const Color(0xFFD88C6A),
                            onChanged: (v) {
                              HapticFeedback.selectionClick();
                              p.updateReaderSettings(newFollowSystem: v);
                            },
                          ),
                        ),
                      ],
                    ),
                    // 서체
                    Row(
                      children: [
                        SizedBox(
                            width: 52,
                            child: Text(p.t('font'),
                                style: const TextStyle(fontWeight: FontWeight.w600))),
                        ...['Noto Serif', 'Apple Sans', 'Classic'].map((f) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(f, style: const TextStyle(fontSize: 12)),
                              selected: p.fontFamily == f,
                              selectedColor: const Color(0xFFFFE57F),
                              onSelected: (_) => p.updateReaderSettings(newFont: f),
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // 글자 크기 — 小鸡旋钮
                    Row(
                      children: [
                        SizedBox(
                            width: 52,
                            child: Text(p.t('size'),
                                style: const TextStyle(fontWeight: FontWeight.w600))),
                        const Text('A', style: TextStyle(fontSize: 12)),
                        Expanded(
                          child: SliderTheme(
                            data: _chickSlider(context),
                            child: Slider(
                              value: p.fontSize,
                              min: 14,
                              max: 22,
                              divisions: 4,
                              onChanged: (v) {
                                if (v != p.fontSize) HapticFeedback.selectionClick();
                                p.updateReaderSettings(newFontSize: v);
                              },
                            ),
                          ),
                        ),
                        const Text('A', style: TextStyle(fontSize: 20)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // 줄간격
                    Row(
                      children: [
                        SizedBox(
                            width: 52,
                            child: Text(p.t('lineSpacing'),
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                        ...[
                          {'k': 'narrow', 'val': 1.45},
                          {'k': 'normal', 'val': 1.75},
                          {'k': 'wide', 'val': 2.05},
                        ].map((item) {
                          final val = item['val'] as double;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(p.t(item['k'] as String),
                                  style: const TextStyle(fontSize: 12)),
                              selected: (p.lineHeight - val).abs() < 0.05,
                              selectedColor: const Color(0xFFFFE57F),
                              onSelected: (_) => p.updateReaderSettings(newLineHeight: val),
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // 배경
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        SizedBox(
                            width: 44,
                            child: Text(p.t('background'),
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                        ...[
                          {'idx': 0, 'k': 'bgIvory', 'color': const Color(0xFFFAF7F0)},
                          {'idx': 1, 'k': 'bgParchment', 'color': const Color(0xFFF4EBD9)},
                          {'idx': 2, 'k': 'bgGreen', 'color': const Color(0xFFE5EFE6)},
                          {'idx': 3, 'k': 'bgNight', 'color': const Color(0xFF1F1F22)},
                        ].map((t) {
                          final idx = t['idx'] as int;
                          final sel = p.themeIndex == idx;
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              p.updateReaderSettings(newTheme: idx);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: t['color'] as Color,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: sel ? const Color(0xFFD88C6A) : const Color(0xFFD5CFC4),
                                  width: sel ? 2 : 1,
                                ),
                              ),
                              child: Text(
                                p.t(t['k'] as String),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: idx == 3 ? Colors.white : const Color(0xFF3E352E)),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // 여백 표시
                    Text(p.t('margins'),
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    Row(
                      children: [
                        _miniSwitch(p.t('battery'), p.showBattery,
                            (v) => p.updateReaderSettings(newBattery: v)),
                        _miniSwitch(p.t('progress'), p.showProgress,
                            (v) => p.updateReaderSettings(newProgress: v)),
                        _miniSwitch(p.t('duration'), p.showDuration,
                            (v) => p.updateReaderSettings(newDuration: v)),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        Text(
                          '${p.t('myRecords')} (${p.currentBookmarks.length + p.currentNotes.length + p.currentHighlights.length})',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(width: 6),
                        const ChickMascot(pose: ChickPose.reading, size: 28),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (p.currentBookmarks.isEmpty &&
                        p.currentNotes.isEmpty &&
                        p.currentHighlights.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(p.t('noRecords'),
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF8C7B6E))),
                      ),
                    ...p.currentBookmarks.map((bm) => _recordCard(
                          color: const Color(0xFFFFF8EE),
                          border: const Color(0xFFF3D3C8),
                          leading: const Icon(Icons.favorite, color: Color(0xFFEF6B6B), size: 18),
                          title: bm.chapterTitle,
                          subtitle: bm.snippet,
                          gotoLabel: p.t('goto'),
                          onDelete: () => p.togglePageBookmark(
                            bookId: bm.bookId,
                            chapterIndex: bm.chapterIndex,
                            chapterTitle: bm.chapterTitle,
                            snippet: bm.snippet,
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            final i = widget.book.chapters.indexWhere((c) => c.index == bm.chapterIndex);
                            if (i != -1) _goChapter(i);
                          },
                        )),
                    ...p.currentNotes.map((n) => _recordCard(
                          color: Colors.white,
                          border: const Color(0xFFE5DEC9),
                          leading: Container(
                            width: 14,
                            height: 8,
                            decoration: BoxDecoration(
                                color: const Color(0xFFFFE57F), borderRadius: BorderRadius.circular(3)),
                          ),
                          title: '“${n.quote}”',
                          subtitle: '${n.content}\n${n.progressText}',
                          gotoLabel: p.t('goto'),
                          onDelete: () => p.removeNote(n.id),
                          onTap: () {
                            Navigator.pop(ctx);
                            final i = widget.book.chapters.indexWhere((c) => c.index == n.chapterIndex);
                            if (i != -1) _goChapter(i);
                            final at = _currentChapter.content.indexOf(n.quote);
                            _scrollToOffset(at);
                          },
                        )),
                    ...p.currentHighlights.map((hl) => _recordCard(
                          color: Colors.white,
                          border: const Color(0xFFE5DEC9),
                          leading: Icon(
                            hl.style == 'wavy'
                                ? Icons.waves
                                : (hl.style == 'underline'
                                    ? Icons.format_underlined
                                    : Icons.border_color_outlined),
                            size: 15,
                            color: const Color(0xFFD88C6A),
                          ),
                          title: '“${hl.text}”',
                          subtitle: hl.progressText,
                          gotoLabel: p.t('goto'),
                          onDelete: () => p.removeHighlight(hl.id),
                          onTap: () {
                            Navigator.pop(ctx);
                            final i = widget.book.chapters.indexWhere((c) => c.index == hl.chapterIndex);
                            if (i != -1) _goChapter(i);
                            _scrollToOffset(_currentChapter.content.indexOf(hl.text));
                          },
                        )),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _recordCard({
    required Color color,
    required Color border,
    required Widget leading,
    required String title,
    required String subtitle,
    required String gotoLabel,
    required VoidCallback onDelete,
    required VoidCallback onTap,
  }) {
    return Card(
      color: color,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: border),
      ),
      child: ListTile(
        leading: leading,
        title: Text(title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11.5)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF8C7B6E)),
              onPressed: () {
                HapticFeedback.lightImpact();
                onDelete();
              },
            ),
            Text('$gotoLabel >', style: const TextStyle(color: Color(0xFFD88C6A), fontSize: 12)),
          ],
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _miniSwitch(String label, bool val, ValueChanged<bool> onChanged) {
    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label, style: const TextStyle(fontSize: 11))),
          Transform.scale(
            scale: 0.65,
            child: Switch(
              value: val,
              activeThumbColor: Colors.white,
              activeTrackColor: const Color(0xFFD88C6A),
              onChanged: (v) {
                HapticFeedback.selectionClick();
                onChanged(v);
              },
            ),
          ),
        ],
      ),
    );
  }

  String _formatElapsed(int secs) {
    final m = secs ~/ 60;
    final s = secs % 60;
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }

  // ───────── build ─────────
  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReadingProvider>();
    final chapter = _currentChapter;
    final isBookmarked = p.currentBookmarks
        .any((bm) => bm.bookId == widget.book.id && bm.chapterIndex == chapter.index);
    final statusColor = p.readerTextColor.withValues(alpha: 0.55);
    final matches = _showSearch ? _searchMatches() : const <int>[];
    final isLast = _chapterIdx >= widget.book.chapters.length - 1;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _commitReading(notify: true);
      },
      child: Scaffold(
        backgroundColor: p.readerBgColor,
        appBar: AppBar(
          backgroundColor: p.readerBgColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          leadingWidth: 96,
          leading: Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back_ios_new, size: 18, color: p.readerTextColor),
                onPressed: () => Navigator.pop(context),
              ),
              IconButton(
                icon: Icon(Icons.format_list_bulleted, size: 20, color: p.readerTextColor),
                tooltip: p.t('toc'),
                onPressed: _openChapterTocSheet,
              ),
            ],
          ),
          title: Text(
            chapter.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13.5, color: p.readerTextColor.withValues(alpha: 0.78)),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: p.t('search'),
              icon: Icon(_showSearch ? Icons.search_off : Icons.search,
                  size: 22, color: p.readerTextColor),
              onPressed: () => setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchTerm = '';
                  _searchCtrl.clear();
                }
              }),
            ),
            GestureDetector(
              onTap: () async {
                HapticFeedback.lightImpact();
                final snippet = chapter.content.length > 36
                    ? '${chapter.content.substring(0, 36)}...'
                    : chapter.content;
                final added = await p.togglePageBookmark(
                  bookId: widget.book.id,
                  chapterIndex: chapter.index,
                  chapterTitle: chapter.title,
                  snippet: snippet,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(added ? p.t('bookmarkSaved') : p.t('bookmarkRemoved'))),
                  );
                }
              },
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  Opacity(
                    opacity: isBookmarked ? 1.0 : 0.65,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      child: ChickMascot(pose: ChickPose.heart, size: 34),
                    ),
                  ),
                  if (isBookmarked)
                    Positioned(
                      right: 2,
                      top: 6,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration:
                            const BoxDecoration(color: Color(0xFFEF6B6B), shape: BoxShape.circle),
                      ),
                    ),
                ],
              ),
            ),
            GestureDetector(
              onTap: _openSettingsSheet,
              child: const Padding(
                padding: EdgeInsets.only(right: 10, left: 2),
                child: ChickMascot(pose: ChickPose.gear, size: 34),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _dismissSelectionOverlay,
            child: Stack(
              children: [
                Positioned.fill(
                  child: SingleChildScrollView(
                    controller: _scrollCtrl,
                    padding: EdgeInsets.fromLTRB(24, _showSearch ? 66 : 18, 24, 190),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SelectableText.rich(
                          _buildAnnotatedTextSpan(p),
                          onTap: _dismissSelectionOverlay,
                          onSelectionChanged: (selection, cause) {
                            if (selection.isValid && !selection.isCollapsed) {
                              final text = selection.textInside(chapter.content).trim();
                              if (text.isNotEmpty) {
                                setState(() {
                                  _selectedText = text;
                                  _selStart = selection.start;
                                  _selEnd = selection.end;
                                  _showAiCard = false;
                                });
                              }
                            }
                          },
                        ),
                        const SizedBox(height: 36),
                        // 이전 / 다음 챕터
                        Row(
                          children: [
                            Expanded(
                              child: _chapterNavButton(
                                label: '‹ ${p.t('prevChapter')}',
                                enabled: _chapterIdx > 0,
                                color: p.readerTextColor,
                                onTap: () => _goChapter(_chapterIdx - 1),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _chapterNavButton(
                                label: '${p.t('nextChapter')} ›',
                                enabled: !isLast,
                                color: p.readerTextColor,
                                onTap: () => _goChapter(_chapterIdx + 1),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // 야간 밝기 (시스템 밝기 사용 시 적용 안 함)
                if (!p.followSystemBrightness && p.brightness < 1.0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: (1.0 - p.brightness) * 0.6),
                      ),
                    ),
                  ),

                // 챕터 내 검색바
                if (_showSearch)
                  Positioned(
                    top: 8,
                    left: 14,
                    right: 14,
                    child: Material(
                      elevation: 3,
                      borderRadius: BorderRadius.circular(14),
                      color: const Color(0xFFFAF7F0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          children: [
                            const Icon(Icons.search, size: 18, color: Color(0xFF8C7B6E)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: _searchCtrl,
                                autofocus: true,
                                style: const TextStyle(fontSize: 14, color: Color(0xFF3E352E)),
                                decoration: InputDecoration(
                                  hintText: p.t('searchHint'),
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                                onChanged: (v) => setState(() {
                                  _searchTerm = v;
                                  _matchPtr = 0;
                                }),
                                onSubmitted: (_) {
                                  final m = _searchMatches();
                                  if (m.isNotEmpty) {
                                    _matchPtr = (_matchPtr + 1) % m.length;
                                    _scrollToOffset(m[_matchPtr]);
                                  }
                                },
                              ),
                            ),
                            if (_searchTerm.trim().isNotEmpty)
                              Text('${matches.length} ${p.t('matches')}',
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF8C7B6E))),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.keyboard_arrow_down, size: 22),
                              onPressed: matches.isEmpty
                                  ? null
                                  : () {
                                      _matchPtr = (_matchPtr + 1) % matches.length;
                                      _scrollToOffset(matches[_matchPtr]);
                                    },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // 좌하단 상태바: 실제 배터리 · 실제 진행률 · 실제 독서 시간
                if (p.showBattery || p.showProgress || p.showDuration)
                  Positioned(
                    left: 22,
                    bottom: 12,
                    child: ValueListenableBuilder<double>(
                      valueListenable: _ratioVN,
                      builder: (context, ratio, _) {
                        return ValueListenableBuilder<int>(
                          valueListenable: _secondsVN,
                          builder: (context, secs, _) {
                            final style = TextStyle(fontSize: 11.5, color: statusColor);
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (p.showBattery && _batteryLevel != null) ...[
                                  Icon(_charging ? Icons.battery_charging_full_rounded : Icons.battery_5_bar_rounded,
                                      size: 14, color: statusColor),
                                  const SizedBox(width: 2),
                                  Text('$_batteryLevel%', style: style),
                                  const SizedBox(width: 12),
                                ],
                                if (p.showProgress) ...[
                                  Text('${p.t('progress')} $_pct%', style: style),
                                  const SizedBox(width: 12),
                                ],
                                if (p.showDuration)
                                  Text('${p.t('reading')} ${_formatElapsed(secs)}', style: style),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),

                // 划词工具栏 + AI 词典卡片
                if (_selectedText.isNotEmpty)
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 40,
                    child: GestureDetector(
                      onTap: () {},
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_showAiCard && _analysis != null) ...[
                            _buildAiDictionaryCard(p),
                            const SizedBox(height: 8),
                          ],
                          _buildSelectionFloatingBar(p),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chapterNavButton({
    required String label,
    required bool enabled,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Opacity(
      opacity: enabled ? 1 : 0.28,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: color.withValues(alpha: 0.22)),
            color: color.withValues(alpha: 0.05),
          ),
          child: Text(label, style: TextStyle(fontSize: 13, color: color.withValues(alpha: 0.8))),
        ),
      ),
    );
  }

  // ───────── 划词工具栏 (纯图标 + 单语标签) ─────────
  Widget _buildSelectionFloatingBar(ReadingProvider p) {
    const colors = ['#FFF2C2', '#B7DFB9', '#F5B5AE', '#B6D5F2'];
    final existing = _matchingHighlight(p);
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
        child: IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.t('hlTitle'),
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _styleIconBtn('fill', Icons.border_color_outlined),
                        _styleIconBtn('wavy', Icons.waves),
                        _styleIconBtn('underline', Icons.format_underlined),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ...colors.map((hex) {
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
                                progressText: '${_currentChapter.title} · $_pct%',
                              );
                              if (mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(content: Text(p.t('hlSaved'))));
                              }
                            },
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: _hex(hex),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _activeColor == hex
                                      ? const Color(0xFF3E352E)
                                      : Colors.black26,
                                  width: _activeColor == hex ? 1.8 : 1,
                                ),
                              ),
                            ),
                          );
                        }),
                        if (existing != null)
                          GestureDetector(
                            onTap: () async {
                              HapticFeedback.lightImpact();
                              await p.removeHighlight(existing.id);
                              if (mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(content: Text(p.t('hlDeleted'))));
                              }
                            },
                            child: const Icon(Icons.delete_outline,
                                size: 20, color: Color(0xFFB5544A)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              _vDivider(),
              Expanded(
                flex: 3,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (_showAiCard) {
                        _showAiCard = false;
                      } else {
                        _openAiCard();
                      }
                    });
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const ChickMascot(pose: ChickPose.glassesHead, size: 36),
                      const SizedBox(height: 4),
                      Text(p.t('aiDict'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              _vDivider(),
              Expanded(
                flex: 3,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _openNoteDialog,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const ChickMascot(pose: ChickPose.reading, size: 36),
                      const SizedBox(height: 4),
                      Text(p.t('note'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _vDivider() => Container(
        width: 1,
        color: const Color(0xFFE0D6C5),
        margin: const EdgeInsets.symmetric(horizontal: 8),
      );

  Widget _styleIconBtn(String key, IconData icon) {
    final sel = _activeStyle == key;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _activeStyle = key);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 38,
        height: 32,
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFFFE57F) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: sel ? const Color(0xFFE8B86B) : Colors.transparent),
        ),
        child: Icon(icon, size: 19, color: const Color(0xFF3E352E)),
      ),
    );
  }

  // ───────── AI 词典: 单词本义 + 语境解析 ─────────
  Widget _buildAiDictionaryCard(ReadingProvider p) {
    final a = _analysis!;
    final saved = p.hasWord(widget.book.id, a.word);
    final def = a.defs[p.lang] ?? a.defs['en'] ?? '';
    final nuance = a.nuances[p.lang] ?? a.nuances['en'] ?? '';
    final maxH = MediaQuery.of(context).size.height * 0.46;

    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(16),
      color: const Color(0xFFFAF7F0),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxH),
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
                    a.word,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: saved ? const Color(0xFFE5EFE6) : const Color(0xFFFFE57F),
                    foregroundColor: const Color(0xFF3E352E),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: saved
                      ? null
                      : () async {
                          HapticFeedback.lightImpact();
                          final ok = await p.saveWord(
                            bookId: widget.book.id,
                            bookTitle: widget.book.title,
                            chapterIndex: _currentChapter.index,
                            analysis: a,
                          );
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(ok ? p.t('wordSavedMsg') : p.t('wordExists'))),
                            );
                          }
                        },
                  child: Text(saved ? '✓ ${p.t('saved')}' : '+ ${p.t('save')}',
                      style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ① 单词本义
                    _sectionLabel('①  ${p.t('coreDef')}'),
                    const SizedBox(height: 4),
                    if (a.phonetic.isNotEmpty || a.pos.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Row(
                          children: [
                            if (a.phonetic.isNotEmpty)
                              Text(a.phonetic,
                                  style: const TextStyle(
                                      fontSize: 13, color: Color(0xFF8C7B6E), fontStyle: FontStyle.italic)),
                            if (a.pos.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3E3C8),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(a.pos,
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF7A5C38))),
                              ),
                            ],
                          ],
                        ),
                      ),
                    Text(def, style: const TextStyle(fontSize: 13, color: Color(0xFF3E352E), height: 1.4)),
                    if (a.entry != null && p.lang != 'en')
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(a.entry!.en,
                            style: const TextStyle(fontSize: 11.5, color: Color(0xFF8C7B6E))),
                      ),
                    const Divider(height: 18),
                    // ② 结合上下文解析
                    _sectionLabel('②  ${p.t('contextNuance')}'),
                    const SizedBox(height: 4),
                    if (a.sentence.isNotEmpty)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF2C2).withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('“${a.sentence}”',
                            style: const TextStyle(
                                fontSize: 12, fontStyle: FontStyle.italic, color: Color(0xFF5D4A3E))),
                      ),
                    Text(nuance, style: const TextStyle(fontSize: 12.5, color: Color(0xFF5D4A3E), height: 1.45)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(text,
      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFFD88C6A)));
}
