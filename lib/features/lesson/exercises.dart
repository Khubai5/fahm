import 'dart:math';

import 'lesson_models.dart';

sealed class Exercise {
  const Exercise();
}

/// Pick the meaning of one Arabic word. Distractors come from the other
/// words of the same Ayah, so every option is a real, sourced meaning.
class ChoiceExercise extends Exercise {
  const ChoiceExercise({
    required this.word,
    required this.options,
    required this.answer,
    required this.urdu,
  });
  final LessonWord word;
  final List<String> options; // display strings
  final int answer;
  final bool urdu;
}

class MatchExercise extends Exercise {
  const MatchExercise({required this.words, required this.shuffledMeanings});
  final List<LessonWord> words;
  final List<LessonWord> shuffledMeanings;
}

class ArrangeExercise extends Exercise {
  const ArrangeExercise({required this.correct, required this.shuffled});
  final List<LessonWord> correct;
  final List<LessonWord> shuffled;
}

String urduDisplay(LessonWord w) => '${w.urdu} (${w.urduRoman})';

List<T> _shuffled<T>(List<T> xs, Random rnd) => [...xs]..shuffle(rnd);

/// Builds the exercise set for one Ayah: an English choice for every word,
/// an Urdu choice for two words, a matching exercise and a word-order
/// exercise. Duplicate meanings (e.g. النَّاسِ repeated) never appear twice
/// among the options.
List<Exercise> buildExercises(List<LessonWord> words, {Random? random}) {
  final rnd = random ?? Random();
  final out = <Exercise>[];
  if (words.length < 2) return out;

  ChoiceExercise choice(LessonWord w, bool urdu) {
    String label(LessonWord x) =>
        urdu ? urduDisplay(x) : displayGloss(x.english);
    final correct = label(w);
    final others = {for (final x in words) label(x)}..remove(correct);
    final options = _shuffled([
      correct,
      ..._shuffled(others.toList(), rnd).take(3),
    ], rnd);
    return ChoiceExercise(
      word: w,
      options: options,
      answer: options.indexOf(correct),
      urdu: urdu,
    );
  }

  for (final w in words) {
    out.add(choice(w, false));
  }
  for (final w in _shuffled(words, rnd).take(2)) {
    out.add(choice(w, true));
  }
  out.add(MatchExercise(words: words, shuffledMeanings: _shuffled(words, rnd)));
  var shuffled = _shuffled(words, rnd);
  // Never present the Ayah already in order.
  for (var i = 0; i < 5 && _sameOrder(shuffled, words); i++) {
    shuffled = _shuffled(words, rnd);
  }
  if (_sameOrder(shuffled, words)) shuffled = words.reversed.toList();
  out.add(ArrangeExercise(correct: words, shuffled: shuffled));
  return out;
}

bool _sameOrder(List<LessonWord> a, List<LessonWord> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i].id != b[i].id) return false;
  }
  return true;
}
