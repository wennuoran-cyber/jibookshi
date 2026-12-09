/// 내장 영어 원서 핵심 어휘 사전 + 문맥 해설 엔진 (완전 오프라인)
class DictEntry {
  final String word;
  final String ipa;
  final String pos;
  final String en;
  final String ko;
  final String zh;
  final String ja;
  final Map<String, String> nuance; // 선택: 손으로 쓴 깊은 문맥 해설 (언어별)

  const DictEntry(this.word, this.ipa, this.pos, this.en, this.ko, this.zh, this.ja,
      [this.nuance = const {}]);

  Map<String, String> get defs => {
        'en': en,
        'ko': ko,
        'zh': zh,
        'ja': ja,
      };
}

class DictAnalysis {
  final String word;
  final DictEntry? entry;
  final Map<String, String> defs;
  final Map<String, String> nuances;
  final String sentence;

  DictAnalysis({
    required this.word,
    required this.entry,
    required this.defs,
    required this.nuances,
    required this.sentence,
  });

  String get phonetic => entry?.ipa ?? '';
  String get pos => entry?.pos ?? '';
}

const List<DictEntry> _entries = [
  DictEntry('essential', '/ɪˈsenʃl/', 'adj.', 'absolutely necessary; extremely important; forming the core of something',
      '필수적인; 본질적인, 핵심적인', '必不可少的；本质的，核心的', '不可欠な；本質的な、核心の', {
    'en': 'The fox is not just saying "important". Essential points to what a thing truly is at its core: the heart sees the essence of love and friendship, while the eye only sees surfaces.',
    'ko': '여우의 말에서 essential은 단순히 "중요한"이 아니라 사물의 본질을 가리킵니다. 눈에 보이는 겉모습이 아닌, 마음으로만 볼 수 있는 사랑과 관계의 핵심이라는 문학적 의미입니다.',
    'zh': '在狐狸这句话里，essential 不只是“重要”，而是指事物的“本质”——真正珍贵的东西（爱与羁绊）看不见摸不着，只能用心去感受。',
    'ja': 'キツネの言葉での essential は単なる「重要」ではなく「本質」を指します。愛や絆といった大切なものは目には見えず、心でしか捉えられないという文学的な含意です。',
  }),
  DictEntry('solitude', '/ˈsɒlɪtjuːd/', 'n.', 'the state of being alone, especially in a peaceful way',
      '고독; 홀로 있음의 고요함', '孤独；独处时的宁静', '孤独；ひとりでいる静けさ', {
    'en': 'Unlike "loneliness", solitude here is gentle and chosen: the quiet beauty of a morning landscape with no one around, which sets a calm, contemplative mood.',
    'ko': 'loneliness(외로움)와 달리 solitude는 쓸쓸함이 아니라 평화로운 혼자만의 시간입니다. 안개 낀 아침 들판의 고요한 분위기를 만들어 줍니다.',
    'zh': '与带有悲伤色彩的 loneliness 不同，solitude 在这里是平和、惬意的“独处”，渲染出清晨田野里宁静而沉思的氛围。',
    'ja': 'loneliness（寂しさ）と違い、ここでの solitude は穏やかで心地よい「ひとりの時間」。朝の野原の静かで思索的な雰囲気を作っています。',
  }),
  DictEntry('cosmos', '/ˈkɒzmɒs/', 'n.', 'the universe seen as a well-ordered whole',
      '우주; 질서 있는 세계', '宇宙；有序的世界', '宇宙；秩序ある世界', {
    'en': 'Cosmos (rather than "space") stresses an ordered, harmonious universe, so the sentence frames civilizations as stars in a grand, meaningful pattern.',
    'ko': 'space가 아닌 cosmos를 쓴 것은 우주를 질서와 조화를 가진 하나의 거대한 체계로 보는 시선을 담기 위해서입니다. 문명이 별처럼 반짝인다는 시적 이미지를 만듭니다.',
    'zh': '作者用 cosmos 而不是 space，强调宇宙是“有秩序的整体”，把众多文明比作星辰，带有宏大而诗意的视角。',
    'ja': 'space ではなく cosmos を選ぶことで、宇宙を秩序と調和のある一つの体系として捉え、文明を星々になぞらえる壮大で詩的なイメージを生んでいます。',
  }),
  DictEntry('invisible', '/ɪnˈvɪzəbl/', 'adj.', 'impossible to see; hidden from view',
      '보이지 않는', '看不见的，无形的', '目に見えない', {
    'en': 'Here invisible is not literal blindness: it means things that cannot be seen but can be felt, the book\'s central contrast between the eye and the heart.',
    'ko': '여기서 invisible은 물리적으로 안 보인다는 뜻을 넘어, 눈이 아닌 마음으로만 느낄 수 있다는 이 책의 핵심 대비(눈 vs 마음)를 완성합니다.',
    'zh': '这里的 invisible 不是物理上的“看不见”，而是“只能用心感受”，完成了全书“眼睛 vs 心灵”的核心对照。',
    'ja': 'ここでの invisible は物理的に見えないという意味を超え、「目ではなく心で感じるもの」を表し、本作の核である目と心の対比を完成させます。',
  }),
  DictEntry('magnificent', '/mæɡˈnɪfɪsnt/', 'adj.', 'very beautiful and impressive; grand',
      '장엄한, 훌륭한', '壮丽的，宏伟的；极好的', '壮大な、見事な', {
    'en': 'The narrator remembers the picture with childlike awe: magnificent captures how a six-year-old felt overwhelmed by the wonder of the primeval forest.',
    'ko': '여섯 살 아이가 원시림 그림을 보고 느낀 경외감과 놀라움을 담은 단어로, 어른이 된 화자가 순수했던 시절을 회상하는 감정을 보여 줍니다.',
    'zh': '它传达了六岁孩子面对原始森林画作时的惊叹与敬畏，也暗含成年叙述者对纯真童年的怀念。',
    'ja': '6歳の子どもが原始林の絵に感じた畏敬と驚きを表し、大人になった語り手が純粋だった頃を懐かしむ気持ちがにじみます。',
  }),
  DictEntry('enigmatic', '/ˌenɪɡˈmætɪk/', 'adj.', 'mysterious and difficult to understand',
      '수수께끼 같은, 불가사의한', '神秘莫测的，难以捉摸的', '謎めいた、不可解な', {
    'en': 'Enigmatic suggests a meaningful message hidden in the noise: the background radiation feels like a puzzle humanity cannot yet decode.',
    'ko': '단순히 "이상하다"가 아니라 의미가 숨겨져 있지만 아직 풀 수 없는 수수께끼라는 뉘앙스입니다. 우주 배경 복사가 인류에게 던지는 미지의 신호를 암시합니다.',
    'zh': 'enigmatic 暗示背景辐射里藏着某种尚未破译的“信息”，不是单纯的奇怪，而是带着谜题意味的神秘。',
    'ja': '単に「変」なのではなく、意味が隠されているのにまだ解読できない謎というニュアンス。宇宙背景放射が人類に投げかける未知の信号を暗示します。',
  }),
  DictEntry('primeval', '/praɪˈmiːvl/', 'adj.', 'belonging to the earliest age of the world; ancient and untouched',
      '원시의, 태곳적의', '原始的，远古的', '原始の、太古の'),
  DictEntry('tiresome', '/ˈtaɪərsəm/', 'adj.', 'causing annoyance or boredom because of being repetitive',
      '성가신, 지겨운', '令人厌烦的，累人的', 'うんざりする、面倒な'),
  DictEntry('odd', '/ɒd/', 'adj.', 'strange or unusual', '이상한, 묘한', '奇怪的，古怪的', '奇妙な、変わった'),
  DictEntry('faint', '/feɪnt/', 'adj.', 'barely perceptible; weak', '희미한, 어렴풋한', '微弱的，隐约的', 'かすかな、ほのかな'),
  DictEntry('shimmer', '/ˈʃɪmə(r)/', 'v.', 'to shine with a soft, trembling light',
      '희미하게 반짝이다', '微微闪烁，闪耀', 'ちらちらと輝く'),
  DictEntry('fundamental', '/ˌfʌndəˈmentl/', 'adj.', 'forming the necessary base of something; basic',
      '근본적인, 기본적인', '根本的，基本的', '根本的な、基本の'),
  DictEntry('profound', '/prəˈfaʊnd/', 'adj.', 'very deep, intense or far-reaching',
      '깊은, 심오한', '深刻的，深邃的', '深い、深遠な'),
  DictEntry('voluntary', '/ˈvɒləntri/', 'adj.', 'done by free choice, not forced',
      '자발적인', '自愿的，自主的', '自発的な'),
  DictEntry('allocate', '/ˈæləkeɪt/', 'v.', 'to distribute resources for a particular purpose',
      '할당하다, 배분하다', '分配，分派', '割り当てる'),
  DictEntry('effortful', '/ˈefətfl/', 'adj.', 'requiring a lot of mental or physical effort',
      '노력이 필요한', '费力的，需要努力的', '努力を要する'),
  DictEntry('demand', '/dɪˈmɑːnd/', 'v.', 'to require; to need urgently', '요구하다, 필요로 하다', '需要，要求', '要求する、必要とする'),
  DictEntry('waver', '/ˈweɪvə(r)/', 'v.', 'to shake or become unsteady', '흔들리다, 동요하다', '动摇，摇摆', '揺らぐ、ためらう'),
  DictEntry('flicker', '/ˈflɪkə(r)/', 'v.', 'to burn or shine unsteadily', '깜박이다', '闪烁，忽明忽暗', '揺らめく、明滅する'),
  DictEntry('stillness', '/ˈstɪlnəs/', 'n.', 'complete absence of movement or sound', '고요함, 정적', '寂静，静止', '静けさ、静止'),
  DictEntry('comprehension', '/ˌkɒmprɪˈhenʃn/', 'n.', 'the ability to understand', '이해(력)', '理解（力）', '理解（力）'),
  DictEntry('nostalgia', '/nɒˈstældʒə/', 'n.', 'a sentimental longing for the past or for home', '향수, 그리움', '怀旧，乡愁', '郷愁、懐かしさ'),
  DictEntry('deliberately', '/dɪˈlɪbərətli/', 'adv.', 'consciously and on purpose; carefully', '의도적으로, 신중하게', '故意地；从容审慎地', '意図的に、慎重に'),
  DictEntry('surroundings', '/səˈraʊndɪŋz/', 'n.', 'the place and conditions around you', '환경, 주변', '周围环境', '環境、周囲'),
  DictEntry('drift', '/drɪft/', 'v.', 'to be carried slowly by wind or water', '떠돌다, 천천히 흘러가다', '漂移，飘荡', '漂う、流される'),
  DictEntry('scent', '/sent/', 'n.', 'a distinctive smell, usually pleasant', '향기', '气味，香气', '香り'),
  DictEntry('amber', '/ˈæmbə(r)/', 'adj.', 'having a warm yellow-orange colour', '호박색의', '琥珀色的', '琥珀色の'),
  DictEntry('horizon', '/həˈraɪzn/', 'n.', 'the line where earth and sky appear to meet', '수평선, 지평선', '地平线', '地平線、水平線'),
  DictEntry('waste', '/weɪst/', 'v.', 'to use carelessly or without result', '낭비하다', '浪费', '無駄にする'),
  DictEntry('accident', '/ˈæksɪdənt/', 'n.', 'an unexpected event; chance', '사고; 우연', '事故；偶然', '事故；偶然'),
  DictEntry('mist', '/mɪst/', 'n.', 'thin fog of tiny water drops', '옅은 안개', '薄雾', '霧、もや'),
  DictEntry('dew', '/djuː/', 'n.', 'small drops of water on surfaces in the morning', '이슬', '露水', '露'),
  DictEntry('rhythm', '/ˈrɪðəm/', 'n.', 'a regular pattern of sound or movement', '리듬, 규칙적 패턴', '节奏，韵律', 'リズム、周期'),
  DictEntry('countless', '/ˈkaʊntləs/', 'adj.', 'too many to be counted', '셀 수 없는', '无数的', '数えきれない'),
  DictEntry('civilization', '/ˌsɪvələˈzeɪʃn/', 'n.', 'an advanced human society', '문명', '文明', '文明'),
  DictEntry('automatically', '/ˌɔːtəˈmætɪkli/', 'adv.', 'without conscious thought or control', '자동으로', '自动地，无意识地', '自動的に'),
  DictEntry('attention', '/əˈtenʃn/', 'n.', 'notice taken of someone or something; focus', '주의, 집중', '注意力', '注意、集中'),
];

final Map<String, DictEntry> _index = {for (final e in _entries) e.word: e};

class DictionaryService {
  static int get size => _entries.length;

  static String _clean(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r"^[^a-z]+|[^a-z]+$"), '');
  }

  /// 단어 원형 후보를 생성해 사전에서 찾는다 (복수형·과거형·-ing 등 간단 처리)
  static DictEntry? lookup(String raw) {
    final w = _clean(raw);
    if (w.isEmpty || w.contains(' ')) return null;
    final cands = <String>[
      w,
      if (w.endsWith('ies')) '${w.substring(0, w.length - 3)}y',
      if (w.endsWith('es')) w.substring(0, w.length - 2),
      if (w.endsWith('s')) w.substring(0, w.length - 1),
      if (w.endsWith('ed')) w.substring(0, w.length - 2),
      if (w.endsWith('ed')) w.substring(0, w.length - 1),
      if (w.endsWith('ing')) w.substring(0, w.length - 3),
      if (w.endsWith('ing')) '${w.substring(0, w.length - 3)}e',
      if (w.endsWith('ly')) w.substring(0, w.length - 2),
    ];
    for (final c in cands) {
      final e = _index[c];
      if (e != null) return e;
    }
    return null;
  }

  /// 선택 문장 앞뒤에서 문장 경계를 찾아 해당 문장을 반환
  static String sentenceAround(String content, int start, int end) {
    if (content.isEmpty) return '';
    final s = start.clamp(0, content.length);
    final e = end.clamp(0, content.length);
    int a = s;
    while (a > 0) {
      final ch = content[a - 1];
      if (ch == '.' || ch == '!' || ch == '?' || ch == '\n') break;
      a--;
    }
    int b = e;
    while (b < content.length) {
      final ch = content[b];
      if (ch == '.' || ch == '!' || ch == '?' || ch == '\n') {
        b++;
        break;
      }
      b++;
    }
    return content.substring(a, b).trim();
  }

  static String _shorten(String s, [int max = 140]) =>
      s.length <= max ? s : '${s.substring(0, max)}…';

  /// 본의 + 문맥 해설 생성 (4개 언어 동시)
  static DictAnalysis analyze(String selected, String sentence) {
    var word = selected.trim().replaceAll(RegExp(r'^[^A-Za-z]+|[^A-Za-z]+$'), '');
    if (word.isEmpty) word = selected.trim();
    final entry = lookup(word);
    final s = _shorten(sentence.isEmpty ? word : sentence);

    final defs = entry != null
        ? entry.defs
        : <String, String>{
            'en': 'Not in the core lexicon — shown as a phrase in context.',
            'ko': '핵심 어휘 사전에 없는 표현입니다. 문맥 해설을 참고하세요.',
            'zh': '核心词库暂未收录，请参考下方语境解析。',
            'ja': 'コア語彙辞典にない表現です。文脈解説をご覧ください。',
          };

    Map<String, String> nuances;
    if (entry != null && entry.nuance.isNotEmpty) {
      nuances = entry.nuance;
    } else if (entry != null) {
      nuances = {
        'en': 'In "$s", “${entry.word}” (${entry.en}) sharpens the mood of the scene and carries the sentence\'s key meaning.',
        'ko': '"$s" 문장에서 “${entry.word}”(${entry.ko})는 장면의 분위기를 또렷하게 하고 문장의 핵심 의미를 전달합니다.',
        'zh': '在“$s”这句话中，“${entry.word}”（${entry.zh}）让场景的氛围更鲜明，并承载了整句的核心含义。',
        'ja': '「$s」の中で “${entry.word}”（${entry.ja}）は、場面の雰囲気を際立たせ、文の核心的な意味を担っています。',
      };
    } else {
      nuances = {
        'en': 'In "$s", the expression “$word” works as part of the sentence\'s flow; read it together with the surrounding words to catch its tone.',
        'ko': '"$s" 문장에서 “$word”는 앞뒤 흐름과 함께 읽을 때 어조와 의미가 살아나는 표현입니다.',
        'zh': '在“$s”这句话中，“$word”需要结合上下文一起理解，才能体会它的语气与含义。',
        'ja': '「$s」の中で “$word” は、前後の流れと合わせて読むことで語調と意味が生きてくる表現です。',
      };
    }
    return DictAnalysis(
      word: word,
      entry: entry,
      defs: defs,
      nuances: nuances,
      sentence: sentence,
    );
  }
}
