import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/reading_provider.dart';
import '../widgets/chick_widgets.dart';
import 'reader_screen.dart';

/// 단어 → 원서 해당 챕터로 이동하고 단어를 하이라이트
void openWordInReader(BuildContext context, ReadingProvider p, WordItem w) {
  BookItem? book;
  for (final b in p.books) {
    if (b.id == w.bookId) {
      book = b;
      break;
    }
  }
  book ??= p.books.cast<BookItem?>().firstWhere((b) => b!.title == w.bookTitle, orElse: () => null);
  if (book == null) return;
  final idx = book.chapters.indexWhere((c) => c.index == w.chapterIndex);
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ReaderScreen(
        book: book!,
        initialChapterIndex: idx != -1 ? idx : 0,
        highlightSearchTerm: w.word,
      ),
    ),
  );
}

/// 단어 카드: 본의 + 문맥 + 출처 / "看词忆义" 마스크 모드 지원
class WordCard extends StatefulWidget {
  final WordItem word;
  final bool masked;
  final bool compact;
  final VoidCallback onJump;
  final VoidCallback onDelete;

  const WordCard({
    super.key,
    required this.word,
    required this.onJump,
    required this.onDelete,
    this.masked = false,
    this.compact = false,
  });

  @override
  State<WordCard> createState() => _WordCardState();
}

class _WordCardState extends State<WordCard> {
  bool _revealed = false;

  @override
  void didUpdateWidget(covariant WordCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.masked != widget.masked) _revealed = false;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReadingProvider>();
    final w = widget.word;
    final hidden = widget.masked && !_revealed;
    final def = w.defFor(p.lang);
    final nuance = w.nuanceFor(p.lang);

    final detail = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${w.pos.isNotEmpty ? '${w.pos}  ' : ''}$def',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF3E352E), height: 1.35)),
        if (!widget.compact && nuance.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(nuance, style: const TextStyle(fontSize: 11.5, color: Color(0xFF7A6A5E), height: 1.4)),
        ],
        if (!widget.compact && w.context.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('“${w.context}”',
              style: const TextStyle(
                  fontSize: 11.5, fontStyle: FontStyle.italic, color: Color(0xFF8C7B6E))),
        ],
      ],
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEDE6D8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(w.word,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF3E352E))),
              const SizedBox(width: 8),
              if (w.phonetic.isNotEmpty)
                Flexible(
                  child: Text(w.phonetic,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8C7B6E))),
                ),
              const Spacer(),
              InkWell(
                onTap: widget.onDelete,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.delete_outline, size: 18, color: Color(0xFF8C7B6E)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: widget.masked
                ? () {
                    HapticFeedback.selectionClick();
                    setState(() => _revealed = !_revealed);
                  }
                : null,
            child: hidden
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0E9DC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(p.t('tapReveal'),
                        style: const TextStyle(fontSize: 12, color: Color(0xFF8C7B6E))),
                  )
                : detail,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text('📖 ${w.bookTitle} · Ch.${w.chapterIndex}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5, color: Color(0xFF8C7B6E))),
              ),
              GestureDetector(
                onTap: widget.onJump,
                child: Text('${p.t('jumpToSource')} >',
                    style: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFD88C6A))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 전체 단어장 크게 보기 (전체 화면): 책별 필터 · 검색 · 마스크(看词忆义) · 원문 위치
class WordBookScreen extends StatefulWidget {
  const WordBookScreen({super.key});

  @override
  State<WordBookScreen> createState() => _WordBookScreenState();
}

class _WordBookScreenState extends State<WordBookScreen> {
  String _query = '';
  String? _bookFilter; // null = 전체
  bool _masked = false;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReadingProvider>();
    final q = _query.trim().toLowerCase();

    final filtered = p.words.where((w) {
      if (_bookFilter != null && w.bookId != _bookFilter) return false;
      if (q.isEmpty) return true;
      return w.word.toLowerCase().contains(q) ||
          w.bookTitle.toLowerCase().contains(q) ||
          w.defFor(p.lang).toLowerCase().contains(q) ||
          w.context.toLowerCase().contains(q);
    }).toList();

    final grouped = <String, List<WordItem>>{};
    for (final w in filtered) {
      grouped.putIfAbsent(w.bookTitle, () => []).add(w);
    }

    final bookIds = <String, String>{}; // bookId → title
    for (final w in p.words) {
      bookIds[w.bookId] = w.bookTitle;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF7F0),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('${p.t('wordbook')} (${p.words.length})',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xFF3E352E))),
        actions: [
          IconButton(
            tooltip: p.t('maskMode'),
            icon: Icon(_masked ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: _masked ? const Color(0xFFD88C6A) : const Color(0xFF6E5D52)),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _masked = !_masked);
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: p.t('wordSearchHint'),
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE3DACB)),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _chip(p.t('allBooks'), _bookFilter == null, () => setState(() => _bookFilter = null)),
                  ...bookIds.entries.map((e) => _chip(
                        e.value,
                        _bookFilter == e.key,
                        () => setState(() => _bookFilter = e.key),
                      )),
                ],
              ),
            ),
            Expanded(
              child: grouped.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const ChickMascot(pose: ChickPose.sleeping, size: 70),
                          const SizedBox(height: 10),
                          Text(p.t('noWords'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Color(0xFF7A6A5E))),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                      children: grouped.entries.map((entry) {
                        return Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            key: PageStorageKey('wb_${entry.key}_${_bookFilter ?? 'all'}'),
                            initiallyExpanded: true,
                            tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                            childrenPadding: EdgeInsets.zero,
                            title: Text(
                              '📖 ${entry.key} (${entry.value.length}${p.t('wordsUnit')})',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF5D4A3E)),
                            ),
                            children: entry.value
                                .map((w) => WordCard(
                                      key: ValueKey(w.id),
                                      word: w,
                                      masked: _masked,
                                      onJump: () => openWordInReader(context, p, w),
                                      onDelete: () {
                                        HapticFeedback.lightImpact();
                                        p.removeWord(w.id);
                                      },
                                    ))
                                .toList(),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, bool sel, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: sel,
        selectedColor: const Color(0xFFFFE57F),
        backgroundColor: Colors.white,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
