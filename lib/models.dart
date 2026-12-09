int _idCounter = 0;

/// 로컬에서 생성하는 고유 ID (서버 없이도 충돌 없이 동작)
String genId([String prefix = 'l']) {
  _idCounter++;
  return '$prefix${DateTime.now().microsecondsSinceEpoch}$_idCounter';
}

const Map<String, String> _legacyCategory = {
  '전체 도서': 'cat_all',
  '즐겨찾기': 'cat_fav',
  '문학·에세이': 'cat_lit',
  'SF·고전': 'cat_scifi',
  '인문·사회': 'cat_human',
};

/// json-server 에 남아 있는 옛 한글 분류명을 내부 키로 정규화
String normalizeCategory(String? c) {
  if (c == null || c.isEmpty) return 'cat_all';
  return _legacyCategory[c] ?? c;
}

Map<String, String> _strMap(dynamic v) {
  if (v is Map) {
    return v.map((k, val) => MapEntry(k.toString(), val.toString()));
  }
  return {};
}

class ChapterItem {
  final int index;
  final String title;
  final String content;

  ChapterItem({required this.index, required this.title, required this.content});

  factory ChapterItem.fromJson(Map<String, dynamic> json) => ChapterItem(
        index: json['index'] ?? 1,
        title: json['title'] ?? '',
        content: json['content'] ?? '',
      );

  Map<String, dynamic> toJson() => {'index': index, 'title': title, 'content': content};
}

class BookItem {
  final String id;
  final String title;
  final String author;
  final String category;
  final bool isFavorite;
  final double progress;
  final String coverColor;
  final List<ChapterItem> chapters;

  BookItem({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    this.isFavorite = false,
    required this.progress,
    required this.coverColor,
    required this.chapters,
  });

  BookItem copyWith({String? category, bool? isFavorite, double? progress}) => BookItem(
        id: id,
        title: title,
        author: author,
        category: category ?? this.category,
        isFavorite: isFavorite ?? this.isFavorite,
        progress: progress ?? this.progress,
        coverColor: coverColor,
        chapters: chapters,
      );

  factory BookItem.fromJson(Map<String, dynamic> json) => BookItem(
        id: json['id'].toString(),
        title: json['title'] ?? '',
        author: json['author'] ?? 'Unknown Author',
        category: normalizeCategory(json['category']),
        isFavorite: json['isFavorite'] ?? false,
        progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
        coverColor: json['coverColor'] ?? '#E5B8A8',
        chapters: (json['chapters'] as List<dynamic>? ?? [])
            .map((e) => ChapterItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'category': category,
        'isFavorite': isFavorite,
        'progress': progress,
        'coverColor': coverColor,
        'chapters': chapters.map((e) => e.toJson()).toList(),
      };
}

class PageBookmarkItem {
  final String id;
  final String bookId;
  final int chapterIndex;
  final String chapterTitle;
  final String snippet;

  PageBookmarkItem({
    required this.id,
    required this.bookId,
    required this.chapterIndex,
    required this.chapterTitle,
    required this.snippet,
  });

  factory PageBookmarkItem.fromJson(Map<String, dynamic> json) => PageBookmarkItem(
        id: json['id'].toString(),
        bookId: json['bookId'].toString(),
        chapterIndex: json['chapterIndex'] ?? 1,
        chapterTitle: json['chapterTitle'] ?? '',
        snippet: json['snippet'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'chapterIndex': chapterIndex,
        'chapterTitle': chapterTitle,
        'snippet': snippet,
      };
}

class HighlightItem {
  final String id;
  final String bookId;
  final int chapterIndex;
  final String text;
  final String style;
  final String color;
  final String progressText;

  HighlightItem({
    required this.id,
    required this.bookId,
    required this.chapterIndex,
    required this.text,
    required this.style,
    required this.color,
    required this.progressText,
  });

  factory HighlightItem.fromJson(Map<String, dynamic> json) => HighlightItem(
        id: json['id'].toString(),
        bookId: json['bookId'].toString(),
        chapterIndex: json['chapterIndex'] ?? 1,
        text: json['text'] ?? '',
        style: json['style'] ?? 'fill',
        color: json['color'] ?? '#FFF2C2',
        progressText: json['progressText'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'chapterIndex': chapterIndex,
        'text': text,
        'style': style,
        'color': color,
        'progressText': progressText,
      };
}

class NoteItem {
  final String id;
  final String bookId;
  final int chapterIndex;
  final String quote;
  final String content;
  final String progressText;

  NoteItem({
    required this.id,
    required this.bookId,
    required this.chapterIndex,
    required this.quote,
    required this.content,
    required this.progressText,
  });

  factory NoteItem.fromJson(Map<String, dynamic> json) => NoteItem(
        id: json['id'].toString(),
        bookId: json['bookId'].toString(),
        chapterIndex: json['chapterIndex'] ?? 1,
        quote: json['quote'] ?? '',
        content: json['content'] ?? '',
        progressText: json['progressText'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'chapterIndex': chapterIndex,
        'quote': quote,
        'content': content,
        'progressText': progressText,
      };
}

/// 단어장 항목: 단어 본의(Core) + 문맥 해설(Contextual) + 출처(책/챕터)
/// defs / nuances 는 언어코드(ko, zh, en, ja)별로 저장 → 앱 언어를 바꿔도 즉시 반영
class WordItem {
  final String id;
  final String bookId;
  final String bookTitle;
  final int chapterIndex;
  final String word;
  final String phonetic;
  final String pos;
  final Map<String, String> defs;
  final Map<String, String> nuances;
  final String context; // 단어가 등장한 원문 문장
  final String meaning; // (구버전 호환) 한 줄 뜻풀이

  WordItem({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    required this.chapterIndex,
    required this.word,
    this.phonetic = '',
    this.pos = '',
    this.defs = const {},
    this.nuances = const {},
    required this.context,
    this.meaning = '',
  });

  String defFor(String lang) =>
      defs[lang] ?? defs['en'] ?? (meaning.isNotEmpty ? meaning : '');

  String nuanceFor(String lang) => nuances[lang] ?? nuances['en'] ?? '';

  factory WordItem.fromJson(Map<String, dynamic> json) => WordItem(
        id: json['id'].toString(),
        bookId: json['bookId'].toString(),
        bookTitle: json['bookTitle'] ?? '',
        chapterIndex: json['chapterIndex'] ?? 1,
        word: json['word'] ?? '',
        phonetic: json['phonetic'] ?? '',
        pos: json['pos'] ?? '',
        defs: _strMap(json['defs']),
        nuances: _strMap(json['nuances']),
        context: json['context'] ?? '',
        meaning: json['meaning'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'bookTitle': bookTitle,
        'chapterIndex': chapterIndex,
        'word': word,
        'phonetic': phonetic,
        'pos': pos,
        'defs': defs,
        'nuances': nuances,
        'context': context,
        'meaning': meaning,
      };
}

class ReadingPlanItem {
  final String id;
  final String date;
  final String timeRange;
  final String title;
  final String subtitle;
  final String tag;
  final String color;
  final bool completed;
  final int appliedSeconds; // 打卡时已计入统计的秒数 (취소 시 되돌림)

  ReadingPlanItem({
    required this.id,
    required this.date,
    required this.timeRange,
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.color,
    required this.completed,
    this.appliedSeconds = 0,
  });

  ReadingPlanItem copyWith({
    String? date,
    String? timeRange,
    String? title,
    String? subtitle,
    bool? completed,
    int? appliedSeconds,
  }) =>
      ReadingPlanItem(
        id: id,
        date: date ?? this.date,
        timeRange: timeRange ?? this.timeRange,
        title: title ?? this.title,
        subtitle: subtitle ?? this.subtitle,
        tag: tag,
        color: color,
        completed: completed ?? this.completed,
        appliedSeconds: appliedSeconds ?? this.appliedSeconds,
      );

  /// "20:00 - 20:45" → 45 (분). 파싱 실패 시 30분
  int get plannedMinutes {
    final m = RegExp(r'(\d{1,2}):(\d{2})\s*[-~–]\s*(\d{1,2}):(\d{2})').firstMatch(timeRange);
    if (m == null) return 30;
    final s = int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
    var e = int.parse(m.group(3)!) * 60 + int.parse(m.group(4)!);
    if (e <= s) e += 24 * 60;
    return e - s;
  }

  factory ReadingPlanItem.fromJson(Map<String, dynamic> json) => ReadingPlanItem(
        id: json['id'].toString(),
        date: json['date'] ?? '2026-12-08',
        timeRange: json['timeRange'] ?? '20:00 - 20:30',
        title: json['title'] ?? '',
        subtitle: json['subtitle'] ?? '',
        tag: json['tag'] ?? '',
        color: json['color'] ?? '#F3D3C8',
        completed: json['completed'] ?? false,
        appliedSeconds: json['appliedSeconds'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'timeRange': timeRange,
        'title': title,
        'subtitle': subtitle,
        'tag': tag,
        'color': color,
        'completed': completed,
        'appliedSeconds': appliedSeconds,
      };
}

class BookBreakdownItem {
  final String title;
  final String category;
  int seconds;

  BookBreakdownItem({required this.title, required this.category, required this.seconds});

  int get minutes => seconds ~/ 60;

  factory BookBreakdownItem.fromJson(Map<String, dynamic> json) => BookBreakdownItem(
        title: json['title'] ?? '',
        category: normalizeCategory(json['category']),
        seconds: json['seconds'] ?? ((json['minutes'] ?? 0) as int) * 60,
      );

  Map<String, dynamic> toJson() =>
      {'title': title, 'category': category, 'minutes': minutes, 'seconds': seconds};
}

class DailyStatItem {
  final String date;
  final List<BookBreakdownItem> books;

  DailyStatItem({required this.date, required this.books});

  int get totalSeconds => books.fold(0, (a, b) => a + b.seconds);
  int get minutes => totalSeconds ~/ 60;

  factory DailyStatItem.fromJson(Map<String, dynamic> json) => DailyStatItem(
        date: json['date'] ?? '2026-12-08',
        books: (json['books'] as List<dynamic>? ?? [])
            .map((e) => BookBreakdownItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'date': date,
        'minutes': minutes,
        'books': books.map((e) => e.toJson()).toList(),
      };
}
