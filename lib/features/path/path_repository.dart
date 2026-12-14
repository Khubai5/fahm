import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/i18n/strings.dart';
import 'path_model.dart';

/// Track shown on the My Path tab. Defaults to Track 1.
class SelectedTrack extends Notifier<int> {
  @override
  int build() => 1;
  void select(int trackId) => state = trackId;
}

final selectedTrackProvider = NotifierProvider<SelectedTrack, int>(
  SelectedTrack.new,
);

final trackPathProvider = FutureProvider.family<TrackPath, int>((
  ref,
  trackId,
) async {
  final client = ref.watch(supabaseProvider);
  final curriculum = client.schema('curriculum');

  final unitRows = await curriculum
      .from('units')
      .select('id, title_en, title_ur, title_ur_roman')
      .eq('track_id', trackId)
      .order('sort_order');
  final nodeRows = await curriculum
      .from('path_nodes')
      .select(
        'id, unit_id, kind, lesson_id, '
        'lessons(title_en, title_ur, title_ur_roman, content_ready)',
      )
      .eq('track_id', trackId)
      .order('sort_order');
  final progressRows = await client
      .schema('app')
      .from('lesson_progress')
      .select('lesson_id');

  final units = [
    for (final r in unitRows)
      PathUnit(
        id: r['id'] as String,
        title: Tr(
          r['title_en'] as String,
          r['title_ur'] as String,
          r['title_ur_roman'] as String,
        ),
      ),
  ];
  final nodes = [for (final r in nodeRows) _node(r)];
  final done = {for (final r in progressRows) r['lesson_id'] as String};
  return TrackPath(
    units: units,
    nodes: nodes,
    states: computeNodeStates(nodes, done),
  );
});

PathNode _node(Map<String, dynamic> r) {
  final lesson = r['lessons'] as Map<String, dynamic>?;
  return PathNode(
    id: r['id'] as String,
    unitId: r['unit_id'] as String,
    kind: NodeKind.values.byName(r['kind'] as String),
    lessonId: r['lesson_id'] as String?,
    lessonTitle: lesson == null
        ? null
        : Tr(
            lesson['title_en'] as String,
            lesson['title_ur'] as String,
            lesson['title_ur_roman'] as String,
          ),
    contentReady: lesson?['content_ready'] as bool? ?? false,
  );
}
