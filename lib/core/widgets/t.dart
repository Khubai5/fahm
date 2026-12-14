import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n/language.dart';
import '../i18n/strings.dart';

/// Shows an interface string in the current language. In Urdu it always
/// shows the Roman Urdu in brackets, for example: نماز (Namaz).
class T extends ConsumerWidget {
  const T(this.tr, {super.key, this.style, this.textAlign});

  final Tr tr;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    return Text(tr.resolve(lang), style: style, textAlign: textAlign);
  }
}

/// Urdu content text (not an interface label) with its Roman Urdu twin.
class UrduWithRoman extends StatelessWidget {
  const UrduWithRoman({
    super.key,
    required this.urdu,
    required this.roman,
    this.style,
  });

  final String urdu;
  final String roman;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text(
    withRoman(urdu, roman),
    style: style,
    textDirection: TextDirection.rtl,
  );
}

extension TrContext on WidgetRef {
  String tr(Tr t) => t.resolve(watch(languageProvider));
}
