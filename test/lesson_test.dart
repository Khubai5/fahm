import 'dart:io';
import 'dart:math';

import 'dart:async';

import 'package:fahm/features/lesson/audio.dart';
import 'package:fahm/features/lesson/exercises.dart';
import 'package:fahm/features/lesson/lesson_models.dart';
import 'package:fahm/features/lesson/lesson_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

LessonWord w(int p, String en, String ur, String roman) => LessonWord(
  id: 's114a1w$p',
  position: p,
  arabic: 'ع$p',
  transliteration: 't$p',
  english: en,
  urdu: ur,
  urduRoman: roman,
  wordClass: 'N',
  features: '',
);

final words = [
  w(1, 'Say,', 'کہو', 'kaho'),
  w(2, '"I seek refuge', 'میں پناہ لیتا ہوں', 'main panah leta hoon'),
  w(3, 'in (the) Lord', 'رب کی', 'Rab ki'),
  w(4, '(of) mankind', 'انسانوں کے', 'insanon ke'),
];

/// The real, approved An-Naas meanings from the import CSVs.
List<LessonWord> anNaas() {
  List<List<String>> rows(String path) {
    final lines = File(path).readAsLinesSync().skip(1);
    final cell = RegExp(r'("(?:[^"]|"")*"|[^,]*)(?:,|$)');
    return [
      for (final l in lines.where((l) => l.trim().isNotEmpty))
        [
          for (final m in cell.allMatches(l).take(7))
            m.group(1)!.startsWith('"')
                ? m
                      .group(1)!
                      .substring(1, m.group(1)!.length - 1)
                      .replaceAll('""', '"')
                : m.group(1)!,
        ],
    ];
  }

  final en = rows('content/word_meanings/s114_en_corpus.csv');
  final ur = rows('content/word_meanings/s114_ur_hafiz_nazir_ahmad.csv');
  return [
    for (var i = 0; i < en.length; i++)
      LessonWord(
        id: 's114a${en[i][1]}w${en[i][2]}',
        ayah: int.parse(en[i][1]),
        position: int.parse(en[i][2]),
        arabic: en[i][3],
        transliteration: '',
        english: en[i][5],
        urdu: ur[i][5],
        urduRoman: ur[i][6],
        wordClass: 'N',
        features: '',
      ),
  ];
}

class FakePlayback implements AudioPlayback {
  final played = <String>[];
  final _now = StreamController<String?>.broadcast();
  @override
  Stream<String?> get nowPlaying => _now.stream;
  @override
  Future<void> play(String url) async {
    played.add(url);
    _now.add(url);
  }

  @override
  Future<void> stop() async => _now.add(null);
  @override
  Future<void> dispose() => _now.close();
}

Map<String, dynamic> audioJson({int ayah1Words = 4}) => {
  'surah': 114,
  'recitation': {'id': 7, 'name': 'Test Reciter (Murattal)'},
  'ayahs': [
    {
      'ayah': 1,
      'verse_key': '114:1',
      'url': 'https://verses.quran.foundation/R/114001.mp3',
      'words': [
        for (var p = ayah1Words; p >= 1; p--)
          {
            'position': p,
            'url': 'https://audio.qurancdn.com/wbw/114_001_00$p.mp3',
          },
      ],
    },
  ],
};

void main() {
  test('displayGloss trims Corpus punctuation for display only', () {
    expect(displayGloss('Say,'), 'Say');
    expect(displayGloss('"I seek refuge'), 'I seek refuge');
    expect(displayGloss('in (the) Lord'), 'in (the) Lord');
  });

  test('parseLessonId reads surah and ayah', () {
    expect(parseLessonId('t1-s114-a1'), (surah: 114, ayah: 1));
    expect(parseLessonId('nonsense'), isNull);
  });

  test('exercises are well formed for many seeds', () {
    for (var seed = 0; seed < 200; seed++) {
      final ex = buildExercises(words, random: Random(seed));
      expect(ex.whereType<ChoiceExercise>().length, 6);
      expect(ex.whereType<MatchExercise>().length, 1);
      for (final c in ex.whereType<ChoiceExercise>()) {
        expect(c.options.toSet().length, c.options.length);
        final expected = c.urdu
            ? urduDisplay(c.word)
            : displayGloss(c.word.english);
        expect(c.options[c.answer], expected);
        if (c.urdu) {
          for (final o in c.options) {
            expect(o, matches(RegExp(r'\(.+\)$')), reason: 'Roman Urdu');
          }
        }
      }
      final a = ex.whereType<ArrangeExercise>().single;
      expect(
        a.shuffled.map((x) => x.id).toList(),
        isNot(words.map((x) => x.id).toList()),
      );
    }
  });

  test('every An-Naas Ayah gets full questions, even two-word Ayahs', () {
    final surah = anNaas();
    expect(surah.length, 20);
    for (var ayah = 1; ayah <= 6; ayah++) {
      final words = [
        for (final w in surah)
          if (w.ayah == ayah) w,
      ];
      final review = [
        for (final w in surah)
          if (w.ayah < ayah) w,
      ];
      for (var seed = 0; seed < 100; seed++) {
        final ex = buildExercises(
          words,
          pool: surah,
          review: review,
          random: Random(seed),
        );
        for (final c in ex.whereType<ChoiceExercise>()) {
          expect(c.options.length, 4, reason: 'ayah $ayah');
          expect(c.options.toSet().length, 4);
          expect(
            c.options[c.answer],
            c.urdu ? urduDisplay(c.word) : displayGloss(c.word.english),
          );
        }
        final m = ex.whereType<MatchExercise>().single;
        expect(
          m.words.length,
          greaterThanOrEqualTo(min(4, words.length + review.length)),
        );
        expect(m.words.map((w) => w.arabic).toSet().length, m.words.length);
        expect(
          m.words.map((w) => displayGloss(w.english)).toSet().length,
          m.words.length,
        );
        for (final w in m.words) {
          expect(w.ayah, lessThanOrEqualTo(ayah), reason: 'no unseen words');
        }
        final a = ex.whereType<ArrangeExercise>().single;
        expect(a.correct, words);
        expect(
          a.shuffled.map((x) => x.id).toList(),
          isNot(words.map((x) => x.id).toList()),
        );
      }
    }
  });

  testWidgets('lesson shows the Ayah, then word cards with Roman Urdu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [audioPlaybackProvider.overrideWithValue(FakePlayback())],
        child: MaterialApp(
          home: LessonFlow(
            random: Random(1),
            content: LessonContent(
              lessonId: 't1-s114-a1',
              surah: 114,
              ayah: 1,
              ayahText: 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ',
              words: words,
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('ayah-text')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-next')));
    await tester.pumpAndSettle();
    expect(find.text('Say,'), findsOneWidget);
    expect(find.textContaining('kaho'), findsOneWidget);
  });

  test('word clips are used only when the word split matches Fahm', () {
    final a = SurahAudio.fromJson(audioJson());
    expect(a.reciter, 'Test Reciter (Murattal)');
    expect(a.ayahUrls[1], endsWith('114001.mp3'));
    expect(a.wordUrl(1, 2, 4), endsWith('114_001_002.mp3'));
    expect(a.wordUrl(1, 2, 5), isNull, reason: 'different word count');
    expect(a.wordUrl(2, 1, 2), isNull, reason: 'no audio for that Ayah');
  });

  testWidgets('Ayah and word audio play from the streamed URLs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    final player = FakePlayback();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioPlaybackProvider.overrideWithValue(player),
          surahAudioProvider.overrideWith(
            (ref, surah) async => SurahAudio.fromJson(audioJson()),
          ),
        ],
        child: MaterialApp(
          home: LessonFlow(
            random: Random(1),
            content: LessonContent(
              lessonId: 't1-s114-a1',
              surah: 114,
              ayah: 1,
              ayahText: 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ',
              words: words,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Test Reciter'), findsOneWidget);
    await tester.tap(find.text('Listen to the Ayah'));
    await tester.pumpAndSettle();
    expect(player.played.last, endsWith('114001.mp3'));
    await tester.tap(find.byKey(const Key('lesson-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listen'));
    await tester.pumpAndSettle();
    expect(player.played.last, endsWith('114_001_001.mp3'));
  });

  testWidgets('without audio the buttons say so and stay disabled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioPlaybackProvider.overrideWithValue(FakePlayback()),
          surahAudioProvider.overrideWith(
            (ref, surah) async => throw Exception('offline'),
          ),
        ],
        child: MaterialApp(
          home: LessonFlow(
            content: LessonContent(
              lessonId: 't1-s114-a1',
              surah: 114,
              ayah: 1,
              ayahText: 'قُلْ',
              words: words,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.ancestor(
      of: find.text('Audio unavailable right now'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    expect(button, findsOneWidget);
    expect(tester.widget<ButtonStyleButton>(button).onPressed, isNull);
  });
}
