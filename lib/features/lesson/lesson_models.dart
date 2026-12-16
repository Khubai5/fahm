/// One Arabic word of an Ayah with its approved, sourced content.
class LessonWord {
  const LessonWord({
    required this.id,
    this.ayah = 0,
    required this.position,
    required this.arabic,
    required this.transliteration,
    required this.english,
    required this.urdu,
    required this.urduRoman,
    required this.wordClass,
    required this.features,
  });

  final String id;
  final int ayah;
  final int position;
  final String arabic;
  final String transliteration;
  final String english;
  final String urdu;
  final String urduRoman;
  final String wordClass;
  final String features;

  factory LessonWord.fromRow(Map<String, dynamic> r) {
    final meanings = (r['word_meanings'] as List).cast<Map<String, dynamic>>();
    Map<String, dynamic> lang(String l) =>
        meanings.firstWhere((m) => m['language'] == l);
    final grammar = r['word_grammar'] as Map<String, dynamic>;
    final pron = r['word_pronunciations'] as Map<String, dynamic>;
    return LessonWord(
      id: r['id'] as String,
      ayah: (r['ayah_number'] as int?) ?? 0,
      position: r['position'] as int,
      arabic: r['text_arabic'] as String,
      transliteration: pron['transliteration'] as String,
      english: lang('en')['meaning'] as String,
      urdu: lang('ur')['meaning'] as String,
      urduRoman: lang('ur')['meaning_ur_roman'] as String,
      wordClass: grammar['word_class'] as String,
      features: (grammar['features'] as String?) ?? '',
    );
  }
}

class LessonContent {
  const LessonContent({
    required this.lessonId,
    required this.surah,
    required this.ayah,
    required this.ayahText,
    required this.words,
    this.surahWords = const [],
  });

  final String lessonId;
  final int surah;
  final int ayah;
  final String ayahText;

  /// The words of this lesson's Ayah, in order.
  final List<LessonWord> words;

  /// Every approved word of the Surah: wrong options come from here, and
  /// words of earlier Ayahs come back for review in short lessons.
  final List<LessonWord> surahWords;

  List<LessonWord> get pool => surahWords.isEmpty ? words : surahWords;
  List<LessonWord> get reviewWords => [
    for (final w in surahWords)
      if (w.ayah < ayah) w,
  ];
}

class CompletionResult {
  const CompletionResult({
    required this.xpAwarded,
    required this.streakDays,
    required this.streakIncreased,
  });
  final int xpAwarded;
  final int streakDays;
  final bool streakIncreased;

  factory CompletionResult.fromJson(Map<String, dynamic> j) => CompletionResult(
    xpAwarded: j['xp_awarded'] as int,
    streakDays: j['streak_days'] as int,
    streakIncreased: j['streak_increased'] as bool,
  );
}

/// Corpus glosses keep their punctuation ("Say," / "\"I seek refuge"); the
/// stored text stays verbatim and only the display trims it.
String displayGloss(String s) => s
    .replaceAll(RegExp(r'^["“]+'), '')
    .replaceAll(RegExp(r'[,.;]+$'), '')
    .trim();
