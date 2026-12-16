import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/i18n/strings.dart';
import '../../core/widgets/placeholder_badge.dart';
import '../../core/widgets/t.dart';
import '../mascot/mascot_view.dart';
import '../path/path_repository.dart';
import '../lesson/lesson_repository.dart';
import 'tracks_repository.dart';

/// Main dashboard. Profile, mascot, streak, XP, tracks and Continue learning
/// are live. The social sections are labelled placeholders until their
/// stages (8 and 9).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(sessionProvider).profile!;
    final tracks = ref.watch(tracksProvider);
    final stats = ref.watch(myStatsProvider).value;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Text(
                  'فَهْم',
                  style: text.headlineMedium!.copyWith(
                    color: FahmColors.emerald,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Text('Fahm', style: text.titleLarge),
                const Spacer(),
                CircleAvatar(
                  backgroundColor: FahmColors.emerald,
                  child: Text(
                    profile.displayName.characters.first.toUpperCase(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    MascotView(
                      mascot: profile.mascot,
                      size: 96,
                      showBadge: false,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          T(S.assalamuAlaikum, style: text.titleMedium),
                          Text(profile.displayName, style: text.headlineSmall),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              _Stat(
                                icon: Icons.local_fire_department,
                                color: Colors.deepOrange,
                                value: '${stats?.streakDays ?? 0}',
                                label: S.streak,
                              ),
                              _Stat(
                                icon: Icons.bolt,
                                color: FahmColors.gold,
                                value: '${stats?.totalXp ?? 0}',
                                label: null,
                              ),
                              _Stat(
                                icon: Icons.flag,
                                color: FahmColors.emerald,
                                value:
                                    '${stats?.todayXp ?? 0}/${profile.dailyGoalXp}',
                                label: S.dailyGoal,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('continue'),
              onPressed: () {
                ref.read(selectedTrackProvider.notifier).select(1);
                context.go('/app/path');
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const T(S.continueLearning),
            ),
            const SizedBox(height: 24),
            T(S.tracks, style: text.titleLarge),
            const SizedBox(height: 8),
            tracks.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const T(S.genericError),
              data: (list) => GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.5,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final t in list)
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        ref.read(selectedTrackProvider.notifier).select(t.id);
                        context.go('/app/path');
                      },
                      child: Card(
                        color:
                            (FahmColors.trackAccents[t.id] ??
                                    FahmColors.emerald)
                                .withValues(alpha: 0.12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Align(
                            alignment: AlignmentDirectional.bottomStart,
                            child: T(t.name, style: text.titleSmall),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            for (final section in const [
              S.friendsActivity,
              S.weeklyLeague,
              S.challenges,
              S.achievements,
            ]) ...[
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  title: T(section),
                  subtitle: const T(S.notBuiltYet),
                  trailing: const PlaceholderBadge(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final Color color;
  final String value;
  final Tr? label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: 4),
      Text(
        label == null ? '$value XP' : value,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ],
  );
}
