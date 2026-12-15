import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_strings.dart';
import '../models.dart';
import '../providers/reading_provider.dart';
import '../services/book_importer.dart';
import '../widgets/chick_widgets.dart';
import 'reader_screen.dart';
import 'plan_stats_screen.dart';

class BookshelfScreen extends StatefulWidget {
  const BookshelfScreen({super.key});

  @override
  State<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends State<BookshelfScreen> {
  bool _showTopPopover = false;
  int _popoverTab = 0; // 0: 책장 분류, 1: 단어장
  String _wordSearch = '';
  bool _showFanMenu = false;
  bool _isImporting = false;

  Color _parseHex(String hex) {
    final clean = hex.replaceAll('#', '');
    return Color(int.parse('FF$clean', radix: 16));
  }

  void _openAddCategoryDialog() {
    final p = context.read<ReadingProvider>();
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF7F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const ChickMascot(pose: ChickPose.reading, size: 32),
            const SizedBox(width: 8),
            Text(p.s.tr('add_category_title'),
                style: const TextStyle(fontSize: 16, color: Color(0xFF3E352E))),
          ],
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(hintText: p.s.tr('category_hint')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(p.s.tr('cancel'), style: const TextStyle(color: Color(0xFF8C7B6E))),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFE57F),
              foregroundColor: const Color(0xFF3E352E),
            ),
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                p.addCategory(ctrl.text.trim());
                Navigator.pop(ctx);
                setState(() => _showTopPopover = false);
              }
            },
            child: Text(p.s.tr('add')),
          ),
        ],
      ),
    );
  }

  Future<void> _handleRealFileImport() async {
    setState(() {
      _showFanMenu = false;
      _isImporting = true;
    });
    final p = context.read<ReadingProvider>();
    final targetCat = (p.selectedCategory == 'ALL' || p.selectedCategory == 'FAVORITES')
        ? 'Literature'
        : p.selectedCategory;

    try {
      final imported = await BookImporterService.pickAndParseBook(targetCat);
      if (imported != null) {
        await p.addImportedBook(imported);
        HapticFeedback.mediumImpact();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${p.s.tr('import_success')} (${imported.title})')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  void _openManualBookDialog(String sourceType) {
    setState(() => _showFanMenu = false);
    final provider = context.read<ReadingProvider>();
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(
      text: sourceType == provider.s.tr('fan_shared') ? 'Pride and Prejudice' : '',
    );
    final authorCtrl = TextEditingController(
      text: sourceType == provider.s.tr('fan_shared') ? 'Jane Austen' : '',
    );
    final contentCtrl = TextEditingController(
      text: sourceType == provider.s.tr('fan_shared')
          ? 'It is a truth universally acknowledged, that a single man in possession of a good fortune, must be in want of a wife.'
          : '',
    );
    final editableCats = provider.categories
        .where((c) => c != 'ALL' && c != 'FAVORITES')
        .toList();
    String category = editableCats.isNotEmpty ? editableCats.first : 'Literature';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF7F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const ChickMascot(pose: ChickPose.reading, size: 32),
            const SizedBox(width: 8),
            Text(sourceType, style: const TextStyle(fontSize: 16, color: Color(0xFF3E352E))),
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
                  decoration: const InputDecoration(labelText: 'Title (English) *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: authorCtrl,
                  decoration: const InputDecoration(labelText: 'Author *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  items: editableCats
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) category = v;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: contentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'English Text Content'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(provider.s.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFE57F),
              foregroundColor: const Color(0xFF3E352E),
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newBook = BookItem(
                id: 'user_${DateTime.now().millisecondsSinceEpoch}',
                title: titleCtrl.text.trim(),
                author: authorCtrl.text.trim(),
                category: category,
                isSample: false,
                progress: 0.0,
                coverColor: '#F3D3C8',
                chapters: [
                  ChapterItem(
                    index: 1,
                    title: 'Chapter 1',
                    content: contentCtrl.text.trim().isEmpty
                        ? 'Select any English word or sentence to highlight, inspect definitions, or take notes.'
                        : contentCtrl.text.trim(),
                  ),
                ],
              );
              await provider.addImportedBook(newBook);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(provider.s.tr('add')),
          ),
        ],
      ),
    );
  }

  void _jumpToWordLocation(ReadingProvider provider, WordItem wordItem) {
    setState(() => _showTopPopover = false);
    if (provider.books.isEmpty) return;
    final book = provider.books.firstWhere(
      (b) => b.id == wordItem.bookId || b.title == wordItem.bookTitle,
      orElse: () => provider.books.first,
    );
    final chapterIdx = book.chapters.indexWhere((c) => c.index == wordItem.chapterIndex);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          book: book,
          initialChapterIndex: chapterIdx != -1 ? chapterIdx : 0,
          highlightSearchTerm: wordItem.word,
        ),
      ),
    );
  }

  void _openFullVocabularySheet(ReadingProvider provider) {
    setState(() => _showTopPopover = false);
    bool maskMeaning = false;
    String searchQuery = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFAF7F0),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final filtered = provider.words.where((w) {
            if (searchQuery.isEmpty) return true;
            final q = searchQuery.toLowerCase();
            return w.word.toLowerCase().contains(q) ||
                w.bookTitle.toLowerCase().contains(q) ||
                w.coreMeaning.toLowerCase().contains(q);
          }).toList();

          final Map<String, List<WordItem>> byBook = {};
          for (final w in filtered) {
            byBook.putIfAbsent(w.bookTitle, () => []).add(w);
          }

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: Column(
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD5CFC4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const ChickMascot(pose: ChickPose.glassesHead, size: 32),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${provider.s.tr('vocab_all_title')} (${provider.words.length})',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      FilterChip(
                        label: Text(provider.s.tr('mask_mode'),
                            style: const TextStyle(fontSize: 11)),
                        selected: maskMeaning,
                        selectedColor: const Color(0xFFFFE57F),
                        onSelected: (v) => setModalState(() => maskMeaning = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (v) => setModalState(() => searchQuery = v),
                    decoration: InputDecoration(
                      hintText: provider.s.tr('search_word'),
                      prefixIcon: const Icon(Icons.search, size: 18),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFE3DACB)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      children: byBook.entries.map((entry) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE5DEC9)),
                          ),
                          child: ExpansionTile(
                            initiallyExpanded: true,
                            shape: const Border(),
                            leading: const Icon(Icons.menu_book_rounded,
                                color: Color(0xFFD88C6A), size: 20),
                            title: Text(
                              '${entry.key} (${entry.value.length})',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            children: entry.value.map((w) {
                              return ListTile(
                                title: Row(
                                  children: [
                                    Text(w.word,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold, fontSize: 14.5)),
                                    const SizedBox(width: 6),
                                    Text('${w.phonetic} ${w.pos}',
                                        style: const TextStyle(
                                            fontSize: 11, color: Color(0xFF8C7B6E))),
                                  ],
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: maskMeaning
                                      ? Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF0E9DC),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Text('••••••',
                                              style: TextStyle(fontSize: 11)),
                                        )
                                      : Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(w.coreMeaning,
                                                style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF3E352E))),
                                            const SizedBox(height: 2),
                                            Text(w.contextMeaning,
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    color: Color(0xFF7A6A5E))),
                                          ],
                                        ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          size: 16, color: Color(0xFF8C7B6E)),
                                      onPressed: () {
                                        provider.removeWord(w.id);
                                        setModalState(() {});
                                      },
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        _jumpToWordLocation(provider, w);
                                      },
                                      child: Text(provider.s.tr('jump_source'),
                                          style: const TextStyle(
                                              fontSize: 11.5,
                                              color: Color(0xFFD88C6A),
                                              fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReadingProvider>();
    final s = provider.s;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF7F0),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Color(0xFF3E352E)),
          onPressed: () {
            HapticFeedback.selectionClick();
            setState(() {
              _showTopPopover = !_showTopPopover;
              _showFanMenu = false;
            });
          },
        ),
        title: Text(
          s.categoryName(provider.selectedCategory),
          style: const TextStyle(
            color: Color(0xFF3E352E),
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        actions: [
          // 상단 오른쪽 4개 언어 빠른 전환 버튼 (한국어 / 중국어 / 영어 / 일본어)
          PopupMenuButton<AppLang>(
            color: const Color(0xFFFAF7F0),
            icon: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF0E9DC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language, size: 14, color: Color(0xFF5D4A3E)),
                  const SizedBox(width: 4),
                  Text(
                    s.langLabel,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF3E352E)),
                  ),
                ],
              ),
            ),
            onSelected: (lang) {
              HapticFeedback.selectionClick();
              provider.setLanguage(lang);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: AppLang.ko, child: Text('한국어')),
              PopupMenuItem(value: AppLang.zh, child: Text('简体中文')),
              PopupMenuItem(value: AppLang.en, child: Text('English')),
              PopupMenuItem(value: AppLang.ja, child: Text('日本語')),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            if (_isImporting)
              const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ChickMascot(pose: ChickPose.reading, size: 56),
                    SizedBox(height: 12),
                    CircularProgressIndicator(color: Color(0xFFD88C6A)),
                  ],
                ),
              )
            else if (provider.filteredBooks.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ChickMascot(pose: ChickPose.sleeping, size: 68),
                      const SizedBox(height: 12),
                      Text(
                        s.tr('empty_shelf'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF7A6A5E)),
                      ),
                    ],
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth >= 600 ? 4 : 3;
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: 0.60,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 20,
                    ),
                    itemCount: provider.filteredBooks.length,
                    itemBuilder: (context, index) {
                      final book = provider.filteredBooks[index];
                      return _BookCard(
                        book: book,
                        index: index,
                        coverColor: _parseHex(book.coverColor),
                        onToggleFavorite: () => provider.toggleBookFavorite(book),
                        onLongPress: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: const Color(0xFFFAF7F0),
                              title: Text(book.title, style: const TextStyle(fontSize: 16)),
                              content: Text(s.tr('delete_book_q')),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: Text(s.tr('cancel'))),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFFEF7A6B)),
                                  onPressed: () {
                                    provider.deleteBook(book.id);
                                    Navigator.pop(ctx);
                                  },
                                  child: Text(s.tr('delete')),
                                ),
                              ],
                            ),
                          );
                        },
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ReaderScreen(
                                book: book,
                                initialChapterIndex: book.lastChapterIndex,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),

            if (_showTopPopover || _showFanMenu)
              GestureDetector(
                onTap: () => setState(() {
                  _showTopPopover = false;
                  _showFanMenu = false;
                }),
                child: Container(color: Colors.black.withValues(alpha: 0.28)),
              ),

            if (_showTopPopover)
              Positioned(
                top: 6,
                left: 16,
                child: _buildTopPopoverMenu(provider),
              ),

            if (_showFanMenu)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildFanAddMenu(s),
              ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildTopPopoverMenu(ReadingProvider provider) {
    final s = provider.s;
    final filteredWords = provider.words.where((w) {
      if (_wordSearch.isEmpty) return true;
      final q = _wordSearch.toLowerCase();
      return w.word.toLowerCase().contains(q) ||
          w.bookTitle.toLowerCase().contains(q) ||
          w.coreMeaning.toLowerCase().contains(q);
    }).toList();

    final Map<String, List<WordItem>> grouped = {};
    for (final w in filteredWords) {
      grouped.putIfAbsent(w.bookTitle, () => []).add(w);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(20),
          color: const Color(0xFFFAF7F0),
          child: Container(
            width: 312,
            constraints: const BoxConstraints(maxHeight: 490),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE3DACB)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0E9DC),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _popoverTab = 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: _popoverTab == 0
                                  ? const Color(0xFFFFE57F)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            alignment: Alignment.center,
                            child: Text(s.tr('tab_categories'),
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF3E352E))),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _popoverTab = 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: _popoverTab == 1
                                  ? const Color(0xFFFFE57F)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            alignment: Alignment.center,
                            child: Text('${s.tr('tab_vocab')} (${provider.words.length})',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF3E352E))),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_popoverTab == 0)
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        ...provider.categories.map((cat) {
                          final isSelected = provider.selectedCategory == cat;
                          final isFavCat = cat == 'FAVORITES';
                          return ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            tileColor: isSelected ? const Color(0xFFF3ECE0) : null,
                            leading: Icon(
                              isFavCat ? Icons.star_rounded : Icons.folder_outlined,
                              size: 18,
                              color: isSelected
                                  ? const Color(0xFFD88C6A)
                                  : const Color(0xFF7A6A5E),
                            ),
                            title: Text(s.categoryName(cat), style: const TextStyle(fontSize: 14)),
                            trailing: isSelected
                                ? const Icon(Icons.check, size: 16, color: Color(0xFFD88C6A))
                                : null,
                            onTap: () {
                              provider.setCategory(cat);
                              setState(() => _showTopPopover = false);
                            },
                          );
                        }),
                        const Divider(height: 12),
                        ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          leading: const Icon(Icons.create_new_folder_outlined,
                              size: 18, color: Color(0xFFD88C6A)),
                          title: Text(s.tr('add_category'),
                              style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFD88C6A))),
                          onTap: _openAddCategoryDialog,
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          onChanged: (v) => setState(() => _wordSearch = v),
                          decoration: InputDecoration(
                            hintText: s.tr('search_word'),
                            prefixIcon: const Icon(Icons.search, size: 18),
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFFE3DACB)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // 도서별로 접어서 분류 표시 (한눈에 보기 쉽게)
                        Flexible(
                          child: ListView(
                            shrinkWrap: true,
                            children: grouped.entries.map((entry) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFEDE6D8)),
                                ),
                                child: ExpansionTile(
                                  initiallyExpanded: true,
                                  dense: true,
                                  shape: const Border(),
                                  title: Text(
                                    '📖 ${entry.key} (${entry.value.length})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Color(0xFF3E352E),
                                    ),
                                  ),
                                  children: entry.value.map((w) {
                                    return ListTile(
                                      dense: true,
                                      onTap: () => _jumpToWordLocation(provider, w),
                                      title: Text(w.word,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold, fontSize: 13)),
                                      subtitle: Text(w.coreMeaning,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 11)),
                                      trailing: Text(
                                        s.tr('jump_source'),
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFFD88C6A),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFFE57F),
                              foregroundColor: const Color(0xFF3E352E),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            onPressed: () => _openFullVocabularySheet(provider),
                            icon: const Icon(Icons.open_in_full, size: 15),
                            label: Text(s.tr('view_all_vocab'),
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Positioned(
          right: 26,
          top: -18,
          child: ChickMascot(pose: ChickPose.peeking, size: 36),
        ),
      ],
    );
  }

  Widget _buildFanAddMenu(AppStrings s) {
    return CustomPaint(
      painter: _FanArchPainter(),
      child: Container(
        height: 235,
        padding: const EdgeInsets.fromLTRB(12, 26, 12, 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _FanOptionItem(
                icon: Icons.cloud_outlined,
                label: s.tr('fan_cloud'),
                sub: s.tr('fan_cloud_sub'),
                onTap: () => _openManualBookDialog(s.tr('fan_cloud')),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 36),
              child: _FanOptionItem(
                icon: Icons.picture_as_pdf_outlined,
                label: s.tr('fan_local'),
                sub: s.tr('fan_local_sub'),
                badge: s.tr('fan_local_badge'),
                isPrimary: true,
                onTap: _handleRealFileImport,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 34),
              child: _FanOptionItem(
                icon: Icons.menu_book_outlined,
                label: s.tr('fan_shared'),
                sub: s.tr('fan_shared_sub'),
                onTap: () => _openManualBookDialog(s.tr('fan_shared')),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _FanOptionItem(
                icon: Icons.edit_note_outlined,
                label: s.tr('fan_note'),
                sub: s.tr('fan_note_sub'),
                onTap: () => _openManualBookDialog(s.tr('fan_note')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: Color(0xFFFAF7F0),
        border: Border(top: BorderSide(color: Color(0xFFE8E0D2))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF3D3C8).withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const ChickMascot(pose: ChickPose.reading, size: 40),
          ),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() {
                _showFanMenu = !_showFanMenu;
                _showTopPopover = false;
              });
            },
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: _showFanMenu ? const Color(0xFFFFF8E7) : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _showFanMenu ? const Color(0xFFD97D67) : const Color(0xFFD88C6A),
                  width: _showFanMenu ? 2.5 : 1.5,
                ),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
              ),
              child: const Icon(
                Icons.add,
                color: Color(0xFF3E352E),
                size: 26,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const PlanStatsScreen(),
                  transitionDuration: Duration.zero,
                ),
              );
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: ChickMascot(pose: ChickPose.alarm, size: 40),
            ),
          ),
        ],
      ),
    );
  }
}

class _FanArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFAF7F0)
      ..style = PaintingStyle.fill;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.42)
      ..quadraticBezierTo(size.width * 0.5, -size.height * 0.12, size.width, size.height * 0.42)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, shadowPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BookCard extends StatelessWidget {
  final BookItem book;
  final int index;
  final Color coverColor;
  final VoidCallback onToggleFavorite;
  final VoidCallback onLongPress;
  final VoidCallback onTap;

  const _BookCard({
    required this.book,
    required this.index,
    required this.coverColor,
    required this.onToggleFavorite,
    required this.onLongPress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (book.progress * 100).round();
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: coverColor,
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 1,
                      color: Colors.black.withValues(alpha: 0.08),
                    ),
                  ),
                  if (book.isSample)
                    Positioned(
                      left: 13,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'SAMPLE',
                          style: TextStyle(
                            fontSize: 7.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF5D4A3E),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: GestureDetector(
                      onTap: onToggleFavorite,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.65),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          book.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                          size: 16,
                          color: book.isFavorite
                              ? const Color(0xFFE58B3A)
                              : const Color(0xFF7A6A5E),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 12,
                    right: 8,
                    child: Text(
                      book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        color: const Color(0xFF3E352E).withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            book.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF3E352E),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: book.progress,
                    minHeight: 4,
                    backgroundColor: const Color(0xFFE6DEC8),
                    color: const Color(0xFFD88C6A),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text('$pct%',
                  style: const TextStyle(fontSize: 10, color: Color(0xFF8C7B6E))),
            ],
          ),
        ],
      ),
    );
  }
}

class _FanOptionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final String? badge;
  final bool isPrimary;
  final VoidCallback onTap;

  const _FanOptionItem({
    required this.icon,
    required this.label,
    required this.sub,
    this.badge,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isPrimary)
            const Padding(
              padding: EdgeInsets.only(bottom: 2),
              child: ChickMascot(pose: ChickPose.peeking, size: 32),
            ),
          Container(
            width: isPrimary ? 62 : 50,
            height: isPrimary ? 62 : 50,
            decoration: BoxDecoration(
              color: isPrimary ? const Color(0xFFFFF4D2) : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: isPrimary ? const Color(0xFFE8B86B) : const Color(0xFFE0D6C5),
                width: isPrimary ? 2.5 : 1,
              ),
              boxShadow: isPrimary
                  ? [
                      BoxShadow(
                        color: const Color(0xFFFFE57F).withValues(alpha: 0.7),
                        blurRadius: 12,
                        spreadRadius: 2,
                      )
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              color: isPrimary ? const Color(0xFFD97D67) : const Color(0xFF6E5D52),
              size: isPrimary ? 26 : 22,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: isPrimary ? 12 : 11,
              fontWeight: isPrimary ? FontWeight.bold : FontWeight.w500,
              color: const Color(0xFF3E352E),
            ),
          ),
          Text(sub, style: const TextStyle(fontSize: 9, color: Color(0xFF8C7B6E))),
          if (badge != null) ...[
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: const Color(0xFFF3E3C8),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge!,
                style: const TextStyle(fontSize: 8.5, color: Color(0xFF7A5C38)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
