import 'package:flutter_test/flutter_test.dart';
import 'package:meetbooks_v2/data/dictionary.dart';
import 'package:meetbooks_v2/l10n.dart';
import 'package:meetbooks_v2/models.dart';

void main() {
  test('dictionary returns core definition and 4-language nuance', () {
    final a = DictionaryService.analyze('essential', 'what is essential is invisible to the eye.');
    expect(a.entry, isNotNull);
    expect(a.phonetic, '/ɪˈsenʃl/');
    expect(a.pos, 'adj.');
    for (final lang in ['ko', 'zh', 'en', 'ja']) {
      expect(a.defs[lang], isNotEmpty);
      expect(a.nuances[lang], isNotEmpty);
    }
  });

  test('l10n switches language at runtime', () {
    expect(L10n.t(AppLocale.ko, 'aiDict'), 'AI 사전');
    expect(L10n.t(AppLocale.en, 'aiDict'), 'AI Dict');
    expect(L10n.t(AppLocale.zh, 'note'), '笔记');
    expect(L10n.t(AppLocale.ja, 'note'), 'ノート');
  });

  test('plan minutes are parsed from time range', () {
    final p = ReadingPlanItem(
      id: '1',
      date: '2026-12-09',
      timeRange: '20:00 - 20:45',
      title: 't',
      subtitle: 's',
      tag: '',
      color: '#FFFFFF',
      completed: false,
    );
    expect(p.plannedMinutes, 45);
  });
}
