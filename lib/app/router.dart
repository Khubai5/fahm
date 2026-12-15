import 'package:go_router/go_router.dart';

import '../features/auth/email_auth_screen.dart';
import '../features/auth/session.dart';
import '../features/auth/welcome_screen.dart';
import '../features/common/status_screens.dart';
import '../features/home/shell.dart';
import '../features/lesson/lesson_screen.dart';
import '../features/onboarding/onboarding_screen.dart';

/// Registration is mandatory: there is no route into the app without a
/// signed-in user who has finished onboarding.
GoRouter buildRouter(AppSession session) => GoRouter(
  initialLocation: '/loading',
  refreshListenable: session,
  redirect: (context, state) {
    final loc = state.matchedLocation;
    switch (session.status) {
      case SessionStatus.loading:
        return '/loading';
      case SessionStatus.error:
        return '/error';
      case SessionStatus.signedOut:
        return loc.startsWith('/welcome') ? null : '/welcome';
      case SessionStatus.needsProfile:
        return loc == '/onboarding' ? null : '/onboarding';
      case SessionStatus.ready:
        return loc.startsWith('/app') || loc.startsWith('/lesson')
            ? null
            : '/app/home';
    }
  },
  routes: [
    GoRoute(path: '/loading', builder: (_, _) => const LoadingScreen()),
    GoRoute(path: '/error', builder: (_, _) => const ErrorScreen()),
    GoRoute(
      path: '/welcome',
      builder: (_, _) => const WelcomeScreen(),
      routes: [
        GoRoute(
          path: 'signup',
          builder: (_, _) => const EmailAuthScreen(mode: AuthMode.signUp),
        ),
        GoRoute(
          path: 'login',
          builder: (_, _) => const EmailAuthScreen(mode: AuthMode.logIn),
        ),
      ],
    ),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
    appShellRoute,
    GoRoute(
      path: '/lesson/:id',
      builder: (_, state) =>
          LessonScreen(lessonId: state.pathParameters['id']!),
    ),
  ],
);
