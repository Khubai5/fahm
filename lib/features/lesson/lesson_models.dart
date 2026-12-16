/// One Arabic word of an Ayah with its approved, sourced content.
class LessonWord {
  const LessonWord({
    required this.id,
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
  });

  final String lessonId;
  final int surah;
  final int ayah;
  final String ayahText;
  final List<LessonWord> words;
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
