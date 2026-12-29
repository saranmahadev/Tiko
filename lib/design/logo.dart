import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The launcher icon, drawn in Flutter: the recipe of the Moment logo in
/// Tiko's greys. A tick takes the place of one of six dots on a pane of
/// glass over soft orbs. The same numbers are in tool/make_logo.py.
class Logo extends StatelessWidget {
  const Logo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Tiko logo',
    child: CustomPaint(size: Size.square(size), painter: const _Mark()),
  );
}

// The logo keeps its own colours in light and dark.
const _ink = Color(0xFF111111);
const _orbs = [
  (Offset(118, 124), 215.0, Color(0xFF8E8E8E), Color(0xFFA3A3A3)),
  (Offset(436, 300), 205.0, Color(0xFFC9C9C9), Color(0xFFBDBDBD)),
  (Offset(150, 468), 190.0, Color(0xFF6E6E6E), Color(0xFF8A8A8A)),
];
const _dots = [
  (0, _ink),
  (2, Color(0xFF444444)),
  (3, Color(0xFF666666)),
  (4, Color(0xFF888888)),
  (5, Color(0xFFA3A3A3)),
];

class _Mark extends CustomPainter {
  const _Mark();

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 512 unit grid.
    canvas.scale(size.width / 512);
    canvas.clipRRect(
      RRect.fromLTRBR(0, 0, 512, 512, const Radius.circular(118)),
    );
    canvas.drawPaint(Paint()..color = const Color(0xFFF2F2F2));
    for (final (at, r, inner, outer) in _orbs) {
      canvas.drawCircle(
        at,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              inner.withValues(alpha: .9),
              outer.withValues(alpha: .75),
              outer.withValues(alpha: 0),
            ],
            stops: const [0, .6, 1],
          ).createShader(Rect.fromCircle(center: at, radius: r)),
      );
    }
    const centre = Offset(256, 256);
    canvas.drawCircle(
      const Offset(256, 270),
      156,
      Paint()
        ..color = const Color(0x38000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawCircle(centre, 156, Paint()..color = const Color(0x9EFFFFFF));
    canvas.drawCircle(
      centre,
      156,
      Paint()
        ..color = const Color(0xF2FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    for (final (i, color) in _dots) {
      final angle = (-90 + i * 60) * math.pi / 180;
      canvas.drawCircle(
        centre + Offset(math.cos(angle), math.sin(angle)) * 108,
        15,
        Paint()..color = color,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(208, 262)
        ..lineTo(244, 298)
        ..lineTo(328, 196),
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 34
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Mark old) => false;
}
