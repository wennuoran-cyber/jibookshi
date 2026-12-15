class DictionaryResult {
  final String word;
  final String phonetic;
  final String pos;
  final String coreMeaning;
  final String contextMeaning;

  const DictionaryResult({
    required this.word,
    required this.phonetic,
    required this.pos,
    required this.coreMeaning,
    required this.contextMeaning,
  });
}

class AiDictionaryEngine {
  static const Map<String, Map<String, String>> _lexicon = {
    'essential': {
      'phonetic': '/ɪˈsenʃl/',
      'pos': 'adj.',
      'core': '본질적인, 필수적인 · absolutely necessary; fundamental to existence',
    },
    'invisible': {
      'phonetic': '/ɪnˈvɪzəbl/',
      'pos': 'adj.',
      'core': '보이지 않는 · unable to be seen by the physical eye',
    },
    'solitude': {
      'phonetic': '/ˈsɒlɪtjuːd/',
      'pos': 'n.',
      'core': '고독, 고요함 · peaceful state of being alone without loneliness',
    },
    'magnificent': {
      'phonetic': '/mæɡˈnɪfɪsnt/',
      'pos': 'adj.',
      'core': '장엄한, 훌륭한 · impressively beautiful, elaborate, or striking',
    },
    'primeval': {
      'phonetic': '/praɪˈmiːvl/',
      'pos': 'adj.',
      'core': '원시의, 태고의 · of the earliest time in history; ancient',
    },
    'cosmos': {
      'phonetic': '/ˈkɒzmɒs/',
      'pos': 'n.',
      'core': '우주, 질서 있는 세계 · the universe seen as a well-ordered whole',
    },
    'enigmatic': {
      'phonetic': '/ˌenɪɡˈmætɪk/',
      'pos': 'adj.',
      'core': '수수께끼 같은, 불가해한 · mysterious and difficult to interpret',
    },
    'voluntary': {
      'phonetic': '/ˈvɒləntri/',
      'pos': 'adj.',
      'core': '자발적인, 의식적인 · done or acting of one’s own conscious will',
    },
    'deliberately': {
      'phonetic': '/dɪˈlɪbərətli/',
      'pos': 'adv.',
      'core': '의도적으로, 신중하게 · consciously and intentionally',
    },
    'horizon': {
      'phonetic': '/həˈraɪzn/',
      'pos': 'n.',
      'core': '지평선, 시야 · the line where earth meets sky; scope of perception',
    },
  };

  static DictionaryResult lookup(String rawSelection, String fullParagraph) {
    final cleaned = rawSelection.trim();
    final lowerKey = cleaned.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    final entry = _lexicon[lowerKey];

    // 선택한 단어가 포함된 문장 전체를 문맥 근거로 추출
    final sentences = fullParagraph.split(RegExp(r'(?<=[.!?])\s+'));
    String matchedSentence = fullParagraph;
    for (final s in sentences) {
      if (s.toLowerCase().contains(cleaned.toLowerCase())) {
        matchedSentence = s.trim();
        break;
      }
    }
    if (matchedSentence.length > 110) {
      matchedSentence = '${matchedSentence.substring(0, 110)}...';
    }

    if (entry != null) {
      return DictionaryResult(
        word: cleaned,
        phonetic: entry['phonetic']!,
        pos: entry['pos']!,
        coreMeaning: entry['core']!,
        contextMeaning:
            'In “$matchedSentence”, "$cleaned" carries the author’s core thematic emphasis within this scene.',
      );
    }

    final isPhrase = cleaned.contains(' ');
    return DictionaryResult(
      word: cleaned,
      phonetic: isPhrase ? '[idiom / phrase]' : '/${lowerKey.isEmpty ? "term" : lowerKey}/',
      pos: isPhrase ? 'phrase' : 'lexeme',
      coreMeaning: isPhrase
          ? '핵심 구문 · A literary expression conveying a unified descriptive or conceptual meaning.'
          : '핵심 어휘 · Standard lexical meaning denoting the primary concept or action of "$cleaned".',
      contextMeaning:
          'Contextual role in “$matchedSentence”: deepens the narrative tone and connects directly to the surrounding clause.',
    );
  }
}
