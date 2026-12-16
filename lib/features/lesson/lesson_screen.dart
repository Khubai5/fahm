import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/i18n/strings.dart';
import '../../core/widgets/t.dart';
import '../mascot/mascot_view.dart';
import '../path/path_repository.dart';
import 'audio.dart';
import 'exercises.dart';
import 'lesson_models.dart';
import 'lesson_repository.dart';

const _arabicStyle = TextStyle(fontSize: 34, height: 1.8);

/// Parses lesson ids such as 't1-s114-a1'.
({int surah, int ayah})? parseLessonId(String id) {
  final m = RegExp(r'^t\d+-s(\d+)-a(\d+)$').firstMatch(id);
  if (m == null) return null;
  return (surah: int.parse(m.group(1)!), ayah: int.parse(m.group(2)!));
}

String _newRequestId() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

class LessonScreen extends ConsumerWidget {
  const LessonScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = parseLessonId(lessonId);
    if (ids == null) {
      return const Scaffold(body: Center(child: T(S.genericError)));
    }
    final content = ref.watch(
      lessonContentProvider((
        lessonId: lessonId,
        surah: ids.surah,
        ayah: ids.ayah,
      )),
    );
    return content.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: const Center(child: T(S.genericError)),
      ),
      data: (c) => c.words.isEmpty
          ? Scaffold(
              appBar: AppBar(),
              body: const Center(child: T(S.lessonComingSoon)),
            )
          : LessonFlow(content: c),
    );
  }
}

class LessonFlow extends ConsumerStatefulWidget {
  const LessonFlow({super.key, required this.content, this.random});
  final LessonContent content;
  final Random? random;
  @override
  ConsumerState<LessonFlow> createState() => _LessonFlowState();
}

class _LessonFlowState extends ConsumerState<LessonFlow> {
  late final List<Exercise> _exercises = buildExercises(
    widget.content.words,
    pool: widget.content.pool,
    review: widget.content.reviewWords,
    random: widget.random,
  );
  late final String _requestId = _newRequestId();
  int _step = 0;
  int _correct = 0;
  final _wrongWords = <String>{};
  CompletionResult? _result;
  bool _submitting = false;
  String? _error;

  int get _wordCount => widget.content.words.length;
  int get _totalSteps => 1 + _wordCount + _exercises.length;

  void _next() => setState(() => _step++);

  void _answered(bool ok, List<String> wordIds) {
    if (ok) {
      _correct++;
    } else {
      _wrongWords.addAll(wordIds);
    }
    if (_step + 1 >= _totalSteps) {
      _finish();
    } else {
      _next();
    }
  }

  Future<void> _finish() async {
    setState(() {
      _step = _totalSteps;
      _submitting = true;
      _error = null;
    });
    final score = (_correct * 100 / _exercises.length).round();
    try {
      final r = await ref
          .read(lessonServiceProvider)
          .complete(
            lessonId: widget.content.lessonId,
            score: score,
            wrongWordIds: _wrongWords.toList(),
            requestId: _requestId, // the same id on retry: never double-counted
          );
      ref.invalidate(myStatsProvider);
      ref.invalidate(trackPathProvider);
      setState(() => _result = r);
    } catch (_) {
      setState(() => _error = ref.tr(S.genericError));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.content;
    final audio = ref.watch(surahAudioProvider(c.surah));
    Widget body;
    if (_step == 0) {
      body = _Intro(content: c, audio: audio, onNext: _next);
    } else if (_step <= _wordCount) {
      final word = c.words[_step - 1];
      body = _WordCard(
        word: word,
        audioUrl: audio.value?.wordUrl(c.ayah, word.position, c.words.length),
        audioLoading: audio.isLoading,
        onNext: _next,
        key: ValueKey(_step),
      );
    } else if (_step < _totalSteps) {
      final e = _exercises[_step - 1 - _wordCount];
      body = switch (e) {
        ChoiceExercise() => _ChoiceView(
          e: e,
          onDone: _answered,
          key: ValueKey(_step),
        ),
        MatchExercise() => _MatchView(
          e: e,
          onDone: _answered,
          key: ValueKey(_step),
        ),
        ArrangeExercise() => _ArrangeView(
          e: e,
          onDone: _answered,
          key: ValueKey(_step),
        ),
      };
    } else {
      body = _Results(
        score: (_correct * 100 / _exercises.length).round(),
        result: _result,
        busy: _submitting,
        error: _error,
        onRetry: _finish,
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/app/path'),
        ),
        title: LinearProgressIndicator(
          value: min(_step, _totalSteps) / _totalSteps,
        ),
      ),
      body: SafeArea(
        child: Padding(padding: const EdgeInsets.all(20), child: body),
      ),
    );
  }
}

class _Intro extends ConsumerWidget {
  const _Intro({
    required this.content,
    required this.audio,
    required this.onNext,
  });
  final LessonContent content;
  final AsyncValue<SurahAudio> audio;
  final VoidCallback onNext;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      T(S.lessonIntro, style: Theme.of(context).textTheme.titleLarge),
      Text('${content.surah}:${content.ayah}'),
      const Spacer(),
      // Original Qur'anic text, shown exactly as stored.
      Text(
        content.ayahText,
        key: const Key('ayah-text'),
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: _arabicStyle.copyWith(fontSize: 40),
      ),
      const SizedBox(height: 12),
      T(
        S.arabicSource,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 16),
      Center(
        child: AudioButton(
          key: const Key('ayah-audio'),
          url: audio.value?.ayahUrls[content.ayah],
          loading: audio.isLoading,
          label: S.listenAyah,
        ),
      ),
      if (audio.value?.reciter case final String reciter) ...[
        const SizedBox(height: 4),
        Text(
          '${ref.tr(S.recitation)}: $reciter · Quran Foundation',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
      const Spacer(),
      FilledButton(
        key: const Key('lesson-next'),
        onPressed: onNext,
        child: const T(S.start),
      ),
    ],
  );
}

class _WordCard extends StatelessWidget {
  const _WordCard({
    super.key,
    required this.word,
    required this.audioUrl,
    required this.audioLoading,
    required this.onNext,
  });
  final LessonWord word;
  final String? audioUrl;
  final bool audioLoading;
  final VoidCallback onNext;

  Widget _row(BuildContext context, Tr label, Widget value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        T(label, style: Theme.of(context).textTheme.labelMedium),
        value,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: ListView(
          children: [
            Center(
              child: Text(
                word.arabic,
                textDirection: TextDirection.rtl,
                style: _arabicStyle.copyWith(fontSize: 56),
              ),
            ),
            Center(
              child: AudioButton(
                key: const Key('word-audio'),
                url: audioUrl,
                loading: audioLoading,
                label: S.listenWord,
              ),
            ),
            const SizedBox(height: 12),
            _row(
              context,
              S.pronunciation,
              Text(word.transliteration, style: const TextStyle(fontSize: 18)),
            ),
            _row(
              context,
              S.englishMeaning,
              Text(word.english, style: const TextStyle(fontSize: 18)),
            ),
            _row(
              context,
              S.urduMeaning,
              UrduWithRoman(
                urdu: word.urdu,
                roman: word.urduRoman,
                style: const TextStyle(fontSize: 18),
              ),
            ),
            _row(
              context,
              S.grammar,
              Text('${word.wordClass}: ${word.features}'),
            ),
            const SizedBox(height: 8),
            T(S.wordSources, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
      FilledButton(
        key: const Key('lesson-next'),
        onPressed: onNext,
        child: const T(S.continueBtn),
      ),
    ],
  );
}

typedef _Done = void Function(bool ok, List<String> wordIds);

class _Feedback extends StatelessWidget {
  const _Feedback({
    required this.ok,
    required this.answer,
    required this.onContinue,
  });
  final bool ok;
  final String answer;
  final VoidCallback onContinue;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: (ok ? FahmColors.emerald : Colors.red).withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        T(
          ok ? S.correct : S.notQuite,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        if (!ok) Text(answer),
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('lesson-next'),
          onPressed: onContinue,
          child: const T(S.continueBtn),
        ),
      ],
    ),
  );
}

class _ChoiceView extends StatefulWidget {
  const _ChoiceView({super.key, required this.e, required this.onDone});
  final ChoiceExercise e;
  final _Done onDone;
  @override
  State<_ChoiceView> createState() => _ChoiceViewState();
}

class _ChoiceViewState extends State<_ChoiceView> {
  int? _picked;
  bool _checked = false;
  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        T(
          e.urdu ? S.whatMeansUr : S.whatMeansEn,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            e.word.arabic,
            textDirection: TextDirection.rtl,
            style: _arabicStyle.copyWith(fontSize: 48),
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < e.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              key: Key('option-$i'),
              style: OutlinedButton.styleFrom(
                backgroundColor: _picked == i
                    ? FahmColors.emerald.withValues(alpha: 0.12)
                    : null,
              ),
              onPressed: _checked ? null : () => setState(() => _picked = i),
              child: Text(e.options[i], textAlign: TextAlign.center),
            ),
          ),
        const Spacer(),
        if (_checked)
          _Feedback(
            ok: _picked == e.answer,
            answer: e.options[e.answer],
            onContinue: () => widget.onDone(_picked == e.answer, [e.word.id]),
          )
        else
          FilledButton(
            key: const Key('check'),
            onPressed: _picked == null
                ? null
                : () => setState(() => _checked = true),
            child: const T(S.check),
          ),
      ],
    );
  }
}

class _MatchView extends StatefulWidget {
  const _MatchView({super.key, required this.e, required this.onDone});
  final MatchExercise e;
  final _Done onDone;
  @override
  State<_MatchView> createState() => _MatchViewState();
}

class _MatchViewState extends State<_MatchView> {
  String? _left;
  final _matched = <String>{};
  final _mistakes = <String>{};
  String? _flash;

  void _tapRight(LessonWord w) {
    if (_left == null) return;
    setState(() {
      if (w.id == _left ||
          displayGloss(w.english) ==
              displayGloss(
                widget.e.words.firstWhere((x) => x.id == _left).english,
              )) {
        _matched.add(_left!);
        _flash = null;
      } else {
        _mistakes.add(_left!);
        _flash = _left;
      }
      _left = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    final done = _matched.length == e.words.length;
    Widget tile(
      String text, {
      required bool on,
      required bool gone,
      VoidCallback? tap,
      Key? key,
      bool rtl = false,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: OutlinedButton(
        key: key,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: on
              ? FahmColors.emerald.withValues(alpha: 0.15)
              : null,
        ),
        onPressed: gone ? null : tap,
        child: Text(
          text,
          textDirection: rtl ? TextDirection.rtl : null,
          style: rtl ? const TextStyle(fontSize: 24) : null,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        T(S.matchPairs, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    for (final w in e.words)
                      tile(
                        w.arabic,
                        key: Key('match-left-${w.id}'),
                        rtl: true,
                        on: _left == w.id || _flash == w.id,
                        gone: _matched.contains(w.id),
                        tap: () => setState(() => _left = w.id),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ListView(
                  children: [
                    for (final w in e.shuffledMeanings)
                      tile(
                        displayGloss(w.english),
                        key: Key('match-right-${w.id}'),
                        on: false,
                        gone: _matched.contains(w.id),
                        tap: () => _tapRight(w),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        FilledButton(
          key: const Key('lesson-next'),
          onPressed: done
              ? () => widget.onDone(_mistakes.isEmpty, _mistakes.toList())
              : null,
          child: const T(S.continueBtn),
        ),
      ],
    );
  }
}

class _ArrangeView extends StatefulWidget {
  const _ArrangeView({super.key, required this.e, required this.onDone});
  final ArrangeExercise e;
  final _Done onDone;
  @override
  State<_ArrangeView> createState() => _ArrangeViewState();
}

class _ArrangeViewState extends State<_ArrangeView> {
  final _chosen = <LessonWord>[];
  bool _checked = false;

  bool get _ok {
    for (var i = 0; i < widget.e.correct.length; i++) {
      if (_chosen[i].arabic != widget.e.correct[i].arabic) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.e;
    final remaining = [
      for (final w in e.shuffled)
        if (!_chosen.contains(w)) w,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        T(S.arrangeWords, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black26),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in _chosen)
                  ActionChip(
                    label: Text(w.arabic, style: const TextStyle(fontSize: 24)),
                    onPressed: _checked
                        ? null
                        : () => setState(() => _chosen.remove(w)),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Directionality(
          textDirection: TextDirection.rtl,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in remaining)
                ActionChip(
                  key: Key('arrange-${w.id}'),
                  label: Text(w.arabic, style: const TextStyle(fontSize: 24)),
                  onPressed: _checked
                      ? null
                      : () => setState(() => _chosen.add(w)),
                ),
            ],
          ),
        ),
        const Spacer(),
        if (_checked)
          _Feedback(
            ok: _ok,
            answer: e.correct.map((w) => w.arabic).join(' '),
            onContinue: () => widget.onDone(
              _ok,
              _ok ? const [] : [for (final w in e.correct) w.id],
            ),
          )
        else
          FilledButton(
            key: const Key('check'),
            onPressed: remaining.isEmpty
                ? () => setState(() => _checked = true)
                : null,
            child: const T(S.check),
          ),
      ],
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({
    required this.score,
    required this.result,
    required this.busy,
    required this.error,
    required this.onRetry,
  });
  final int score;
  final CompletionResult? result;
  final bool busy;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mascot = ref.watch(sessionProvider).profile?.mascot;
    final text = Theme.of(context).textTheme;
    if (busy) return const Center(child: CircularProgressIndicator());
    if (error != null || result == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error ?? ''),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      );
    }
    final r = result!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        if (mascot != null)
          Center(child: MascotView(mascot: mascot, size: 140)),
        const SizedBox(height: 16),
        Center(child: T(S.lessonComplete, style: text.headlineSmall)),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Column(
              children: [
                T(S.score),
                Text('$score%', style: text.headlineMedium),
              ],
            ),
            const SizedBox(width: 32),
            Column(
              children: [
                T(S.xpEarned),
                Text(
                  '+${r.xpAwarded}',
                  key: const Key('xp-earned'),
                  style: text.headlineMedium,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (r.streakIncreased)
          Container(
            key: const Key('streak-celebration'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.deepOrange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.local_fire_department,
                  color: Colors.deepOrange,
                  size: 48,
                ),
                Text('${r.streakDays}', style: text.displaySmall),
                const T(S.streakUp),
              ],
            ),
          ),
        const Spacer(),
        FilledButton(
          key: const Key('lesson-done'),
          onPressed: () => context.go('/app/path'),
          child: const T(S.continueBtn),
        ),
      ],
    );
  }
}
