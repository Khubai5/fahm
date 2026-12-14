import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/i18n/language.dart';
import '../core/i18n/strings.dart';
import 'providers.dart';
import 'router.dart';
import 'theme.dart';

class FahmApp extends ConsumerStatefulWidget {
  const FahmApp({super.key});
  @override
  ConsumerState<FahmApp> createState() => _FahmAppState();
}

class _FahmAppState extends ConsumerState<FahmApp> {
  late final GoRouter _router = buildRouter(ref.read(sessionProvider));

  @override
  void initState() {
    super.initState();
    // Apply the saved interface language once the profile loads.
    final session = ref.read(sessionProvider);
    session.addListener(() {
      final lang = session.profile?.uiLanguage;
      if (lang != null) {
        ref.read(languageProvider.notifier).set(UiLanguage.values.byName(lang));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    return MaterialApp.router(
      title: 'Fahm',
      theme: fahmTheme(),
      routerConfig: _router,
      locale: Locale(lang.name),
      supportedLocales: const [Locale('en'), Locale('ur')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
