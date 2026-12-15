import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/i18n/language.dart';
import '../../core/i18n/strings.dart';
import '../../core/widgets/placeholder_badge.dart';
import '../../core/widgets/t.dart';
import '../home/tracks_repository.dart';
import '../mascot/mascot_view.dart';
import 'path_model.dart';
import 'path_node_button.dart';
import 'path_repository.dart';
import 'winding_layout.dart';

/// My Path tab: a track switcher and the selected track's winding path.
class PathScreen extends ConsumerWidget {
  const PathScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackId = ref.watch(selectedTrackProvider);
    final tracks = ref.watch(tracksProvider).value ?? const [];
    final path = ref.watch(trackPathProvider(trackId));
    final color = FahmColors.trackAccents[trackId] ?? FahmColors.emerald;

    return Scaffold(
      appBar: AppBar(
        title: const T(S.navPath),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final t in tracks)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('track-${t.id}'),
                      label: T(t.name),
                      selected: t.id == trackId,
                      selectedColor:
                          (FahmColors.trackAccents[t.id] ?? FahmColors.emerald)
                              .withValues(alpha: 0.25),
                      onSelected: (_) =>
                          ref.read(selectedTrackProvider.notifier).select(t.id),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(trackPathProvider(trackId).future),
        child: path.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => ListView(
            children: const [
              SizedBox(height: 120),
              Center(child: T(S.genericError)),
            ],
          ),
          data: (p) => p.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(32),
                  children: const [
                    SizedBox(height: 80),
                    Center(child: PlaceholderBadge()),
                    SizedBox(height: 12),
                    T(S.pathComingSoon, textAlign: TextAlign.center),
                  ],
                )
              : WindingPathView(path: p, color: color),
        ),
      ),
    );
  }
}

class WindingPathView extends ConsumerWidget {
  const WindingPathView({super.key, required this.path, required this.color});
  final TrackPath path;
  final Color color;

  void _onTap(
    BuildContext context,
    WidgetRef ref,
    PathNode node,
    NodeState state,
  ) {
    final lang = ref.read(languageProvider);
    if (state == NodeState.locked) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(S.lockedHint.resolve(lang))));
      return;
    }
    if (node.kind != NodeKind.lesson) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              node.kind == NodeKind.chest
                  ? '${S.chest.resolve(lang)}: ${S.chestReady.resolve(lang)}'
                  : S.milestone.resolve(lang),
            ),
          ),
        );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => _LessonSheet(node: node, state: state, color: color),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mascot = ref.watch(sessionProvider).profile?.mascot;
    return LayoutBuilder(
      builder: (context, box) {
        final layout = WindingLayout(width: box.maxWidth);
        var globalIndex = 0;
        final sections = <Widget>[];
        for (final unit in path.units) {
          final nodes = [
            for (final n in path.nodes)
              if (n.unitId == unit.id) n,
          ];
          if (nodes.isEmpty) continue;
          final start = globalIndex;
          globalIndex += nodes.length;
          final points = [
            for (var i = 0; i < nodes.length; i++) layout.centre(start + i, i),
          ];
          final doneCount = nodes
              .takeWhile(
                (n) =>
                    path.states[n.id] != NodeState.current &&
                    path.states[n.id] != NodeState.locked,
              )
              .length;
          sections.add(_UnitBanner(title: unit.title, color: color));
          sections.add(
            SizedBox(
              height: layout.height(nodes.length),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: PathCurvePainter(
                        points: points,
                        doneCount: doneCount,
                        color: color,
                      ),
                    ),
                  ),
                  for (var i = 0; i < nodes.length; i++) ...[
                    Positioned(
                      left: points[i].dx - 42,
                      top: points[i].dy - 42,
                      width: 84,
                      height: 84,
                      child: Center(
                        child: PathNodeButton(
                          key: Key('node-${nodes[i].id}'),
                          node: nodes[i],
                          state: path.states[nodes[i].id]!,
                          color: color,
                          onTap: () => _onTap(
                            context,
                            ref,
                            nodes[i],
                            path.states[nodes[i].id]!,
                          ),
                        ),
                      ),
                    ),
                    // The user's mascot stands beside the current lesson.
                    if (mascot != null &&
                        path.states[nodes[i].id] == NodeState.current)
                      Positioned(
                        left: points[i].dx < layout.width / 2
                            ? points[i].dx + 56
                            : points[i].dx - 56 - 64,
                        top: points[i].dy - 48,
                        child: MascotView(
                          mascot: mascot,
                          size: 64,
                          showBadge: false,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 48),
          children: sections,
        );
      },
    );
  }
}

class _UnitBanner extends StatelessWidget {
  const _UnitBanner({required this.title, required this.color});
  final Tr title;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
    ),
    child: T(
      title,
      style: Theme.of(context).textTheme.titleMedium!
          .copyWith(color: Colors.white, fontWeight: FontWeight.w700),
    ),
  );
}

class _LessonSheet extends StatelessWidget {
  const _LessonSheet({
    required this.node,
    required this.state,
    required this.color,
  });
  final PathNode node;
  final NodeState state;
  final Color color;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          T(
            node.lessonTitle ?? S.navPath,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          if (!node.contentReady) ...[
            const PlaceholderBadge(),
            const SizedBox(height: 8),
            const T(S.lessonComingSoon, textAlign: TextAlign.center),
            const SizedBox(height: 16),
          ],
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color),
            onPressed: node.contentReady && node.lessonId != null
                ? () {
                    Navigator.pop(context);
                    context.go('/lesson/${node.lessonId}');
                  }
                : null,
            child: T(state == NodeState.done ? S.review : S.start),
          ),
        ],
      ),
    ),
  );
}
