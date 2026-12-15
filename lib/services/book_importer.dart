import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';
import '../models.dart';

class BookImporterService {
  static Future<BookItem?> pickAndParseBook(String targetCategory) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub', 'pdf', 'txt'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) return null;

    final rawName = file.name;
    final dotIdx = rawName.lastIndexOf('.');
    final baseTitle = dotIdx != -1 ? rawName.substring(0, dotIdx) : rawName;
    final ext = (file.extension ?? '').toLowerCase();

    if (ext == 'epub') {
      return _parseEpub(bytes, baseTitle, targetCategory);
    } else if (ext == 'pdf') {
      return _parsePdf(bytes, baseTitle, targetCategory);
    } else {
      return _parseTxt(bytes, baseTitle, targetCategory);
    }
  }

  static BookItem _parseEpub(Uint8List bytes, String fallbackTitle, String category) {
    final archive = ZipDecoder().decodeBytes(bytes);
    String title = fallbackTitle;
    String author = 'EPUB Author';
    final List<ChapterItem> chapters = [];

    // 1. OPF 메타데이터 파싱 시도
    for (final file in archive) {
      if (file.isFile && file.name.toLowerCase().endsWith('.opf')) {
        try {
          final xmlStr = utf8.decode(file.content as List<int>, allowMalformed: true);
          final doc = XmlDocument.parse(xmlStr);
          final titleElems = doc.findAllElements('dc:title');
          if (titleElems.isNotEmpty && titleElems.first.innerText.trim().isNotEmpty) {
            title = titleElems.first.innerText.trim();
          }
          final creatorElems = doc.findAllElements('dc:creator');
          if (creatorElems.isNotEmpty && creatorElems.first.innerText.trim().isNotEmpty) {
            author = creatorElems.first.innerText.trim();
          }
        } catch (_) {}
        break;
      }
    }

    // 2. XHTML / HTML 챕터 본문 추출
    final htmlFiles = archive
        .where((f) =>
            f.isFile &&
            (f.name.toLowerCase().endsWith('.xhtml') ||
                f.name.toLowerCase().endsWith('.html') ||
                f.name.toLowerCase().endsWith('.htm')))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    int idx = 1;
    for (final f in htmlFiles) {
      final rawHtml = utf8.decode(f.content as List<int>, allowMalformed: true);
      final plain = _stripHtml(rawHtml);
      if (plain.length < 60) continue; // 표지·저작권 등 빈 페이지는 건너뜀
      chapters.add(
        ChapterItem(
          index: idx,
          title: 'Chapter $idx',
          content: plain,
        ),
      );
      idx++;
      if (idx > 40) break;
    }

    if (chapters.isEmpty) {
      chapters.add(
        ChapterItem(
          index: 1,
          title: 'Chapter 1',
          content: 'EPUB file loaded: $title. Select any text to highlight or look up definitions.',
        ),
      );
    }

    return BookItem(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      author: author,
      category: category,
      isFavorite: false,
      isSample: false,
      progress: 0.0,
      coverColor: '#D6C7E8',
      chapters: chapters,
    );
  }

  static BookItem _parsePdf(Uint8List bytes, String fallbackTitle, String category) {
    final PdfDocument document = PdfDocument(inputBytes: bytes);
    final PdfTextExtractor extractor = PdfTextExtractor(document);
    final int pageCount = document.pages.count;
    final List<ChapterItem> chapters = [];

    // 5페이지씩 묶어 하나의 읽기 챕터로 합침
    const int pagesPerChapter = 5;
    int chapterIdx = 1;
    for (int start = 0; start < pageCount; start += pagesPerChapter) {
      final int end = (start + pagesPerChapter - 1).clamp(0, pageCount - 1);
      final String extracted = extractor.extractText(startPageIndex: start, endPageIndex: end).trim();
      if (extracted.isNotEmpty) {
        chapters.add(
          ChapterItem(
            index: chapterIdx,
            title: 'Pages ${start + 1}–${end + 1}',
            content: extracted.replaceAll(RegExp(r'\r\n|\r'), '\n'),
          ),
        );
        chapterIdx++;
      }
      if (chapterIdx > 40) break;
    }
    document.dispose();

    if (chapters.isEmpty) {
      chapters.add(
        ChapterItem(
          index: 1,
          title: 'Page 1',
          content: 'PDF imported ($fallbackTitle). Note: Scanned image-only PDFs contain no selectable text layer.',
        ),
      );
    }

    return BookItem(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      title: fallbackTitle,
      author: 'PDF Document',
      category: category,
      isFavorite: false,
      isSample: false,
      progress: 0.0,
      coverColor: '#F3D3C8',
      chapters: chapters,
    );
  }

  static BookItem _parseTxt(Uint8List bytes, String fallbackTitle, String category) {
    final text = utf8.decode(bytes, allowMalformed: true).trim();
    final chunks = <ChapterItem>[];
    const int chunkSize = 2500;
    int idx = 1;
    for (int i = 0; i < text.length; i += chunkSize) {
      final end = (i + chunkSize).clamp(0, text.length);
      chunks.add(
        ChapterItem(
          index: idx,
          title: 'Part $idx',
          content: text.substring(i, end),
        ),
      );
      idx++;
    }
    if (chunks.isEmpty) {
      chunks.add(ChapterItem(index: 1, title: 'Part 1', content: 'Empty text file.'));
    }

    return BookItem(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      title: fallbackTitle,
      author: 'TXT Import',
      category: category,
      isFavorite: false,
      isSample: false,
      progress: 0.0,
      coverColor: '#DCE8DF',
      chapters: chunks,
    );
  }

  static String _stripHtml(String html) {
    var text = html
        .replaceAll(RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<script[^>]*>[\s\S]*?</script>', caseSensitive: false), '')
        .replaceAll(RegExp(r'</p>|</div>|<br\s*/?>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ');
    text = text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
    return text.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }
}
