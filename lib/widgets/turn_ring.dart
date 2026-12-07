import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Circular countdown drawn around a player's avatar.
/// [fraction] is the time left (1 = full, 0 = out of time).
class TurnRing extends StatelessWidget {
  const TurnRing({
    super.key,
    required this.fraction,
    required this.size,
    required this.child,
  });

  final ValueListenable<double> fraction;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ValueListenableBuilder<double>(
        valueListenable: fraction,
        child: Center(child: child),
        builder: (context, f, child) =>
            CustomPaint(painter: _RingPainter(f), child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.f);
  final double f;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);

    canvas.drawArc(
      arcRect,
      0,
      2 * pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white12,
    );

    final color = f > .5
        ? Color.lerp(const Color(0xFFFFC107), const Color(0xFF4CAF50), (f - .5) * 2)!
        : Color.lerp(const Color(0xFFE53935), const Color(0xFFFFC107), f * 2)!;

    if (f <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke
      ..color = color;
    canvas.drawArc(arcRect, -pi / 2, 2 * pi * f, false, paint);
    // Soft glow on the arc.
    canvas.drawArc(
      arcRect,
      -pi / 2,
      2 * pi * f,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke + 4
        ..color = color.withValues(alpha: .25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.f != f;
}
