import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models.dart';

/// 서버(json-server) 동기화 상태 — 화면의 로딩/오류 표시에 사용
enum SyncStatus { idle, loading, success, error }

class ReadingProvider extends ChangeNotifier {
  static const String _storageKey = 'meetbooks_v2_release_state_v4';

  AppLang currentLang = AppLang.ko;
  AppStrings get s => AppStrings(currentLang);

  bool isInitialized = false;
  SyncStatus syncStatus = SyncStatus.idle;
  List<String> categories = ['ALL', 'FAVORITES', 'Literature', 'Sci-Fi', 'Psychology'];
  List<BookItem> books = [];
  List<WordItem> words = [];
  List<PageBookmarkItem> allBookmarks = [];
  List<HighlightItem> allHighlights = [];
  List<NoteItem> allNotes = [];
  List<ReadingPlanItem> plans = [];
  List<DailyStatItem> stats = [];

  String selectedCategory = 'ALL';
  int dailyGoalMinutes = 60;
  double textScale = 1.0;
  bool reduceMotion = false;
  static const apiBase = String.fromEnvironment('API', defaultValue: 'http://localhost:3000');

  // 읽기 설정 상태 (기본: 배터리/진행률/독서시간 모두 하단 좌측 자동 기록 표시)
  double brightness = 0.88;
  bool followSystemBrightness = true;
  String fontFamily = 'Noto Serif';
  double fontSize = 18.0;
  double lineHeight = 1.75;
  int themeIndex = 0;
  bool showBattery = true;
  bool showProgress = true;
  bool showDuration = true;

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

  List<BookItem> get filteredBooks {
    if (selectedCategory == 'ALL') return books;
    if (selectedCategory == 'FAVORITES') {
      return books.where((b) => b.isFavorite).toList();
    }
    return books.where((b) => b.category == selectedCategory).toList();
  }

  List<PageBookmarkItem> bookmarksForBook(String bookId) =>
      allBookmarks.where((b) => b.bookId == bookId).toList();

  List<HighlightItem> highlightsForBook(String bookId) =>
      allHighlights.where((h) => h.bookId == bookId).toList();

  List<NoteItem> notesForBook(String bookId) =>
      allNotes.where((n) => n.bookId == bookId).toList();

  String todayDateKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  int get todayMinutes {
    final key = todayDateKey();
    final found = stats.where((st) => st.date == key).toList();
    return found.isEmpty ? 0 : found.first.minutes;
  }

  int get totalMinutes => stats.fold(0, (sum, item) => sum + item.minutes);

  int get streakDays {
    if (stats.isEmpty) return 1;
    final activeDates = stats.where((e) => e.minutes > 0).map((e) => e.date).toSet();
    int streak = 0;
    DateTime cursor = DateTime.now();
    for (int i = 0; i < 60; i++) {
      final k =
          '${cursor.year}-${cursor.month.toString().padLeft(2, '0')}-${cursor.day.toString().padLeft(2, '0')}';
      if (activeDates.contains(k)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (i == 0) {
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak == 0 ? 1 : streak;
  }

  Future<void> initApp() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    if (raw != null && raw.isNotEmpty) {
      try {
        final Map<String, dynamic> data = jsonDecode(raw);
        final langIdx = data['langIndex'] ?? 0;
        currentLang = AppLang.values[(langIdx as int).clamp(0, AppLang.values.length - 1)];
        categories = List<String>.from(data['categories'] ?? categories);
        books = (data['books'] as List<dynamic>? ?? [])
            .map((e) => BookItem.fromJson(e))
            .toList();
        words = (data['words'] as List<dynamic>? ?? [])
            .map((e) => WordItem.fromJson(e))
            .toList();
        allBookmarks = (data['bookmarks'] as List<dynamic>? ?? [])
            .map((e) => PageBookmarkItem.fromJson(e))
            .toList();
        allHighlights = (data['highlights'] as List<dynamic>? ?? [])
            .map((e) => HighlightItem.fromJson(e))
            .toList();
        allNotes = (data['notes'] as List<dynamic>? ?? [])
            .map((e) => NoteItem.fromJson(e))
            .toList();
        plans = (data['plans'] as List<dynamic>? ?? [])
            .map((e) => ReadingPlanItem.fromJson(e))
            .toList();
        stats = (data['stats'] as List<dynamic>? ?? [])
            .map((e) => DailyStatItem.fromJson(e))
            .toList();

        fontSize = (data['fontSize'] as num?)?.toDouble() ?? 18.0;
        lineHeight = (data['lineHeight'] as num?)?.toDouble() ?? 1.75;
        themeIndex = data['themeIndex'] ?? 0;
        brightness = (data['brightness'] as num?)?.toDouble() ?? 0.88;
        showBattery = data['showBattery'] ?? true;
        showProgress = data['showProgress'] ?? true;
        showDuration = data['showDuration'] ?? true;
        textScale = (data['textScale'] as num?)?.toDouble() ?? 1.0;
        reduceMotion = data['reduceMotion'] ?? false;
        dailyGoalMinutes = data['dailyGoal'] ?? 60;
      } catch (_) {
        _seedDefaultData();
      }
    } else {
      _seedDefaultData();
      await _trySyncFromLocalServer();
      await _persistState();
    }

    isInitialized = true;
    notifyListeners();
    syncServer(); // 시작을 막지 않도록 await 하지 않음
  }

  Future<void> _trySyncFromLocalServer() async {
    try {
      final baseUrl = (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
          ? 'http://10.0.2.2:3000'
          : 'http://localhost:3000';
      final res = await http
          .get(Uri.parse('$baseUrl/books'))
          .timeout(const Duration(milliseconds: 900));
      if (res.statusCode == 200) {
        final List list = jsonDecode(utf8.decode(res.bodyBytes));
        if (list.isNotEmpty) {
          books = list.map((e) => BookItem.fromJson(e)).toList();
        }
      }
    } catch (_) {
      // 모바일 단독 실행 또는 오프라인이면 조용히 무시 (오류 없이 동작)
    }
  }

  void _seedDefaultData() {
    final today = todayDateKey();
    final yesterdayDt = DateTime.now().subtract(const Duration(days: 1));
    final yesterday =
        '${yesterdayDt.year}-${yesterdayDt.month.toString().padLeft(2, '0')}-${yesterdayDt.day.toString().padLeft(2, '0')}';

    books = [
      BookItem(
        id: 'sample_1',
        title: 'The Little Prince',
        author: 'Antoine de Saint-Exupéry',
        category: 'Literature',
        isFavorite: true,
        isSample: true,
        progress: 0.64,
        lastChapterIndex: 2,
        coverColor: '#E5B8A8',
        chapters: [
          ChapterItem(
            index: 1,
            title: 'Chapter 1 · The Boa Constrictor',
            content:
                'Once when I was six years old I saw a magnificent picture in a book, called True Stories from Nature, about the primeval forest. It was a picture of a boa constrictor in the act of swallowing an animal.\n\nGrown-ups never understand anything by themselves, and it is tiresome for children to be always and forever explaining things to them.',
          ),
          ChapterItem(
            index: 2,
            title: 'Chapter 2 · The Sheep in the Box',
            content:
                "So I lived my life alone, without anyone that I could really talk to, until I had an accident with my plane in the Desert of Sahara, six years ago. Something was broken in my engine.\n\nImagine my surprise, at sunrise, when I was awakened by an odd little voice. It said: 'If you please—draw me a sheep!'",
          ),
          ChapterItem(
            index: 3,
            title: 'Chapter 3 · The Secret of the Fox',
            content:
                "The morning mist drifted softly across the golden wheat fields, carrying the faint scent of dew and quiet solitude. Every step along the winding path revealed a new horizon bathed in gentle amber light.\n\n'Goodbye,' said the fox. 'And now here is my secret, a very simple secret: It is only with the heart that one can see rightly; what is essential is invisible to the eye.'\n\n'What is essential is invisible to the eye,' the little prince repeated, so that he would be sure to remember. The time you have wasted for your rose makes your rose so important.",
          ),
        ],
      ),
      BookItem(
        id: 'sample_2',
        title: 'The Three-Body Problem',
        author: 'Cixin Liu',
        category: 'Sci-Fi',
        isFavorite: true,
        isSample: true,
        progress: 0.52,
        lastChapterIndex: 0,
        coverColor: '#9BB89E',
        chapters: [
          ChapterItem(
            index: 1,
            title: 'Chapter 1 · The Frontiers of Science',
            content:
                'Across the vast cosmos, countless civilizations shimmer like distant stars. When the fundamental laws of physics seemed to waver, humanity finally looked up into the profound silence of deep space.',
          ),
          ChapterItem(
            index: 2,
            title: 'Chapter 2 · Cosmic Background',
            content:
                'The entire universe will flicker for you. In the stillness of the observatory, the cosmic microwave background radiation carried an enigmatic rhythm beyond human comprehension.',
          ),
        ],
      ),
      BookItem(
        id: 'sample_3',
        title: 'Thinking, Fast and Slow',
        author: 'Daniel Kahneman',
        category: 'Psychology',
        isFavorite: false,
        isSample: true,
        progress: 0.41,
        lastChapterIndex: 0,
        coverColor: '#B8C5D6',
        chapters: [
          ChapterItem(
            index: 1,
            title: 'Chapter 1 · Two Systems',
            content:
                'System 1 operates automatically and quickly, with little or no effort and no sense of voluntary control. System 2 allocates attention to the effortful mental activities that demand it.',
          ),
        ],
      ),
      BookItem(
        id: 'sample_4',
        title: 'Walden',
        author: 'Henry David Thoreau',
        category: 'Literature',
        isFavorite: false,
        isSample: true,
        progress: 0.28,
        lastChapterIndex: 0,
        coverColor: '#DFC5B8',
        chapters: [
          ChapterItem(
            index: 1,
            title: 'Chapter 1 · Where I Lived',
            content:
                'I went to the woods because I wished to live deliberately, to front only the essential facts of life, and see if I could not learn what it had to teach.',
          ),
        ],
      ),
    ];

    words = [
      WordItem(
        id: 'w1',
        bookId: 'sample_1',
        bookTitle: 'The Little Prince',
        chapterIndex: 3,
        word: 'essential',
        phonetic: '/ɪˈsenʃl/',
        pos: 'adj.',
        coreMeaning: '본질적인, 필수적인 · absolutely necessary; fundamental',
        contextMeaning: 'Contrasts inner emotional truth with mere physical sight.',
      ),
      WordItem(
        id: 'w2',
        bookId: 'sample_1',
        bookTitle: 'The Little Prince',
        chapterIndex: 3,
        word: 'solitude',
        phonetic: '/ˈsɒlɪtjuːd/',
        pos: 'n.',
        coreMeaning: '고독, 고요함 · peaceful state of being alone',
        contextMeaning: 'Evokes quiet morning serenity across the wheat fields.',
      ),
      WordItem(
        id: 'w3',
        bookId: 'sample_2',
        bookTitle: 'The Three-Body Problem',
        chapterIndex: 1,
        word: 'cosmos',
        phonetic: '/ˈkɒzmɒs/',
        pos: 'n.',
        coreMeaning: '우주, 질서 있는 세계 · the universe seen as an ordered whole',
        contextMeaning: 'Highlights the vast scale of deep-space civilizations.',
      ),
      WordItem(
        id: 'w4',
        bookId: 'sample_2',
        bookTitle: 'The Three-Body Problem',
        chapterIndex: 2,
        word: 'enigmatic',
        phonetic: '/ˌenɪɡˈmætɪk/',
        pos: 'adj.',
        coreMeaning: '수수께끼 같은 · mysterious and difficult to interpret',
        contextMeaning: 'Describes the unexplained cosmic background fluctuations.',
      ),
      WordItem(
        id: 'w5',
        bookId: 'sample_3',
        bookTitle: 'Thinking, Fast and Slow',
        chapterIndex: 1,
        word: 'voluntary',
        phonetic: '/ˈvɒləntri/',
        pos: 'adj.',
        coreMeaning: '자발적인, 의식적인 · done of one’s own conscious will',
        contextMeaning: 'Distinguishes automatic System 1 from effortful System 2.',
      ),
      WordItem(
        id: 'w6',
        bookId: 'sample_4',
        bookTitle: 'Walden',
        chapterIndex: 1,
        word: 'deliberately',
        phonetic: '/dɪˈlɪbərətli/',
        pos: 'adv.',
        coreMeaning: '의도적으로, 신중하게 · consciously and intentionally',
        contextMeaning: 'Expresses purposeful, mindful living in nature.',
      ),
    ];

    allBookmarks = [
      PageBookmarkItem(
        id: 'bm1',
        bookId: 'sample_1',
        chapterIndex: 3,
        chapterTitle: 'Chapter 3 · The Secret of the Fox',
        snippet: 'It is only with the heart that one can see rightly...',
      ),
    ];

    allHighlights = [
      HighlightItem(
        id: 'h1',
        bookId: 'sample_1',
        chapterIndex: 3,
        text: 'invisible to the eye',
        style: 'fill',
        color: '#FFF2C2',
        progressText: 'Chapter 3 · 64%',
      ),
    ];

    allNotes = [
      NoteItem(
        id: 'n1',
        bookId: 'sample_1',
        chapterIndex: 3,
        quote: 'what is essential is invisible to the eye.',
        content: 'What we care for deeply becomes meaningful through time.',
        progressText: 'Chapter 3 · 64%',
      ),
    ];

    plans = [
      ReadingPlanItem(
        id: 'p1',
        date: today,
        timeRange: '08:00 - 08:40',
        title: 'Morning Reading: The Little Prince',
        subtitle: 'Chapter 3 · 20 pages',
        color: '#F3D3C8',
        completed: true,
      ),
      ReadingPlanItem(
        id: 'p2',
        date: today,
        timeRange: '21:00 - 21:45',
        title: 'Deep Study: Thinking, Fast and Slow',
        subtitle: 'Chapter 1 · Vocabulary & Notes',
        color: '#DCE8DF',
        completed: false,
      ),
      ReadingPlanItem(
        id: 'p3',
        date: yesterday,
        timeRange: '20:00 - 21:00',
        title: 'Evening Sci-Fi: The Three-Body Problem',
        subtitle: 'Chapter 1–2 · Completed',
        color: '#D4DFEE',
        completed: true,
      ),
    ];

    stats = [
      DailyStatItem(
        date: '2026-10-12',
        minutes: 145,
        books: [
          BookBreakdownItem(title: 'The Little Prince', category: 'Literature', minutes: 80),
          BookBreakdownItem(title: 'Walden', category: 'Literature', minutes: 65),
        ],
      ),
      DailyStatItem(
        date: '2026-11-18',
        minutes: 210,
        books: [
          BookBreakdownItem(title: 'The Three-Body Problem', category: 'Sci-Fi', minutes: 120),
          BookBreakdownItem(title: 'Thinking, Fast and Slow', category: 'Psychology', minutes: 90),
        ],
      ),
      DailyStatItem(
        date: yesterday,
        minutes: 165,
        books: [
          BookBreakdownItem(title: 'The Three-Body Problem', category: 'Sci-Fi', minutes: 95),
          BookBreakdownItem(title: 'Walden', category: 'Literature', minutes: 70),
        ],
      ),
      DailyStatItem(
        date: today,
        minutes: 42,
        books: [
          BookBreakdownItem(title: 'The Little Prince', category: 'Literature', minutes: 42),
        ],
      ),
    ];
  }

  Future<void> _persistState() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'langIndex': currentLang.index,
      'categories': categories,
      'books': books.map((e) => e.toJson()).toList(),
      'words': words.map((e) => e.toJson()).toList(),
      'bookmarks': allBookmarks.map((e) => e.toJson()).toList(),
      'highlights': allHighlights.map((e) => e.toJson()).toList(),
      'notes': allNotes.map((e) => e.toJson()).toList(),
      'plans': plans.map((e) => e.toJson()).toList(),
      'stats': stats.map((e) => e.toJson()).toList(),
      'fontSize': fontSize,
      'lineHeight': lineHeight,
      'themeIndex': themeIndex,
      'brightness': brightness,
      'showBattery': showBattery,
      'showProgress': showProgress,
      'showDuration': showDuration,
      'textScale': textScale,
      'reduceMotion': reduceMotion,
      'dailyGoal': dailyGoalMinutes,
    };
    await prefs.setString(_storageKey, jsonEncode(payload));
  }

  Future<void> setLanguage(AppLang lang) async {
    currentLang = lang;
    notifyListeners();
    await _persistState();
  }

  void setCategory(String cat) {
    selectedCategory = cat;
    notifyListeners();
  }

  Future<void> addCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (!categories.contains(trimmed)) {
      categories.add(trimmed);
      selectedCategory = trimmed;
      notifyListeners();
      await _persistState();
    }
  }

  Future<void> toggleBookFavorite(BookItem book) async {
    final idx = books.indexWhere((b) => b.id == book.id);
    if (idx != -1) {
      books[idx] = books[idx].copyWith(isFavorite: !book.isFavorite);
      notifyListeners();
      await _persistState();
    }
  }

  Future<void> addImportedBook(BookItem book) async {
    if (!categories.contains(book.category)) {
      categories.add(book.category);
    }
    books.insert(0, book);
    notifyListeners();
    await _persistState();
  }

  Future<void> deleteBook(String bookId) async {
    books.removeWhere((b) => b.id == bookId);
    notifyListeners();
    await _persistState();
  }

  /// 읽기 진도와 실제 독서 시간을 자동 기록 (화면을 나가거나 챕터를 넘길 때 호출)
  Future<void> recordReadingSession({
    required String bookId,
    required double newProgress,
    required int lastChapterIndex,
    required int addedSeconds,
  }) async {
    final bIdx = books.indexWhere((b) => b.id == bookId);
    if (bIdx != -1) {
      final targetBook = books[bIdx];
      books[bIdx] = targetBook.copyWith(
        progress: newProgress.clamp(0.0, 1.0),
        lastChapterIndex: lastChapterIndex,
      );

      final addedMins = (addedSeconds / 60).ceil();
      if (addedMins > 0) {
        final today = todayDateKey();
        final sIdx = stats.indexWhere((st) => st.date == today);
        if (sIdx != -1) {
          final existing = stats[sIdx];
          final updatedBooks = List<BookBreakdownItem>.from(existing.books);
          final bkIdx = updatedBooks.indexWhere((bk) => bk.title == targetBook.title);
          if (bkIdx != -1) {
            updatedBooks[bkIdx] = BookBreakdownItem(
              title: targetBook.title,
              category: targetBook.category,
              minutes: updatedBooks[bkIdx].minutes + addedMins,
            );
          } else {
            updatedBooks.insert(
              0,
              BookBreakdownItem(
                title: targetBook.title,
                category: targetBook.category,
                minutes: addedMins,
              ),
            );
          }
          stats[sIdx] = DailyStatItem(
            date: today,
            minutes: existing.minutes + addedMins,
            books: updatedBooks,
          );
        } else {
          stats.add(
            DailyStatItem(
              date: today,
              minutes: addedMins,
              books: [
                BookBreakdownItem(
                  title: targetBook.title,
                  category: targetBook.category,
                  minutes: addedMins,
                ),
              ],
            ),
          );
        }
      }
      notifyListeners();
      await _persistState();
      final i = stats.indexWhere((e) => e.date == todayDateKey());
      if (addedSeconds > 0 && i != -1) await _pushStat(stats[i]);
    }
  }

  Future<bool> togglePageBookmark({
    required String bookId,
    required int chapterIndex,
    required String chapterTitle,
    required String snippet,
  }) async {
    final existingIdx = allBookmarks.indexWhere(
      (b) => b.bookId == bookId && b.chapterIndex == chapterIndex,
    );
    if (existingIdx != -1) {
      allBookmarks.removeAt(existingIdx);
      notifyListeners();
      await _persistState();
      return false;
    } else {
      allBookmarks.insert(
        0,
        PageBookmarkItem(
          id: 'bm_${DateTime.now().millisecondsSinceEpoch}',
          bookId: bookId,
          chapterIndex: chapterIndex,
          chapterTitle: chapterTitle,
          snippet: snippet,
        ),
      );
      notifyListeners();
      await _persistState();
      return true;
    }
  }

  Future<void> saveHighlight({
    required String bookId,
    required int chapterIndex,
    required String text,
    required String style,
    required String color,
    required String progressText,
  }) async {
    allHighlights.add(
      HighlightItem(
        id: 'hl_${DateTime.now().millisecondsSinceEpoch}',
        bookId: bookId,
        chapterIndex: chapterIndex,
        text: text,
        style: style,
        color: color,
        progressText: progressText,
      ),
    );
    notifyListeners();
    await _persistState();
  }

  Future<void> removeHighlight(String id) async {
    allHighlights.removeWhere((e) => e.id == id);
    notifyListeners();
    await _persistState();
  }

  Future<void> saveNote({
    required String bookId,
    required int chapterIndex,
    required String quote,
    required String content,
    required String progressText,
  }) async {
    allNotes.insert(
      0,
      NoteItem(
        id: 'nt_${DateTime.now().millisecondsSinceEpoch}',
        bookId: bookId,
        chapterIndex: chapterIndex,
        quote: quote,
        content: content,
        progressText: progressText,
      ),
    );
    notifyListeners();
    await _persistState();
  }

  Future<void> removeNote(String id) async {
    allNotes.removeWhere((e) => e.id == id);
    notifyListeners();
    await _persistState();
  }

  Future<void> saveWord({
    required String bookId,
    required String bookTitle,
    required int chapterIndex,
    required String word,
    required String phonetic,
    required String pos,
    required String coreMeaning,
    required String contextMeaning,
  }) async {
    words.insert(
      0,
      WordItem(
        id: 'wd_${DateTime.now().millisecondsSinceEpoch}',
        bookId: bookId,
        bookTitle: bookTitle,
        chapterIndex: chapterIndex,
        word: word,
        phonetic: phonetic,
        pos: pos,
        coreMeaning: coreMeaning,
        contextMeaning: contextMeaning,
      ),
    );
    notifyListeners();
    await _persistState();
  }

  Future<void> removeWord(String id) async {
    words.removeWhere((w) => w.id == id);
    notifyListeners();
    await _persistState();
  }

  Future<void> createPlan({
    required String date,
    required String title,
    required String subtitle,
    required String timeRange,
  }) async {
    plans.add(
      ReadingPlanItem(
        id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
        date: date,
        timeRange: timeRange,
        title: title,
        subtitle: subtitle,
        color: '#E5EFE6',
        completed: false,
      ),
    );
    notifyListeners();
    await _persistState();
    await _send('POST', '/plans', plans.last.toJson());
  }

  Future<void> togglePlan(ReadingPlanItem plan) async {
    final idx = plans.indexWhere((p) => p.id == plan.id);
    if (idx != -1) {
      plans[idx] = ReadingPlanItem(
        id: plan.id,
        date: plan.date,
        timeRange: plan.timeRange,
        title: plan.title,
        subtitle: plan.subtitle,
        color: plan.color,
        completed: !plan.completed,
      );
      notifyListeners();
      await _persistState();
      await _send('PATCH', '/plans/${plan.id}', plans[idx].toJson());
    }
  }

  Future<void> removePlan(String id) async {
    plans.removeWhere((p) => p.id == id);
    notifyListeners();
    await _persistState();
    await _send('DELETE', '/plans/$id');
  }

  Future<void> updateReaderSettings({
    double? newBrightness,
    bool? newFollowSystem,
    String? newFont,
    double? newFontSize,
    double? newLineHeight,
    int? newTheme,
    bool? newBattery,
    bool? newProgress,
    bool? newDuration,
  }) async {
    if (newBrightness != null) brightness = newBrightness;
    if (newFollowSystem != null) followSystemBrightness = newFollowSystem;
    if (newFont != null) fontFamily = newFont;
    if (newFontSize != null) fontSize = newFontSize;
    if (newLineHeight != null) lineHeight = newLineHeight;
    if (newTheme != null) themeIndex = newTheme;
    if (newBattery != null) showBattery = newBattery;
    if (newProgress != null) showProgress = newProgress;
    if (newDuration != null) showDuration = newDuration;
    notifyListeners();
    await _persistState();
  }

  Future<void> updateAccess({double? scale, bool? motion, int? goal}) async {
    textScale = scale ?? textScale;
    reduceMotion = motion ?? reduceMotion;
    dailyGoalMinutes = goal ?? dailyGoalMinutes;
    notifyListeners();
    await _persistState();
  }

  /// GET: 실패하면 예외를 던져 FutureBuilder가 오류 상태를 표시하게 함
  Future<List<dynamic>> fetchList(String path) async {
    final r = await http.get(Uri.parse('$apiBase$path')).timeout(const Duration(seconds: 2));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    return jsonDecode(utf8.decode(r.bodyBytes)) as List<dynamic>;
  }

  /// 쓰기 요청: 서버에 연결되지 않으면 조용히 무시 (로컬 데이터는 이미 저장됨)
  Future<int> _send(String method, String path, [Map<String, dynamic>? body]) async {
    try {
      final req = http.Request(method, Uri.parse('$apiBase$path'))
        ..headers['Content-Type'] = 'application/json';
      if (body != null) req.body = jsonEncode(body);
      final r = await req.send().timeout(const Duration(seconds: 2));
      return r.statusCode;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _pushStat(DailyStatItem st) async {
    final body = {'id': st.date, ...st.toJson()};
    if (await _send('PATCH', '/stats/${st.date}', body) == 404) {
      await _send('POST', '/stats', body);
    }
  }

  /// 시작 시 병합: 같은 id의 계획은 서버 기준, 통계는 분(minutes)이 큰 쪽을 채택
  Future<void> syncServer() async {
    // 동기화 시작: 화면에 로딩 상태 표시
    syncStatus = SyncStatus.loading;
    notifyListeners();
    try {
      final rp = (await fetchList('/plans')).map((e) => ReadingPlanItem.fromJson(e)).toList();
      final rs = (await fetchList('/stats')).map((e) => DailyStatItem.fromJson(e)).toList();
      final localOnly = plans.where((l) => !rp.any((r) => r.id == l.id)).toList();
      plans = [...rp, ...localOnly];
      for (final p in localOnly) {
        await _send('POST', '/plans', p.toJson());
      }
      final merged = {for (final x in rs) x.date: x};
      for (final l in List.of(stats)) {
        final r = merged[l.date];
        if (r == null || l.minutes > r.minutes) {
          merged[l.date] = l;
          await _pushStat(l);
        }
      }
      stats = merged.values.toList()..sort((a, b) => a.date.compareTo(b.date));
      syncStatus = SyncStatus.success;
      notifyListeners();
      await _persistState();
    } catch (_) {
      // 서버에 연결하지 못함: 로컬 데이터는 그대로 두고 오류 상태만 표시
      syncStatus = SyncStatus.error;
      notifyListeners();
    }
  }
}
