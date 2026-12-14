import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/i18n/strings.dart';
import '../../core/widgets/placeholder_badge.dart';
import '../../core/widgets/t.dart';

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class ErrorScreen extends ConsumerWidget {
  const ErrorScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const T(S.genericError, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.read(sessionProvider).refresh(),
                child: const Text('Retry'),
              ),
            ]),
          ),
        ),
      );
}

/// Shown instead of the app when SUPABASE_URL / SUPABASE_ANON_KEY were not
/// passed at build time. No credentials are bundled in the code.
class MissingConfigApp extends StatelessWidget {
  const MissingConfigApp({super.key});
  @override
  Widget build(BuildContext context) => const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Fahm is not configured.\n\nRun with --dart-define=SUPABASE_URL=... '
                'and --dart-define=SUPABASE_PUBLISHABLE_KEY=... (see README).',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
}

/// A clearly labelled stand-in for a screen planned in a later milestone.
class NotBuiltYet extends StatelessWidget {
  const NotBuiltYet({super.key, required this.title});
  final Tr title;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            T(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            const PlaceholderBadge(),
            const SizedBox(height: 12),
            const T(S.notBuiltYet, textAlign: TextAlign.center),
          ]),
        ),
      );
}
