import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'path_model.dart';

/// Circular path node. Done: filled with a tick. Current: highlighted with a
/// ring. Locked: grey with a lock. Chests and milestones have their own icons.
class PathNodeButton extends StatelessWidget {
  const PathNodeButton({
    super.key,
    required this.node,
    required this.state,
    required this.color,
    required this.onTap,
    this.size = 72,
  });

  final PathNode node;
  final NodeState state;
  final Color color;
  final VoidCallback onTap;
  final double size;

  static const _grey = Color(0xFFD9D4C7);

  @override
  Widget build(BuildContext context) {
    final reached = state != NodeState.locked;
    final IconData icon;
    final Color fill;
    switch (node.kind) {
      case NodeKind.lesson:
        icon = switch (state) {
          NodeState.done => Icons.check_rounded,
          NodeState.current => Icons.play_arrow_rounded,
          _ => Icons.lock_rounded,
        };
        fill = reached ? color : _grey;
      case NodeKind.chest:
        icon = Icons.inventory_2_rounded;
        fill = reached ? FahmColors.gold : _grey;
      case NodeKind.milestone:
        icon = Icons.emoji_events_rounded;
        fill = reached ? FahmColors.gold : _grey;
    }
    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        boxShadow: [
          BoxShadow(
            color: Color.lerp(fill, Colors.black, 0.25)!,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.5),
    );
    return Semantics(
      button: true,
      label: '${node.kind.name} ${state.name}',
      child: GestureDetector(
        onTap: onTap,
        child: state == NodeState.current
            ? Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.withValues(alpha: 0.35),
                    width: 6,
                  ),
                ),
                child: circle,
              )
            : circle,
      ),
    );
  }
}
