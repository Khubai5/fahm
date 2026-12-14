import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/i18n/strings.dart';
import '../../core/widgets/t.dart';
import '../mascot/mascot_view.dart';
import '../onboarding/profile.dart';

/// Profile: shows the user and lets them change mascot. Wardrobe of unlocked
/// looks, achievements, privacy and settings arrive in later milestones.
class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final p = session.profile!;
    return Scaffold(
      appBar: AppBar(title: const T(S.navProfile)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: MascotView(mascot: p.mascot)),
          const SizedBox(height: 12),
          Center(
            child: Text(
              p.displayName,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          Center(child: Text('@${p.username}')),
          const SizedBox(height: 24),
          T(S.chooseMascot, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<Mascot>(
            segments: [
              ButtonSegment(value: Mascot.boy, label: T(S.boy)),
              ButtonSegment(value: Mascot.girl, label: T(S.girl)),
            ],
            selected: {p.mascot},
            onSelectionChanged: (s) async {
              await session.profiles.setMascot(s.first);
              await session.refresh();
            },
          ),
          const SizedBox(height: 32),
          OutlinedButton(onPressed: session.signOut, child: const T(S.signOut)),
        ],
      ),
    );
  }
}
