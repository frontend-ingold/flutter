import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/palette.dart';

import 'snake_engine.dart';

/// Center of square [n] in a board of [side] pixels.
Offset squareCenter(int n, double side) {
  final cs = side / 10;
  final (c, r) = squareCell(n);
  return Offset((c + .5) * cs, (9 - r + .5) * cs);
}

class SnakeBoardPainter extends CustomPainter {
  const SnakeBoardPainter();

  static const _snakeColors = [
    Color(0xFF2E7D32),
    Color(0xFFC62828),
    Color(0xFF6A1B9A),
    Color(0xFFEF6C00),
    Color(0xFF00838F),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final cs = size.width / 10;

    // Cells.
    for (var n = 1; n <= 100; n++) {
      final (c, r) = squareCell(n);
      final rect = Rect.fromLTWH(c * cs, (9 - r) * cs, cs, cs);
      final dark = (c + r).isEven;
      // Glossy tile: soft gradient plus a bright top edge.
      final base = dark ? const Color(0xFFFFD98A) : const Color(0xFFFFF3D6);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: [lighten(base, .06), darken(base, .05)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(rect),
      );
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height * .3),
        Paint()..color = Colors.white.withValues(alpha: .35),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '$n',
          style: TextStyle(
            fontSize: cs * 0.26,
            color: const Color(0xFF8D6E63),
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, rect.topLeft + Offset(cs * 0.06, cs * 0.04));
    }
    // Grid lines.
    final grid = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1;
    for (var i = 0; i <= 10; i++) {
      canvas.drawLine(Offset(i * cs, 0), Offset(i * cs, size.width), grid);
      canvas.drawLine(Offset(0, i * cs), Offset(size.width, i * cs), grid);
    }

    // Ladders first (under snakes).
    for (final e in ladders.entries) {
      _ladder(canvas, squareCenter(e.key, size.width),
          squareCenter(e.value, size.width), cs);
    }
    var idx = 0;
    for (final e in snakes.entries) {
      _snake(canvas, squareCenter(e.key, size.width),
          squareCenter(e.value, size.width), cs, idx++);
    }

    // Glass sheen across the whole board.
    canvas.save();
    final bg = Offset.zero & size;
    canvas.clipRect(bg);
    final sheen = Rect.fromLTWH(-size.width * .25, -size.height * .62,
        size.width * 1.5, size.height * 1.15);
    canvas.drawOval(
      sheen,
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.white.withValues(alpha: .24), Colors.white.withValues(alpha: 0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(sheen),
    );
    canvas.restore();
  }

  void _ladder(Canvas canvas, Offset a, Offset b, double cs) {
    final dir = (b - a);
    final len = dir.distance;
    final u = dir / len;
    final nrm = Offset(-u.dy, u.dx) * (cs * 0.17);
    final rail = Paint()
      ..color = const Color(0xFF6D4C41)
      ..strokeWidth = cs * 0.09
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a + nrm, b + nrm, rail);
    canvas.drawLine(a - nrm, b - nrm, rail);
    final rung = Paint()
      ..color = const Color(0xFF8D6E63)
      ..strokeWidth = cs * 0.07
      ..strokeCap = StrokeCap.round;
    final steps = max(2, (len / (cs * 0.42)).floor());
    for (var i = 1; i < steps; i++) {
      final p = a + dir * (i / steps);
      canvas.drawLine(p + nrm, p - nrm, rung);
    }
  }

  void _snake(Canvas canvas, Offset head, Offset tail, double cs, int idx) {
    final color = _snakeColors[idx % _snakeColors.length];
    final dir = tail - head;
    final len = dir.distance;
    final u = dir / len;
    final nrm = Offset(-u.dy, u.dx);
    final sign = idx.isEven ? 1.0 : -1.0;
    final bend = min(len * 0.28, cs * 2.2) * sign;

    final c1 = head + dir * 0.3 + nrm * bend;
    final c2 = head + dir * 0.7 - nrm * bend;
    final path = Path()
      ..moveTo(head.dx, head.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, tail.dx, tail.dy);

    // Body: dark outline, colored body, light belly stripe.
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = cs * 0.34
          ..color = Colors.black.withValues(alpha: 0.35));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = cs * 0.27
          ..color = color);
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = cs * 0.09
          ..color = Colors.white.withValues(alpha: 0.45));

    // Head.
    canvas.drawCircle(head, cs * 0.24, Paint()..color = color);
    canvas.drawCircle(
        head,
        cs * 0.24,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cs * 0.04
          ..color = Colors.black45);
    final eye = nrm * (cs * 0.09) - u * (cs * 0.03);
    for (final s in [1.0, -1.0]) {
      final e = head + eye * s;
      canvas.drawCircle(e, cs * 0.065, Paint()..color = Colors.white);
      canvas.drawCircle(e, cs * 0.03, Paint()..color = Colors.black);
    }
    // Tongue.
    final tongueStart = head - u * (cs * 0.24);
    canvas.drawLine(
        tongueStart,
        tongueStart - u * (cs * 0.16),
        Paint()
          ..color = Colors.redAccent
          ..strokeWidth = cs * 0.04
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant SnakeBoardPainter old) => false;
}
