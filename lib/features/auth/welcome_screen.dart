import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/config.dart';
import '../../core/i18n/language.dart';
import '../../core/i18n/strings.dart';
import '../../core/widgets/t.dart';

/// First screen. No guest access: the only ways forward are sign-up or log-in.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  Future<void> _oauth(
    BuildContext context,
    WidgetRef ref,
    OAuthProvider p,
  ) async {
    try {
      await ref
          .read(supabaseProvider)
          .auth
          .signInWithOAuth(
            p,
            redirectTo: AppConfig.authRedirect,
            authScreenLaunchMode: LaunchMode.externalApplication,
          );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(ref.tr(S.genericError))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: SegmentedButton<UiLanguage>(
                  segments: const [
                    ButtonSegment(value: UiLanguage.en, label: Text('English')),
                    ButtonSegment(
                      value: UiLanguage.ur,
                      label: Text('اردو (Urdu)'),
                    ),
                  ],
                  selected: {lang},
                  onSelectionChanged: (s) =>
                      ref.read(languageProvider.notifier).set(s.first),
                ),
              ),
              const Spacer(),
              Text(
                'فَهْم',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 64,
                  color: FahmColors.emerald,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Fahm',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              T(
                S.tagline,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              FilledButton(
                key: const Key('signup'),
                onPressed: () => context.go('/welcome/signup'),
                child: const T(S.signUp),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('login'),
                onPressed: () => context.go('/welcome/login'),
                child: const T(S.logIn),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _oauth(context, ref, OAuthProvider.google),
                icon: const Icon(Icons.g_mobiledata),
                label: const T(S.continueGoogle),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _oauth(context, ref, OAuthProvider.apple),
                icon: const Icon(Icons.apple),
                label: const T(S.continueApple),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
