import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/i18n/language.dart';
import '../../core/i18n/strings.dart';
import '../../core/widgets/t.dart';
import '../mascot/mascot_view.dart';
import 'profile.dart';

/// Registration steps after sign-in: language, profile, mascot, level and goal.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _tz = TextEditingController();
  Mascot? _mascot;
  Level _level = Level.beginner;
  int _goal = 20;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    FlutterTimezone.getLocalTimezone()
        .then((tz) => _tz.text = tz.identifier)
        .catchError((_) => _tz.text = 'UTC');
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _tz.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    setState(() => _error = null);
    if (_step == 1) {
      final u = _username.text.trim();
      if (_name.text.trim().isEmpty ||
          !usernamePattern.hasMatch(u) ||
          _tz.text.trim().isEmpty) {
        setState(() => _error = ref.tr(S.usernameRule));
        return;
      }
      setState(() => _busy = true);
      final free = await ref
          .read(sessionProvider)
          .profiles
          .usernameAvailable(u)
          .catchError((_) => false);
      setState(() => _busy = false);
      if (!free) {
        setState(() => _error = ref.tr(S.usernameTaken));
        return;
      }
    }
    if (_step == 2 && _mascot == null) return;
    if (_step < 3) {
      setState(() => _step++);
    } else {
      await _finish();
    }
  }

  Future<void> _finish() async {
    final session = ref.read(sessionProvider);
    final uid = ref.read(supabaseProvider).auth.currentUser!.id;
    setState(() => _busy = true);
    try {
      await session.profiles.create(
        Profile(
          id: uid,
          username: _username.text.trim(),
          displayName: _name.text.trim(),
          timeZone: _tz.text.trim(),
          uiLanguage: ref.read(languageProvider).name,
          mascot: _mascot!,
          mascotLook: '${_mascot!.name}-base',
          level: _level,
          dailyGoalXp: _goal,
        ),
      );
      await session.refresh();
    } catch (_) {
      setState(() => _error = ref.tr(S.genericError));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _language() {
    final lang = ref.watch(languageProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        T(S.chooseLanguage, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 24),
        RadioGroup<UiLanguage>(
          groupValue: lang,
          onChanged: (v) => ref.read(languageProvider.notifier).set(v!),
          child: Column(
            children: [
              for (final l in UiLanguage.values)
                Card(
                  child: RadioListTile<UiLanguage>(
                    value: l,
                    title: T(l == UiLanguage.en ? S.english : S.urdu),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _profile() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      T(S.yourProfile, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 24),
      TextField(
        key: const Key('displayName'),
        controller: _name,
        maxLength: 40,
        decoration: InputDecoration(labelText: ref.tr(S.displayName)),
      ),
      const SizedBox(height: 12),
      TextField(
        key: const Key('username'),
        controller: _username,
        maxLength: 20,
        autocorrect: false,
        decoration: InputDecoration(
          labelText: ref.tr(S.username),
          helperText: ref.tr(S.usernameRule),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _tz,
        decoration: InputDecoration(labelText: ref.tr(S.timeZone)),
      ),
    ],
  );

  Widget _mascotStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      T(S.chooseMascot, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      T(S.mascotHint),
      const SizedBox(height: 24),
      Row(
        children: [
          for (final m in Mascot.values)
            Expanded(
              child: GestureDetector(
                key: Key('mascot-${m.name}'),
                onTap: () => setState(() => _mascot = m),
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      width: 3,
                      color: _mascot == m
                          ? Theme.of(context).colorScheme.primary
                          : Colors.transparent,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        MascotView(mascot: m, size: 120),
                        const SizedBox(height: 8),
                        T(m == Mascot.boy ? S.boy : S.girl),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
  );

  Widget _levelStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      T(S.yourLevel, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      RadioGroup<Level>(
        groupValue: _level,
        onChanged: (v) => setState(() => _level = v!),
        child: Column(
          children: [
            for (final l in Level.values)
              RadioListTile<Level>(
                value: l,
                title: T(switch (l) {
                  Level.beginner => S.beginner,
                  Level.intermediate => S.intermediate,
                  Level.advanced => S.advanced,
                }),
              ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      T(S.dailyGoal, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        children: [
          for (final g in dailyGoalOptions)
            ChoiceChip(
              label: Text('$g ${ref.tr(S.xpPerDay)}'),
              selected: _goal == g,
              onSelected: (_) => setState(() => _goal = g),
            ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final body = switch (_step) {
      0 => _language(),
      1 => _profile(),
      2 => _mascotStep(),
      _ => _levelStep(),
    };
    return Scaffold(
      appBar: AppBar(
        leading: _step == 0
            ? null
            : BackButton(onPressed: () => setState(() => _step--)),
        title: LinearProgressIndicator(value: (_step + 1) / 4),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            body,
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FilledButton(
            key: const Key('next'),
            onPressed: _busy || (_step == 2 && _mascot == null) ? null : _next,
            child: T(_step == 3 ? S.finish : S.next),
          ),
        ),
      ),
    );
  }
}
