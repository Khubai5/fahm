import 'package:fahm/features/auth/welcome_screen.dart';
import 'package:fahm/features/mascot/mascot_view.dart';
import 'package:fahm/features/onboarding/profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => ProviderScope(child: MaterialApp(home: child));

void main() {
  testWidgets('both placeholder mascots render and are labelled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const Row(
          children: [
            MascotView(mascot: Mascot.boy),
            MascotView(mascot: Mascot.girl),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Fahm boy mascot')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Fahm girl mascot')), findsOneWidget);
    expect(find.text('Placeholder'), findsNWidgets(2));
  });

  testWidgets(
    'welcome has no guest access and switches to Urdu with Roman Urdu',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(_wrap(const WelcomeScreen()));
      expect(find.text('Create account'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
      expect(
        find.textContaining(RegExp('guest', caseSensitive: false)),
        findsNothing,
      );

      await tester.tap(find.text('اردو (Urdu)'));
      await tester.pumpAndSettle();
      expect(find.text('اکاؤنٹ بنائیں (Account banayein)'), findsOneWidget);
    },
  );

  test('username rule matches the database check', () {
    expect(usernamePattern.hasMatch('amina_1'), isTrue);
    expect(usernamePattern.hasMatch('Amina'), isFalse);
    expect(usernamePattern.hasMatch('ab'), isFalse);
  });
}
