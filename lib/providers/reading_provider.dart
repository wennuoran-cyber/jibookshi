import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../api.dart';
import '../data/dictionary.dart';
import '../data/seed_data.dart';
import '../l10n.dart';
import '../models.dart';
import '../services/local_store.dart';

/// 오프라인 우선(Local-first) 상태 관리:
///  - 모든 데이터는 shared_preferences 에 즉시 저장 (휴대폰 단독으로 100% 동작)
///  - json-server 는 선택 동기화 (연결 실패해도 오류 없이 무시)
class ReadingProvider extends ChangeNotifier {
  final LocalStore _store = LocalStore();
  final ApiService _api = ApiService();

  bool isLoading = false;
  String? errorMessage;

  // ── 언어 ──
  AppLocale locale = AppLocale.ko;
  String t(String key) => L10n.t(locale, key);
  String get lang => locale.code;
  String tf(String key, Map<String, Object> args) {
    var s = t(key);
    args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }

  String catLabel(String c) => c.startsWith('cat_') ? t(c) : c;

  // ── 데이터 ──
  List<String> categories = ['cat_all', 'cat_fav', 'cat_lit', 'cat_scifi', 'cat_human'];
  List<BookItem> books = [];
  List<WordItem> words = [];
  List<ReadingPlanItem> plans = [];
  List<DailyStatItem> stats = [];
  final List<PageBookmarkItem> _bookmarks = [];
  final List<HighlightItem> _highlights = [];
  final List<NoteItem> _notes = [];
  Map<String, Map<String, dynamic>> positions = {}; // bookId → {c: chapterIdx, r: ratio}
  final Map<String, Set<String>> _deleted = {}; // 동기화용 삭제 기록

  String _activeBookId = '';
  List<PageBookmarkItem> get currentBookmarks =>
      _bookmarks.where((e) => e.bookId == _activeBookId).toList();
  List<HighlightItem> get currentHighlights =>
      _highlights.where((e) => e.bookId == _activeBookId).toList();
  List<NoteItem> get currentNotes => _notes.where((e) => e.bookId == _activeBookId).toList();

  String selectedCategory = 'cat_all';
  String bookSearch = '';

  // ── 읽기 설정 ──
  double brightness = 0.85;
  bool followSystemBrightness = true;
  String fontFamily = 'Noto Serif';
  double fontSize = 18.0;
  double lineHeight = 1.75;
  int themeIndex = 0;
  bool showBattery = true;
  bool showProgress = true;
  bool showDuration = true;
  int dailyGoalMinutes = 60;

  // ── 동기화 ──
  bool syncEnabled = kDebugMode; // 휴대폰 릴리스 빌드에서는 기본 꺼짐
  bool syncing = false;
  String syncStatus = ''; // '', 'ok', 'offline'
  DateTime? lastSync;

  Timer? _persistTimer;

  Color get readerBgColor {
    switch (themeIndex) {
      case 1:
        return const Color(0xFFF4EBD9);
      case 2:
        return const Color(0xFFE5EFE6);
      case 3:
        return const Color(0xFF1F1F22);
      default:
        return const Color(0xFFFAF7F0);
    }
  }

  Color get readerTextColor =>
      themeIndex == 3 ? const Color(0xFFD8D6D0) : const Color(0xFF3E352E);

  String get readerFontName {
    switch (fontFamily) {
      case 'Apple Sans':
        return 'sans-serif';
      case 'Classic':
        return 'Georgia';
      default:
        return 'serif';
    }
  }

  List<BookItem> get filteredBooks {
    Iterable<BookItem> list = books;
    if (selectedCategory == 'cat_fav') {
      list = list.where((b) => b.isFavorite);
    } else if (selectedCategory != 'cat_all') {
      list = list.where((b) => b.category == selectedCategory);
    }
    final q = bookSearch.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where(
          (b) => b.title.toLowerCase().contains(q) || b.author.toLowerCase().contains(q));
    }
    return list.toList();
  }

  // ════════════ 초기화 ════════════
  Future<void> initLoad() async {
    const demoState = String.fromEnvironment('DEMO_STATE');
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      if (demoState == 'loading') {
        await Future.delayed(const Duration(seconds: 30));
      }
      if (demoState == 'error') throw Exception('Local storage error (demo)');
      await _store.init();
      _applySettings(_store.readSettings());
      final data = _store.readData();
      if (data == null) {
        _seed();
        await _persistNow();
      } else {
        _loadFrom(data);
      }
      if (demoState == 'empty') {
        books = [];
        words = [];
        plans = [];
      }
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
    if (errorMessage == null && syncEnabled) unawaited(syncNow());
  }

  void _seed() {
    final seed = jsonDecode(kSeedJson) as Map<String, dynamic>;
    books = (seed['books'] as List)
        .map((e) => BookItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    plans = (seed['plans'] as List)
        .map((e) => ReadingPlanItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    stats = (seed['stats'] as List)
        .map((e) => DailyStatItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    // 기본 단어장 (책마다 원문에 실제 등장하는 단어)
    const picks = <String, List<String>>{
      '1': ['magnificent', 'primeval', 'tiresome', 'odd', 'faint', 'solitude', 'essential', 'invisible'],
      '2': ['cosmos', 'shimmer', 'fundamental', 'profound', 'enigmatic'],
      '3': ['voluntary', 'allocate', 'effortful', 'demand'],
    };
    words = [];
    picks.forEach((bookId, list) {
      final book = books.firstWhere((b) => b.id == bookId);
      for (final w in list) {
        for (final ch in book.chapters) {
          final idx = ch.content.toLowerCase().indexOf(w);
          if (idx == -1) continue;
          final sentence = DictionaryService.sentenceAround(ch.content, idx, idx + w.length);
          final a = DictionaryService.analyze(w, sentence);
          words.add(WordItem(
            id: genId('w'),
            bookId: book.id,
            bookTitle: book.title,
            chapterIndex: ch.index,
            word: w,
            phonetic: a.phonetic,
            pos: a.pos,
            defs: a.defs,
            nuances: a.nuances,
            context: sentence,
          ));
          break;
        }
      }
    });
    categories = ['cat_all', 'cat_fav', 'cat_lit', 'cat_scifi', 'cat_human'];
  }

  void _loadFrom(Map<String, dynamic> d) {
    List<T> parse<T>(String key, T Function(Map<String, dynamic>) f) =>
        (d[key] as List? ?? []).map((e) => f(Map<String, dynamic>.from(e as Map))).toList();

    categories = (d['categories'] as List? ?? categories).map((e) => normalizeCategory(e.toString())).toList();
    books = parse('books', BookItem.fromJson);
    words = parse('words', WordItem.fromJson);
    plans = parse('plans', ReadingPlanItem.fromJson);
    stats = parse('stats', DailyStatItem.fromJson);
    _bookmarks
      ..clear()
      ..addAll(parse('bookmarks', PageBookmarkItem.fromJson));
    _highlights
      ..clear()
      ..addAll(parse('highlights', HighlightItem.fromJson));
    _notes
      ..clear()
      ..addAll(parse('notes', NoteItem.fromJson));
    positions = {
      for (final e in (d['positions'] as Map? ?? {}).entries)
        e.key.toString(): Map<String, dynamic>.from(e.value as Map)
    };
    _deleted.clear();
    (d['deleted'] as Map? ?? {}).forEach((k, v) {
      _deleted[k.toString()] = (v as List).map((e) => e.toString()).toSet();
    });
    for (final b in books) {
      if (!categories.contains(b.category)) categories.add(b.category);
    }
  }

  void _applySettings(Map<String, dynamic>? s) {
    if (s == null) return;
    locale = AppLocale.fromCode(s['locale'] as String? ?? 'ko');
    brightness = (s['brightness'] as num?)?.toDouble() ?? brightness;
    followSystemBrightness = s['followSystem'] as bool? ?? followSystemBrightness;
    fontFamily = s['fontFamily'] as String? ?? fontFamily;
    fontSize = (s['fontSize'] as num?)?.toDouble() ?? fontSize;
    lineHeight = (s['lineHeight'] as num?)?.toDouble() ?? lineHeight;
    themeIndex = s['theme'] as int? ?? themeIndex;
    showBattery = s['showBattery'] as bool? ?? showBattery;
    showProgress = s['showProgress'] as bool? ?? showProgress;
    showDuration = s['showDuration'] as bool? ?? showDuration;
    dailyGoalMinutes = s['dailyGoal'] as int? ?? dailyGoalMinutes;
    syncEnabled = s['syncEnabled'] as bool? ?? syncEnabled;
  }

  // ════════════ 저장 ════════════
  void _persist() {
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 400), _persistNow);
  }

  Future<void> _persistNow() async {
    _persistTimer?.cancel();
    try {
      await _store.writeData({
        'categories': categories,
        'books': books.map((e) => e.toJson()).toList(),
        'words': words.map((e) => e.toJson()).toList(),
        'plans': plans.map((e) => e.toJson()).toList(),
        'stats': stats.map((e) => e.toJson()).toList(),
        'bookmarks': _bookmarks.map((e) => e.toJson()).toList(),
        'highlights': _highlights.map((e) => e.toJson()).toList(),
        'notes': _notes.map((e) => e.toJson()).toList(),
        'positions': positions,
        'deleted': _deleted.map((k, v) => MapEntry(k, v.toList())),
      });
    } catch (_) {}
  }

  Future<void> _saveSettings() async {
    try {
      await _store.writeSettings({
        'locale': locale.code,
        'brightness': brightness,
        'followSystem': followSystemBrightness,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'lineHeight': lineHeight,
        'theme': themeIndex,
        'showBattery': showBattery,
        'showProgress': showProgress,
        'showDuration': showDuration,
        'dailyGoal': dailyGoalMinutes,
        'syncEnabled': syncEnabled,
      });
    } catch (_) {}
  }

  void _markDeleted(String res, String id) {
    _deleted.putIfAbsent(res, () => <String>{}).add(id);
  }

  void _changed() {
    _persist();
    notifyListeners();
  }

  /// 앱이 백그라운드로 갈 때 즉시 저장
  Future<void> flush() => _persistNow();

  // ════════════ 언어 / 설정 ════════════
  void setLocale(AppLocale l) {
    locale = l;
    _saveSettings();
    notifyListeners();
  }

  void updateReaderSettings({
    double? newBrightness,
    bool? newFollowSystem,
    String? newFont,
    double? newFontSize,
    double? newLineHeight,
    int? newTheme,
    bool? newBattery,
    bool? newProgress,
    bool? newDuration,
  }) {
    if (newBrightness != null) brightness = newBrightness;
    if (newFollowSystem != null) followSystemBrightness = newFollowSystem;
    if (newFont != null) fontFamily = newFont;
    if (newFontSize != null) fontSize = newFontSize;
    if (newLineHeight != null) lineHeight = newLineHeight;
    if (newTheme != null) themeIndex = newTheme;
    if (newBattery != null) showBattery = newBattery;
    if (newProgress != null) showProgress = newProgress;
    if (newDuration != null) showDuration = newDuration;
    _saveSettings();
    notifyListeners();
  }

  void setDailyGoal(int minutes) {
    dailyGoalMinutes = minutes.clamp(5, 600);
    _saveSettings();
    notifyListeners();
  }

  void setSyncEnabled(bool v) {
    syncEnabled = v;
    _saveSettings();
    notifyListeners();
    if (v) unawaited(syncNow());
  }

  // ════════════ 책장 / 분류 ════════════
  void setCategory(String cat) {
    selectedCategory = cat;
    notifyListeners();
  }

  void setBookSearch(String q) {
    bookSearch = q;
    notifyListeners();
  }

  bool addCategory(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || categories.contains(trimmed)) return false;
    categories.add(trimmed);
    selectedCategory = trimmed;
    _changed();
    return true;
  }

  bool isBuiltInCategory(String c) => c.startsWith('cat_');

  bool categoryHasBooks(String c) => books.any((b) => b.category == c);

  /// 비어 있는 사용자 분류만 삭제 가능
  bool deleteCategory(String c) {
    if (isBuiltInCategory(c) || categoryHasBooks(c)) return false;
    categories.remove(c);
    if (selectedCategory == c) selectedCategory = 'cat_all';
    _changed();
    return true;
  }

  void _replaceBook(BookItem b) {
    final i = books.indexWhere((x) => x.id == b.id);
    if (i != -1) books[i] = b;
  }

  void toggleBookFavorite(BookItem book) {
    _replaceBook(book.copyWith(isFavorite: !book.isFavorite));
    _changed();
  }

  void moveBookToCategory(BookItem book, String cat) {
    _replaceBook(book.copyWith(category: cat));
    _changed();
  }

  void addNewBook(String title, String author, String category, String firstChapterContent) {
    if (!categories.contains(category)) categories.add(category);
    final book = BookItem(
      id: genId('b'),
      title: title,
      author: author,
      category: category,
      progress: 0.0,
      coverColor: const ['#F3D3C8', '#DCE8DF', '#D4DFEE', '#F5D9DE', '#E8DDB5'][books.length % 5],
      chapters: [
        ChapterItem(
          index: 1,
          title: 'Chapter 1 · Opening',
          content: firstChapterContent.isEmpty
              ? 'Select any English phrase on this page to highlight, look up AI contextual definitions, or jot down a reading note.'
              : firstChapterContent,
        ),
      ],
    );
    books.insert(0, book);
    _changed();
  }

  /// 책 삭제: 관련 하이라이트·노트·책갈피·단어도 함께 정리
  void deleteBook(BookItem book) {
    books.removeWhere((b) => b.id == book.id);
    _markDeleted('books', book.id);
    for (final h in _highlights.where((e) => e.bookId == book.id)) {
      _markDeleted('highlights', h.id);
    }
    for (final n in _notes.where((e) => e.bookId == book.id)) {
      _markDeleted('notes', n.id);
    }
    for (final b in _bookmarks.where((e) => e.bookId == book.id)) {
      _markDeleted('bookmarks', b.id);
    }
    for (final w in words.where((e) => e.bookId == book.id)) {
      _markDeleted('words', w.id);
    }
    _highlights.removeWhere((e) => e.bookId == book.id);
    _notes.removeWhere((e) => e.bookId == book.id);
    _bookmarks.removeWhere((e) => e.bookId == book.id);
    words.removeWhere((e) => e.bookId == book.id);
    positions.remove(book.id);
    _changed();
  }

  // ════════════ 읽기 위치 / 진행률 ════════════
  Map<String, dynamic>? positionOf(String bookId) => positions[bookId];

  /// 스크롤 위치(0~1)와 챕터 인덱스로 전체 진행률 계산 후 저장
  void saveReadingPosition(BookItem book, int chapterListIdx, double ratio) {
    final n = book.chapters.length.clamp(1, 9999);
    final overall = ((chapterListIdx + ratio.clamp(0.0, 1.0)) / n).clamp(0.0, 1.0);
    positions[book.id] = {'c': chapterListIdx, 'r': ratio.clamp(0.0, 1.0)};
    final old = books.firstWhere((b) => b.id == book.id, orElse: () => book);
    final pctChanged = (old.progress * 100).round() != (overall * 100).round();
    _replaceBook(old.copyWith(progress: overall));
    _persist();
    if (pctChanged) notifyListeners();
  }

  // ════════════ 주석: 책갈피 · 하이라이트 · 노트 ════════════
  Future<void> loadBookAnnotations(String bookId) async {
    _activeBookId = bookId;
    notifyListeners();
  }

  Future<bool> togglePageBookmark({
    required String bookId,
    required int chapterIndex,
    required String chapterTitle,
    required String snippet,
  }) async {
    final i = _bookmarks.indexWhere((b) => b.bookId == bookId && b.chapterIndex == chapterIndex);
    if (i != -1) {
      _markDeleted('bookmarks', _bookmarks[i].id);
      _bookmarks.removeAt(i);
      _changed();
      return false;
    }
    _bookmarks.insert(
      0,
      PageBookmarkItem(
        id: genId('m'),
        bookId: bookId,
        chapterIndex: chapterIndex,
        chapterTitle: chapterTitle,
        snippet: snippet,
      ),
    );
    _changed();
    return true;
  }

  Future<void> saveHighlight({
    required String bookId,
    required int chapterIndex,
    required String text,
    required String style,
    required String color,
    required String progressText,
  }) async {
    // 같은 문구에 다시 칠하면 스타일/색만 교체
    _highlights.removeWhere(
        (h) => h.bookId == bookId && h.chapterIndex == chapterIndex && h.text == text);
    _highlights.add(HighlightItem(
      id: genId('h'),
      bookId: bookId,
      chapterIndex: chapterIndex,
      text: text,
      style: style,
      color: color,
      progressText: progressText,
    ));
    _changed();
  }

  Future<void> removeHighlight(String id) async {
    _markDeleted('highlights', id);
    _highlights.removeWhere((e) => e.id == id);
    _changed();
  }

  Future<void> saveNote({
    required String bookId,
    required int chapterIndex,
    required String quote,
    required String content,
    required String progressText,
  }) async {
    _notes.insert(
      0,
      NoteItem(
        id: genId('n'),
        bookId: bookId,
        chapterIndex: chapterIndex,
        quote: quote,
        content: content,
        progressText: progressText,
      ),
    );
    _changed();
  }

  Future<void> removeNote(String id) async {
    _markDeleted('notes', id);
    _notes.removeWhere((e) => e.id == id);
    _changed();
  }

  // ════════════ 단어장 ════════════
  bool hasWord(String bookId, String word) => words
      .any((w) => w.bookId == bookId && w.word.toLowerCase() == word.trim().toLowerCase());

  /// 본의 + 문맥 해설 + 출처(책·챕터)를 통째로 저장. 이미 있으면 false
  Future<bool> saveWord({
    required String bookId,
    required String bookTitle,
    required int chapterIndex,
    required DictAnalysis analysis,
  }) async {
    if (hasWord(bookId, analysis.word)) return false;
    words.insert(
      0,
      WordItem(
        id: genId('w'),
        bookId: bookId,
        bookTitle: bookTitle,
        chapterIndex: chapterIndex,
        word: analysis.word.trim(),
        phonetic: analysis.phonetic,
        pos: analysis.pos,
        defs: analysis.defs,
        nuances: analysis.nuances,
        context: analysis.sentence,
      ),
    );
    _changed();
    return true;
  }

  void removeWord(String id) {
    _markDeleted('words', id);
    words.removeWhere((w) => w.id == id);
    _changed();
  }

  // ════════════ 독서 계획 ════════════
  Future<void> createPlan({
    required String date,
    required String title,
    required String subtitle,
    required String timeRange,
    required String tag,
  }) async {
    plans.add(ReadingPlanItem(
      id: genId('p'),
      date: date,
      timeRange: timeRange,
      title: title,
      subtitle: subtitle,
      tag: tag,
      color: '#E5EFE6',
      completed: false,
    ));
    _changed();
  }

  void updatePlan(ReadingPlanItem plan,
      {required String title, required String subtitle, required String timeRange}) {
    final i = plans.indexWhere((p) => p.id == plan.id);
    if (i == -1) return;
    plans[i] = plan.copyWith(title: title, subtitle: subtitle, timeRange: timeRange);
    _changed();
  }

  void removePlan(ReadingPlanItem plan) {
    if (plan.completed && plan.appliedSeconds > 0) {
      _applyPlanSeconds(plan, -plan.appliedSeconds);
    }
    _markDeleted('plans', plan.id);
    plans.removeWhere((p) => p.id == plan.id);
    _changed();
  }

  void _applyPlanSeconds(ReadingPlanItem plan, int seconds) {
    BookItem? matched;
    for (final b in books) {
      if (plan.title.toLowerCase().contains(b.title.toLowerCase())) {
        matched = b;
        break;
      }
    }
    _addSeconds(
      dateKey: plan.date,
      title: matched?.title ?? plan.title,
      category: matched?.category ?? 'cat_all',
      seconds: seconds,
    );
  }

  /// 打卡完成 → 计划时长实时计入统计; 取消打卡 → 回退
  void togglePlan(ReadingPlanItem plan) {
    final i = plans.indexWhere((p) => p.id == plan.id);
    if (i == -1) return;
    if (!plan.completed) {
      final secs = plan.plannedMinutes * 60;
      _applyPlanSeconds(plan, secs);
      plans[i] = plan.copyWith(completed: true, appliedSeconds: secs);
    } else {
      _applyPlanSeconds(plan, -plan.appliedSeconds);
      plans[i] = plan.copyWith(completed: false, appliedSeconds: 0);
    }
    _changed();
  }

  // ════════════ 독서 통계 (실시간) ════════════
  static String dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  void _addSeconds({
    required String dateKey,
    required String title,
    required String category,
    required int seconds,
  }) {
    var stat = stats.cast<DailyStatItem?>().firstWhere((s) => s!.date == dateKey, orElse: () => null);
    if (stat == null) {
      if (seconds <= 0) return;
      stat = DailyStatItem(date: dateKey, books: []);
      stats.add(stat);
    }
    var item = stat.books.cast<BookBreakdownItem?>().firstWhere((b) => b!.title == title, orElse: () => null);
    if (item == null) {
      if (seconds <= 0) return;
      item = BookBreakdownItem(title: title, category: category, seconds: 0);
      stat.books.add(item);
    }
    item.seconds = (item.seconds + seconds).clamp(0, 86400 * 2);
    stat.books.removeWhere((b) => b.seconds <= 0);
  }

  /// 阅读页退出/后台时调用: 将本次阅读秒数累加到今天(系统 DateTime.now())
  void addReadingSeconds(BookItem book, int seconds, {bool notify = true}) {
    if (seconds <= 0) return;
    _addSeconds(
      dateKey: dateKey(DateTime.now()),
      title: book.title,
      category: book.category,
      seconds: seconds,
    );
    _persist();
    if (notify) notifyListeners();
  }

  int secondsOn(String key) {
    for (final s in stats) {
      if (s.date == key) return s.totalSeconds;
    }
    return 0;
  }

  int minutesOn(String key) => secondsOn(key) ~/ 60;

  int get todayMinutes => minutesOn(dateKey(DateTime.now()));

  int get weekMinutes {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    var total = 0;
    for (var i = 0; i < 7; i++) {
      total += secondsOn(dateKey(DateTime(monday.year, monday.month, monday.day + i)));
    }
    return total ~/ 60;
  }

  int get monthMinutes {
    final now = DateTime.now();
    final prefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    return stats.where((s) => s.date.startsWith(prefix)).fold(0, (a, s) => a + s.totalSeconds) ~/ 60;
  }

  int get totalMinutes => stats.fold(0, (a, s) => a + s.totalSeconds) ~/ 60;

  /// 오늘 아직 안 읽었어도, 어제까지 이어졌다면 연속 기록 유지
  int get streak {
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, now.day);
    if (minutesOn(dateKey(d)) == 0) d = DateTime(d.year, d.month, d.day - 1);
    var n = 0;
    while (minutesOn(dateKey(d)) > 0) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  // ════════════ json-server 선택 동기화 ════════════
  Future<void> syncNow() async {
    if (syncing) return;
    syncing = true;
    notifyListeners();
    try {
      await _syncList<BookItem>('books', books, (e) => e.id, (e) => e.toJson(), BookItem.fromJson,
          (e) => books.add(e),
          mutable: true);
      await _syncList<WordItem>('words', words, (e) => e.id, (e) => e.toJson(), WordItem.fromJson,
          (e) {
        if (!hasWord(e.bookId, e.word)) words.add(e);
      });
      await _syncList<ReadingPlanItem>('plans', plans, (e) => e.id, (e) => e.toJson(),
          ReadingPlanItem.fromJson, (e) => plans.add(e),
          mutable: true);
      await _syncList<HighlightItem>('highlights', _highlights, (e) => e.id, (e) => e.toJson(),
          HighlightItem.fromJson, (e) => _highlights.add(e));
      await _syncList<NoteItem>(
          'notes', _notes, (e) => e.id, (e) => e.toJson(), NoteItem.fromJson, (e) => _notes.add(e));
      await _syncList<PageBookmarkItem>('bookmarks', _bookmarks, (e) => e.id, (e) => e.toJson(),
          PageBookmarkItem.fromJson, (e) => _bookmarks.add(e));
      await _syncList<DailyStatItem>('stats', stats, (e) => e.date, (e) => e.toJson(),
          DailyStatItem.fromJson, (e) => stats.add(e),
          mutable: true, remoteKey: (m) => (m['date'] ?? '').toString());
      for (final b in books) {
        if (!categories.contains(b.category)) categories.add(b.category);
      }
      _deleted.clear();
      syncStatus = 'ok';
      lastSync = DateTime.now();
      await _persistNow();
    } catch (_) {
      // 서버가 없어도(휴대폰 단독 사용) 오류를 노출하지 않는다.
      syncStatus = 'offline';
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> _syncList<T>(
    String res,
    List<T> local,
    String Function(T) keyOf,
    Map<String, dynamic> Function(T) toJ,
    T Function(Map<String, dynamic>) fromJ,
    void Function(T) addLocal, {
    bool mutable = false,
    String Function(Map<String, dynamic>)? remoteKey,
  }) async {
    final remote = await _api.list(res);
    final tomb = _deleted[res] ?? <String>{};
    final remoteByKey = <String, Map<String, dynamic>>{};
    for (final r in remote) {
      final k = remoteKey != null ? remoteKey(r) : r['id'].toString();
      if (tomb.contains(k)) {
        await _api.remove(res, r['id']);
        continue;
      }
      remoteByKey[k] = r;
    }
    final localKeys = local.map(keyOf).toSet();
    remoteByKey.forEach((k, r) {
      if (!localKeys.contains(k)) addLocal(fromJ(r));
    });
    for (final item in List<T>.from(local)) {
      final k = keyOf(item);
      final r = remoteByKey[k];
      if (r == null) {
        if (!remoteByKey.containsKey(k)) await _api.create(res, toJ(item));
      } else if (mutable) {
        final a = jsonEncode(toJ(item));
        final b = jsonEncode(toJ(fromJ(r)));
        if (a != b) {
          final body = Map<String, dynamic>.from(toJ(item));
          body['id'] = r['id'];
          await _api.update(res, r['id'], body);
        }
      }
    }
  }
}
