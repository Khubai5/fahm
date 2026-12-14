import 'package:fahm/core/i18n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every Urdu interface string has a Roman Urdu twin', () {
    for (final t in S.all) {
      expect(t.en.trim(), isNotEmpty);
      expect(t.ur.trim(), isNotEmpty, reason: 'missing Urdu for "${t.en}"');
      expect(
        t.urRoman.trim(),
        isNotEmpty,
        reason: 'missing Roman Urdu for "${t.ur}"',
      );
    }
  });

  test('Urdu is shown with Roman Urdu in brackets', () {
    expect(withRoman('نماز', 'Namaz'), 'نماز (Namaz)');
    expect(S.navFriends.resolve(UiLanguage.ur), 'دوست (Dost)');
    expect(S.navFriends.resolve(UiLanguage.en), 'Friends');
  });
}
