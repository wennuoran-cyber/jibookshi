class ChapterItem {
  final int index;
  final String title;
  final String content;

  ChapterItem({
    required this.index,
    required this.title,
    required this.content,
  });

  factory ChapterItem.fromJson(Map<String, dynamic> json) => ChapterItem(
        index: json['index'] ?? 1,
        title: json['title'] ?? '',
        content: json['content'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'index': index,
        'title': title,
        'content': content,
      };
}

class BookItem {
  final String id;
  final String title;
  final String author;
  final String category;
  final bool isFavorite;
  final bool isSample;
  final double progress;
  final int lastChapterIndex;
  final String coverColor;
  final List<ChapterItem> chapters;

  BookItem({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    this.isFavorite = false,
    this.isSample = false,
    required this.progress,
    this.lastChapterIndex = 0,
    required this.coverColor,
    required this.chapters,
  });

  BookItem copyWith({
    bool? isFavorite,
    double? progress,
    int? lastChapterIndex,
  }) {
    return BookItem(
      id: id,
      title: title,
      author: author,
      category: category,
      isFavorite: isFavorite ?? this.isFavorite,
      isSample: isSample,
      progress: progress ?? this.progress,
      lastChapterIndex: lastChapterIndex ?? this.lastChapterIndex,
      coverColor: coverColor,
      chapters: chapters,
    );
  }

  factory BookItem.fromJson(Map<String, dynamic> json) => BookItem(
        id: json['id'].toString(),
        title: json['title'] ?? '',
        author: json['author'] ?? 'Unknown Author',
        category: json['category'] ?? 'Literature',
        isFavorite: json['isFavorite'] ?? false,
        isSample: json['isSample'] ?? false,
        progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
        lastChapterIndex: json['lastChapterIndex'] ?? 0,
        coverColor: json['coverColor'] ?? '#E5B8A8',
        chapters: (json['chapters'] as List<dynamic>? ?? [])
            .map((e) => ChapterItem.fromJson(e))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'category': category,
        'isFavorite': isFavorite,
        'isSample': isSample,
        'progress': progress,
        'lastChapterIndex': lastChapterIndex,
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

class WordItem {
  final String id;
  final String bookId;
  final String bookTitle;
  final int chapterIndex;
  final String word;
  final String phonetic;
  final String pos;
  final String coreMeaning;
  final String contextMeaning;

  WordItem({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    required this.chapterIndex,
    required this.word,
    required this.phonetic,
    required this.pos,
    required this.coreMeaning,
    required this.contextMeaning,
  });

  factory WordItem.fromJson(Map<String, dynamic> json) => WordItem(
        id: json['id'].toString(),
        bookId: json['bookId'].toString(),
        bookTitle: json['bookTitle'] ?? '',
        chapterIndex: json['chapterIndex'] ?? 1,
        word: json['word'] ?? '',
        phonetic: json['phonetic'] ?? '',
        pos: json['pos'] ?? 'expr.',
        coreMeaning: json['coreMeaning'] ?? json['meaning'] ?? '',
        contextMeaning: json['contextMeaning'] ?? json['context'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'bookTitle': bookTitle,
        'chapterIndex': chapterIndex,
        'word': word,
        'phonetic': phonetic,
        'pos': pos,
        'coreMeaning': coreMeaning,
        'contextMeaning': contextMeaning,
      };
}

class ReadingPlanItem {
  final String id;
  final String date;
  final String timeRange;
  final String title;
  final String subtitle;
  final String color;
  final bool completed;

  ReadingPlanItem({
    required this.id,
    required this.date,
    required this.timeRange,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.completed,
  });

  factory ReadingPlanItem.fromJson(Map<String, dynamic> json) => ReadingPlanItem(
        id: json['id'].toString(),
        date: json['date'] ?? '2026-12-09',
        timeRange: json['timeRange'] ?? '20:00 - 20:30',
        title: json['title'] ?? '',
        subtitle: json['subtitle'] ?? '',
        color: json['color'] ?? '#F3D3C8',
        completed: json['completed'] ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'timeRange': timeRange,
        'title': title,
        'subtitle': subtitle,
        'color': color,
        'completed': completed,
      };
}

class BookBreakdownItem {
  final String title;
  final String category;
  final int minutes;

  BookBreakdownItem({
    required this.title,
    required this.category,
    required this.minutes,
  });

  factory BookBreakdownItem.fromJson(Map<String, dynamic> json) => BookBreakdownItem(
        title: json['title'] ?? '',
        category: json['category'] ?? '',
        minutes: json['minutes'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'category': category,
        'minutes': minutes,
      };
}

class DailyStatItem {
  final String date;
  final int minutes;
  final List<BookBreakdownItem> books;

  DailyStatItem({
    required this.date,
    required this.minutes,
    required this.books,
  });

  factory DailyStatItem.fromJson(Map<String, dynamic> json) => DailyStatItem(
        date: json['date'] ?? '2026-12-09',
        minutes: json['minutes'] ?? 0,
        books: (json['books'] as List<dynamic>? ?? [])
            .map((e) => BookBreakdownItem.fromJson(e))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'date': date,
        'minutes': minutes,
        'books': books.map((e) => e.toJson()).toList(),
      };
}
