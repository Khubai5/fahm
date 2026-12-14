import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/strings.dart';
import '../../core/widgets/t.dart';
import '../common/status_screens.dart';
import '../path/path_screen.dart';
import 'home_screen.dart';
import 'profile_tab.dart';

const _tabs = <(String, Tr, IconData)>[
  ('home', S.navHome, Icons.home_rounded),
  ('path', S.navPath, Icons.route_rounded),
  ('progress', S.navProgress, Icons.insights_rounded),
  ('friends', S.navFriends, Icons.group_rounded),
  ('leagues', S.navLeagues, Icons.emoji_events_rounded),
  ('profile', S.navProfile, Icons.person_rounded),
];

/// Six-tab bottom navigation, as the spec requires (decision D13).
final appShellRoute = StatefulShellRoute.indexedStack(
  builder: (context, state, shell) => _Shell(shell: shell),
  branches: [
    StatefulShellBranch(
      routes: [
        GoRoute(path: '/app/home', builder: (_, _) => const HomeScreen()),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(path: '/app/path', builder: (_, _) => const PathScreen()),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: '/app/progress',
          builder: (_, _) =>
              const Scaffold(body: NotBuiltYet(title: S.navProgress)),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: '/app/friends',
          builder: (_, _) =>
              const Scaffold(body: NotBuiltYet(title: S.navFriends)),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: '/app/leagues',
          builder: (_, _) =>
              const Scaffold(body: NotBuiltYet(title: S.navLeagues)),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(path: '/app/profile', builder: (_, _) => const ProfileTab()),
      ],
    ),
  ],
);

class _Shell extends ConsumerWidget {
  const _Shell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: shell,
    bottomNavigationBar: NavigationBar(
      selectedIndex: shell.currentIndex,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (i) =>
          shell.goBranch(i, initialLocation: i == shell.currentIndex),
      destinations: [
        for (final (_, label, icon) in _tabs)
          NavigationDestination(
            icon: Icon(icon),
            // Urdu labels carry Roman Urdu too; length on small phones
            // is an open Stage 2 design item (plan, D13).
            label: ref.tr(label),
          ),
      ],
    ),
  );
}
