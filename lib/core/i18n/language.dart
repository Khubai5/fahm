import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'strings.dart';

/// Interface language chosen by the user. Defaults to English until the
/// profile is loaded or the user picks Urdu during onboarding.
class LanguageNotifier extends Notifier<UiLanguage> {
  @override
  UiLanguage build() => UiLanguage.en;

  void set(UiLanguage lang) => state = lang;
}

final languageProvider = NotifierProvider<LanguageNotifier, UiLanguage>(
  LanguageNotifier.new,
);
