import '../../core/i18n/strings.dart';

enum NodeKind { lesson, chest, milestone }

enum NodeState { done, current, available, locked }

class PathUnit {
  const PathUnit({required this.id, required this.title});
  final String id;
  final Tr title;
}

class PathNode {
  const PathNode({
    required this.id,
    required this.unitId,
    required this.kind,
    this.lessonId,
    this.lessonTitle,
    this.contentReady = false,
  });
  final String id;
  final String unitId;
  final NodeKind kind;
  final String? lessonId;
  final Tr? lessonTitle;
  final bool contentReady;
}

class TrackPath {
  const TrackPath({
    required this.units,
    required this.nodes,
    required this.states,
  });
  final List<PathUnit> units;
  final List<PathNode> nodes; // in path order
  final Map<String, NodeState> states; // by node id

  bool get isEmpty => nodes.isEmpty;

  PathNode? get currentNode {
    for (final n in nodes) {
      if (states[n.id] == NodeState.current) return n;
    }
    return null;
  }
}

/// Works out each node's state from the lessons the user has completed.
///
/// Lessons: completed -> done; the first uncompleted lesson -> current;
/// everything after it -> locked. Chests and milestones are reached
/// (available) once every lesson before them is done, otherwise locked.
Map<String, NodeState> computeNodeStates(
  List<PathNode> nodes,
  Set<String> completedLessons,
) {
  final states = <String, NodeState>{};
  var currentFound = false;
  for (final n in nodes) {
    if (n.kind == NodeKind.lesson) {
      if (completedLessons.contains(n.lessonId)) {
        states[n.id] = currentFound ? NodeState.locked : NodeState.done;
      } else if (!currentFound) {
        states[n.id] = NodeState.current;
        currentFound = true;
      } else {
        states[n.id] = NodeState.locked;
      }
    } else {
      states[n.id] = currentFound ? NodeState.locked : NodeState.available;
    }
  }
  return states;
}
