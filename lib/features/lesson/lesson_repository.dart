import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import 'lesson_models.dart';

final lessonContentProvider =
    FutureProvider.family<
      LessonContent,
      ({String lessonId, int surah, int ayah})
    >((ref, key) async {
      final canon = ref.watch(supabaseProvider).schema('canon');
      final ayah = await canon
          .from('ayahs')
          .select('text_arabic')
          .eq('surah_number', key.surah)
          .eq('ayah_number', key.ayah)
          .single();
      final rows = await canon
          .from('words')
          .select(
            'id, ayah_number, position, text_arabic, '
            'word_meanings(language, meaning, meaning_ur_roman), '
            'word_grammar(word_class, features), '
            'word_pronunciations(transliteration)',
          )
          .eq('surah_number', key.surah)
          .order('ayah_number')
          .order('position');
      // Only approved words are readable, so the whole Surah's list is safe
      // to use for wrong options and review.
      final all = [for (final r in rows) LessonWord.fromRow(r)];
      return LessonContent(
        lessonId: key.lessonId,
        surah: key.surah,
        ayah: key.ayah,
        ayahText: ayah['text_arabic'] as String,
        words: [
          for (final w in all)
            if (w.ayah == key.ayah) w,
        ],
        surahWords: all,
      );
    });

class LessonService {
  LessonService(this.ref);
  final Ref ref;

  Future<CompletionResult> complete({
    required String lessonId,
    required int score,
    required List<String> wrongWordIds,
    required String requestId,
  }) async {
    final res = await ref
        .read(supabaseProvider)
        .schema('app')
        .rpc(
          'complete_lesson',
          params: {
            'p_lesson': lessonId,
            'p_score': score,
            'p_wrong_words': wrongWordIds,
            'p_request': requestId,
          },
        );
    return CompletionResult.fromJson(Map<String, dynamic>.from(res as Map));
  }
}

final lessonServiceProvider = Provider((ref) => LessonService(ref));

class MyStats {
  const MyStats({
    required this.streakDays,
    required this.totalXp,
    required this.todayXp,
  });
  final int streakDays;
  final int totalXp;
  final int todayXp;
}

final myStatsProvider = FutureProvider<MyStats>((ref) async {
  final res = await ref.watch(supabaseProvider).schema('app').rpc('my_stats');
  final j = Map<String, dynamic>.from(res as Map);
  return MyStats(
    streakDays: j['streak_days'] as int,
    totalXp: j['total_xp'] as int,
    todayXp: j['today_xp'] as int,
  );
});
