import 'package:material_ui/material_ui.dart';

/// Fahm palette: emerald, ivory and white, with track accent colours.
/// Values are a first pass for Stage 2 design review.
class FahmColors {
  static const emerald = Color(0xFF0F7B5F);
  static const emeraldDark = Color(0xFF0A5A45);
  static const ivory = Color(0xFFFBF7EE);
  static const gold = Color(0xFFC9A227);
  static const white = Color(0xFFFFFFFF);

  static const trackAccents = <int, Color>{
    1: Color(0xFF0F7B5F), // Qur'an word by word
    2: Color(0xFF3B6FB6), // Memorisation
    3: Color(0xFF7A4FB5), // Grammar
    4: Color(0xFFC9772B), // Reading
    5: Color(0xFF2E8FA3), // Namaz
    6: Color(0xFFB5475A), // Azkar
  };
}

ThemeData fahmTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: FahmColors.emerald,
    primary: FahmColors.emerald,
    surface: FahmColors.ivory,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: FahmColors.ivory,
    useMaterial3: true,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: FahmColors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
