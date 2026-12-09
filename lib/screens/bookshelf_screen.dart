import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/reading_provider.dart';
import '../widgets/chick_widgets.dart';
import 'plan_stats_screen.dart';
import 'reader_screen.dart';
import 'wordbook_screen.dart';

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
  bool _searching = false;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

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
            const ChickMascot(pose: ChickPose.reading, size: 30),
            const SizedBox(width: 8),
            Expanded(
              child: Text(p.t('newCategory'),
                  style: const TextStyle(fontSize: 16, color: Color(0xFF3E352E))),
            ),
          ],
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(labelText: p.t('categoryName'), hintText: p.t('categoryHint')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(p.t('cancel'), style: const TextStyle(color: Color(0xFF8C7B6E))),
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
            child: Text(p.t('add')),
          ),
        ],
      ),
    );
  }

  void _openAddBookDialog(String sourceKey) {
    setState(() => _showFanMenu = false);
    final provider = context.read<ReadingProvider>();
    final formKey = GlobalKey<FormState>();
    final isShared = sourceKey == 'fanShared';
    final titleCtrl = TextEditingController(text: isShared ? 'Pride and Prejudice' : '');
    final authorCtrl = TextEditingController(text: isShared ? 'Jane Austen' : '');
    final contentCtrl = TextEditingController();
    final editableCats =
        provider.categories.where((c) => c != 'cat_all' && c != 'cat_fav').toList();
    String category = editableCats.isNotEmpty ? editableCats.first : 'cat_lit';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF7F0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const ChickMascot(pose: ChickPose.reading, size: 32),
            const SizedBox(width: 8),
            Expanded(
              child: Text(provider.t(sourceKey),
                  style: const TextStyle(fontSize: 17, color: Color(0xFF3E352E))),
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
                  decoration: InputDecoration(labelText: provider.t('titleLabel')),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? provider.t('titleRequired') : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: authorCtrl,
                  decoration: InputDecoration(labelText: provider.t('authorLabel')),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? provider.t('authorRequired') : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: InputDecoration(labelText: provider.t('categorySelect')),
                  items: editableCats
                      .map((e) => DropdownMenuItem(value: e, child: Text(provider.catLabel(e))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) category = v;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: contentCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: provider.t('firstChapter'),
                    hintText: provider.t('firstChapterHint'),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(provider.t('cancel'), style: const TextStyle(color: Color(0xFF8C7B6E))),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFE57F),
              foregroundColor: const Color(0xFF3E352E),
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              provider.addNewBook(
                titleCtrl.text.trim(),
                authorCtrl.text.trim(),
                category,
                contentCtrl.text.trim(),
              );
              HapticFeedback.lightImpact();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(provider.t('bookAdded'))));
            },
            child: Text(provider.t('importBtn')),
          ),
        ],
      ),
    );
  }

  /// 길게 누르기: 분류 이동 / 삭제
  void _showBookActions(BookItem book) {
    HapticFeedback.mediumImpact();
    final p = context.read<ReadingProvider>();
    final cats = p.categories.where((c) => c != 'cat_all' && c != 'cat_fav').toList();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFFAF7F0),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            children: [
              Text(book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(p.t('moveTo'), style: const TextStyle(fontSize: 12, color: Color(0xFF8C7B6E))),
              Wrap(
                spacing: 8,
                children: cats
                    .map((c) => ChoiceChip(
                          label: Text(p.catLabel(c), style: const TextStyle(fontSize: 12)),
                          selected: book.category == c,
                          selectedColor: const Color(0xFFFFE57F),
                          onSelected: (_) {
                            p.moveBookToCategory(book, c);
                            Navigator.pop(ctx);
                          },
                        ))
                    .toList(),
              ),
              const Divider(height: 24),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Color(0xFFB5544A)),
                title: Text(p.t('deleteBook'), style: const TextStyle(color: Color(0xFFB5544A))),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDeleteBook(book);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteBook(BookItem book) {
    final p = context.read<ReadingProvider>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF7F0),
        title: Text(p.t('deleteBook'), style: const TextStyle(fontSize: 16)),
        content: Text('“${book.title}”\n${p.t('deleteBookConfirm')}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(p.t('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB5544A)),
            onPressed: () {
              p.deleteBook(book);
              Navigator.pop(ctx);
            },
            child: Text(p.t('delete')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReadingProvider>();
    final books = provider.filteredBooks;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF7F0),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Color(0xFF3E352E)),
          onPressed: () => setState(() {
            _showTopPopover = !_showTopPopover;
            _showFanMenu = false;
          }),
        ),
        title: _searching
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: provider.setBookSearch,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                  hintText: provider.t('searchBooksHint'),
                  border: InputBorder.none,
                ),
              )
            : Text(
                provider.catLabel(provider.selectedCategory),
                style: const TextStyle(
                    color: Color(0xFF3E352E), fontSize: 18, fontWeight: FontWeight.w600),
              ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search, color: const Color(0xFF3E352E)),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) {
                _searchCtrl.clear();
                provider.setBookSearch('');
              }
            }),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (provider.isLoading)
            const LoadingStateView()
          else if (provider.errorMessage != null)
            ErrorStateView(message: provider.errorMessage!, onRetry: () => provider.initLoad())
          else if (books.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ChickMascot(pose: ChickPose.sleeping, size: 80),
                    const SizedBox(height: 12),
                    Text(
                      provider.bookSearch.isNotEmpty ? provider.t('noResults') : provider.t('emptyShelf'),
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
                  itemCount: books.length,
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return _BookCard(
                      book: book,
                      index: index,
                      coverColor: _parseHex(book.coverColor),
                      onToggleFavorite: () {
                        HapticFeedback.selectionClick();
                        provider.toggleBookFavorite(book);
                      },
                      onLongPress: () => _showBookActions(book),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ReaderScreen(book: book)),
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
            Positioned(top: 22, left: 12, child: _buildTopPopoverMenu(provider)),
          if (_showFanMenu)
            Positioned(left: 0, right: 0, bottom: 0, child: _buildFanAddMenu(provider)),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _tab(String text, int idx) {
    final sel = _popoverTab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _popoverTab = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: sel ? const Color(0xFFFFE57F) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF3E352E))),
        ),
      ),
    );
  }

  Widget _buildTopPopoverMenu(ReadingProvider provider) {
    final size = MediaQuery.of(context).size;
    final width = (size.width - 24).clamp(280.0, 360.0).toDouble();
    final height = (size.height * 0.72).clamp(360.0, 560.0).toDouble();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(20),
          color: const Color(0xFFFAF7F0),
          child: Container(
            width: width,
            height: height,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE3DACB)),
            ),
            child: Column(
              children: [
                const Center(child: LangCapsule()),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0E9DC),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      _tab(provider.t('shelfCategories'), 0),
                      _tab(provider.t('wordbook'), 1),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _popoverTab == 0 ? _buildCategoryList(provider) : _buildWordList(provider),
                ),
              ],
            ),
          ),
        ),
        const Positioned(right: 26, top: -18, child: ChickMascot(pose: ChickPose.peeking, size: 36)),
      ],
    );
  }

  Widget _buildCategoryList(ReadingProvider provider) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        ...provider.categories.map((cat) {
          final isSelected = provider.selectedCategory == cat;
          final isFavCat = cat == 'cat_fav';
          final deletable = !provider.isBuiltInCategory(cat) && !provider.categoryHasBooks(cat);
          return ListTile(
            dense: true,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            tileColor: isSelected ? const Color(0xFFF3ECE0) : null,
            leading: Icon(
              isFavCat ? Icons.star_rounded : Icons.folder_outlined,
              size: 18,
              color: isSelected ? const Color(0xFFD88C6A) : const Color(0xFF7A6A5E),
            ),
            title: Text(provider.catLabel(cat), style: const TextStyle(fontSize: 14)),
            trailing: deletable
                ? IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF8C7B6E)),
                    onPressed: () => provider.deleteCategory(cat),
                  )
                : (isSelected ? const Icon(Icons.check, size: 16, color: Color(0xFFD88C6A)) : null),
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
          leading: const Icon(Icons.create_new_folder_outlined, size: 18, color: Color(0xFFD88C6A)),
          title: Text('+ ${provider.t('addCategory')}',
              style: const TextStyle(
                  fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFFD88C6A))),
          onTap: _openAddCategoryDialog,
        ),
        const Divider(height: 12),
        // json-server 선택 동기화
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              const Icon(Icons.sync, size: 18, color: Color(0xFF7A6A5E)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(provider.t('syncTitle'), style: const TextStyle(fontSize: 13)),
              ),
              Transform.scale(
                scale: 0.8,
                child: Switch(
                  value: provider.syncEnabled,
                  activeThumbColor: Colors.white,
                  activeTrackColor: const Color(0xFFD88C6A),
                  onChanged: provider.setSyncEnabled,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  provider.syncing
                      ? provider.t('syncing')
                      : provider.syncStatus == 'ok'
                          ? provider.t('syncOk')
                          : provider.syncStatus == 'offline'
                              ? provider.t('syncOffline')
                              : provider.t('syncHint'),
                  style: const TextStyle(fontSize: 11, color: Color(0xFF8C7B6E)),
                ),
              ),
              TextButton(
                onPressed: provider.syncing ? null : provider.syncNow,
                child: Text(provider.t('syncNow'), style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWordList(ReadingProvider provider) {
    final q = _wordSearch.trim().toLowerCase();
    final filtered = provider.words.where((w) {
      if (q.isEmpty) return true;
      return w.word.toLowerCase().contains(q) ||
          w.bookTitle.toLowerCase().contains(q) ||
          w.defFor(provider.lang).toLowerCase().contains(q);
    }).toList();
    final grouped = <String, List<WordItem>>{};
    for (final w in filtered) {
      grouped.putIfAbsent(w.bookTitle, () => []).add(w);
    }

    return Column(
      children: [
        TextField(
          onChanged: (v) => setState(() => _wordSearch = v),
          decoration: InputDecoration(
            hintText: provider.t('wordSearchHint'),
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
        const SizedBox(height: 6),
        Expanded(
          child: grouped.isEmpty
              ? Center(
                  child: Text(provider.t('noWords'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF8C7B6E))),
                )
              : ListView(
                  padding: EdgeInsets.zero,
                  children: grouped.entries.map((entry) {
                    return Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        key: PageStorageKey('pop_${entry.key}'),
                        initiallyExpanded: grouped.length == 1 || q.isNotEmpty,
                        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                        childrenPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          '📖 ${entry.key} (${entry.value.length}${provider.t('wordsUnit')})',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF5D4A3E)),
                        ),
                        children: entry.value
                            .map((w) => WordCard(
                                  key: ValueKey('pw_${w.id}'),
                                  word: w,
                                  compact: true,
                                  onJump: () {
                                    setState(() => _showTopPopover = false);
                                    openWordInReader(context, provider, w);
                                  },
                                  onDelete: () => provider.removeWord(w.id),
                                ))
                            .toList(),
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
            ),
            icon: const Icon(Icons.open_in_full, size: 16),
            label: Text(provider.t('viewAllWordbook'), style: const TextStyle(fontSize: 13)),
            onPressed: () {
              setState(() => _showTopPopover = false);
              Navigator.push(
                context,
                MaterialPageRoute(fullscreenDialog: true, builder: (_) => const WordBookScreen()),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFanAddMenu(ReadingProvider p) {
    return CustomPaint(
      painter: _FanArchPainter(),
      child: SafeArea(
        top: false,
        child: Container(
          height: 235,
          padding: const EdgeInsets.fromLTRB(8, 26, 8, 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _FanOptionItem(
                  icon: Icons.cloud_outlined,
                  label: p.t('fanCloud'),
                  sub: p.t('fanCloudSub'),
                  onTap: () => _openAddBookDialog('fanCloud'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: _FanOptionItem(
                  icon: Icons.picture_as_pdf_outlined,
                  label: p.t('fanLocal'),
                  sub: 'EPUB/TXT/PDF',
                  badge: p.t('fanBadge'),
                  isPrimary: true,
                  onTap: () => _openAddBookDialog('fanLocal'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 34),
                child: _FanOptionItem(
                  icon: Icons.menu_book_outlined,
                  label: p.t('fanShared'),
                  sub: p.t('fanSharedSub'),
                  onTap: () => _openAddBookDialog('fanShared'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _FanOptionItem(
                  icon: Icons.edit_note_outlined,
                  label: p.t('fanNote'),
                  sub: p.t('fanNoteSub'),
                  onTap: () => _openAddBookDialog('fanNote'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3D3C8).withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const ChickMascot(pose: ChickPose.reading, size: 42),
                ),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _showFanMenu = !_showFanMenu;
                      _showTopPopover = false;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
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
                    child: AnimatedRotation(
                      turns: _showFanMenu ? 0.125 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(Icons.add, color: Color(0xFF3E352E), size: 26),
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
                    child: ChickMascot(pose: ChickPose.alarm, size: 42),
                  ),
                ),
              ],
            ),
          ),
        ),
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
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _BookCard({
    required this.book,
    required this.index,
    required this.coverColor,
    required this.onToggleFavorite,
    required this.onTap,
    required this.onLongPress,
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
                  Positioned(
                    left: 16,
                    top: 16,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.35),
                        shape: index.isEven ? BoxShape.circle : BoxShape.rectangle,
                        borderRadius: index.isEven ? null : BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  // 整书收藏星标按钮（书架分类「즐겨찾기」同步）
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
              child: ChickMascot(pose: ChickPose.peeking, size: 34),
            ),
          Container(
            width: isPrimary ? 64 : 52,
            height: isPrimary ? 64 : 52,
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
              size: isPrimary ? 28 : 22,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: isPrimary ? 12.5 : 11.5,
              fontWeight: isPrimary ? FontWeight.bold : FontWeight.w500,
              color: const Color(0xFF3E352E),
            ),
          ),
          Text(sub, style: const TextStyle(fontSize: 9.5, color: Color(0xFF8C7B6E))),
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
                style: const TextStyle(fontSize: 9, color: Color(0xFF7A5C38)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
