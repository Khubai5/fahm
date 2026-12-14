import 'package:material_ui/material_ui.dart';

import '../../core/widgets/placeholder_badge.dart';
import '../onboarding/profile.dart';

/// PLACEHOLDER mascot art, drawn in code until the illustrator's approved
/// artwork arrives (see the mascot brief). It already follows the modesty
/// rules: no facial features, loose full-length clothing, the boy keeps his
/// white cap and beard, the girl keeps a full hijab and abaya.
class MascotView extends StatelessWidget {
  const MascotView({
    super.key,
    required this.mascot,
    this.size = 160,
    this.showBadge = true,
  });

  final Mascot mascot;
  final double size;
  final bool showBadge;

  @override
  Widget build(BuildContext context) => Semantics(
    label: mascot == Mascot.boy ? 'Fahm boy mascot' : 'Fahm girl mascot',
    child: Stack(
      alignment: Alignment.topRight,
      children: [
        CustomPaint(
          size: Size(size, size * 1.25),
          painter: mascot == Mascot.boy ? _BoyPainter() : _GirlPainter(),
        ),
        if (showBadge) const PlaceholderBadge(),
      ],
    ),
  );
}

const _skin = Color(0xFFE6C49F);
const _robe = Color(0xFFF3EBD8);
const _robeEdge = Color(0xFFD8CBAE);
const _cap = Color(0xFFFFFFFF);
const _beard = Color(0xFF4A3426);
const _hijab = Color(0xFF0F7B5F);
const _abaya = Color(0xFF1F3B4D);

Paint _fill(Color c) => Paint()..color = c;
Paint _stroke(Color c) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2;

class _BoyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height, cx = w / 2;
    // Loose, full-length robe.
    final robe = Path()
      ..moveTo(cx - w * 0.22, h * 0.42)
      ..quadraticBezierTo(cx - w * 0.40, h * 0.70, cx - w * 0.36, h * 0.98)
      ..lineTo(cx + w * 0.36, h * 0.98)
      ..quadraticBezierTo(cx + w * 0.40, h * 0.70, cx + w * 0.22, h * 0.42)
      ..close();
    canvas.drawPath(robe, _fill(_robe));
    canvas.drawPath(robe, _stroke(_robeEdge));
    // Head: smooth, no facial features.
    final head = Rect.fromCircle(
      center: Offset(cx, h * 0.27),
      radius: w * 0.17,
    );
    canvas.drawOval(head, _fill(_skin));
    // Beard: covers the lower part of the face.
    final beard = Path()
      ..moveTo(cx - w * 0.17, h * 0.27)
      ..quadraticBezierTo(cx - w * 0.15, h * 0.46, cx, h * 0.47)
      ..quadraticBezierTo(cx + w * 0.15, h * 0.46, cx + w * 0.17, h * 0.27)
      ..quadraticBezierTo(cx, h * 0.36, cx - w * 0.17, h * 0.27)
      ..close();
    canvas.drawPath(beard, _fill(_beard));
    // White cap (kufi) covering all hair.
    final cap = Path()
      ..addArc(
        Rect.fromCircle(center: Offset(cx, h * 0.25), radius: w * 0.18),
        3.14159,
        3.14159,
      )
      ..close();
    canvas.drawPath(cap, _fill(_cap));
    canvas.drawPath(cap, _stroke(_robeEdge));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GirlPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height, cx = w / 2;
    // Loose, opaque, full-length abaya.
    final abaya = Path()
      ..moveTo(cx - w * 0.24, h * 0.40)
      ..quadraticBezierTo(cx - w * 0.42, h * 0.70, cx - w * 0.38, h * 0.98)
      ..lineTo(cx + w * 0.38, h * 0.98)
      ..quadraticBezierTo(cx + w * 0.42, h * 0.70, cx + w * 0.24, h * 0.40)
      ..close();
    canvas.drawPath(abaya, _fill(_abaya));
    // Full hijab: covers hair, neck and chest.
    final hijab = Path()
      ..moveTo(cx, h * 0.06)
      ..cubicTo(
        cx - w * 0.30,
        h * 0.06,
        cx - w * 0.34,
        h * 0.40,
        cx - w * 0.30,
        h * 0.58,
      )
      ..quadraticBezierTo(cx, h * 0.66, cx + w * 0.30, h * 0.58)
      ..cubicTo(cx + w * 0.34, h * 0.40, cx + w * 0.30, h * 0.06, cx, h * 0.06)
      ..close();
    canvas.drawPath(hijab, _fill(_hijab));
    // Face opening: smooth oval, no facial features.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.27),
        width: w * 0.26,
        height: w * 0.30,
      ),
      _fill(_skin),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
