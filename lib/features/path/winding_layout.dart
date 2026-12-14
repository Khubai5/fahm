import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Geometry of the winding path. Nodes swing left and right along a sine
/// curve so the path never runs in a straight vertical line.
class WindingLayout {
  const WindingLayout({required this.width, this.spacing = 104, this.top = 56});

  final double width;
  final double spacing;
  final double top;

  double get amplitude => math.min(width * 0.28, 120);

  /// Centre of the node at [index] (global index along the whole track,
  /// so the curve continues smoothly across units).
  Offset centre(int index, int localIndex) => Offset(
    width / 2 + amplitude * math.sin(index * math.pi / 3),
    top + localIndex * spacing,
  );

  double height(int count) => top + count * spacing;
}

/// Draws the curve that links the nodes of one unit. The part already
/// travelled is drawn in the track colour, the rest in grey.
class PathCurvePainter extends CustomPainter {
  PathCurvePainter({
    required this.points,
    required this.doneCount,
    required this.color,
  });

  final List<Offset> points;
  final int doneCount;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i], b = points[i + 1];
      final midY = (a.dy + b.dy) / 2;
      final seg = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);
      canvas.drawPath(
        seg,
        Paint()
          ..color = i < doneCount ? color : const Color(0xFFD9D4C7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(PathCurvePainter old) =>
      old.points != points || old.doneCount != doneCount || old.color != color;
}
