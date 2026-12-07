import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/palette.dart';
import 'ludo_engine.dart';

/// Draws the static, glossy Ludo board (pawns are separate widgets on top).
class LudoBoardPainter extends CustomPainter {
  const LudoBoardPainter(this.activePlayers);

  final List<int> activePlayers;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final cs = size.width / 15;
    Rect cell(num x, num y, [num w = 1, num h = 1]) =>
        Rect.fromLTWH(x * cs, y * cs, w * cs, h * cs);

    // Pearl background.
    final bg = Offset.zero & size;
    canvas.drawRect(
      bg,
      Paint()
        ..shader = LinearGradient(
          colors: [appState.theme.boardA, appState.theme.boardB],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(bg),
    );

    // --- Four base quadrants ------------------------------------------------
    const origins = [Offset(0, 0), Offset(9, 0), Offset(9, 9), Offset(0, 9)];
    for (var pl = 0; pl < 4; pl++) {
      final color = playerColors[pl];
      final o = origins[pl];
      final active = activePlayers.contains(pl);
      final base = active ? color : Color.lerp(color, const Color(0xFFB0B0B0), .65)!;
      final quad = cell(o.dx, o.dy, 6, 6);

      _glossRect(canvas, quad, base, bevel: cs * .12);

      // Inner pearl panel with soft shadow + glass shine.
      final inner = RRect.fromRectAndRadius(
          cell(o.dx + 1, o.dy + 1, 4, 4), Radius.circular(cs * .55));
      canvas.drawRRect(
        inner.shift(Offset(0, cs * .1)),
        Paint()
          ..color = Colors.black.withValues(alpha: .28)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cs * .12),
      );
      canvas.drawRRect(
        inner,
        Paint()
          ..shader = LinearGradient(
            colors: [appState.theme.boardA, appState.theme.boardB],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(inner.outerRect),
      );
      canvas.drawRRect(
        inner,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cs * .05
          ..color = darken(base, .1).withValues(alpha: .6),
      );
      // Shine on the top half of the panel.
      canvas.save();
      canvas.clipRRect(inner);
      canvas.drawRect(
        Rect.fromLTWH(inner.left, inner.top, inner.width, inner.height * .45),
        Paint()
          ..shader = LinearGradient(
            colors: [Colors.white.withValues(alpha: .65), Colors.white.withValues(alpha: 0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(inner.outerRect),
      );
      canvas.restore();

      // Glass-dome token slots.
      for (final s in const [Offset(2, 2), Offset(4, 2), Offset(2, 4), Offset(4, 4)]) {
        _dome(canvas, Offset((o.dx + s.dx) * cs, (o.dy + s.dy) * cs), cs * .66, base);
      }
    }

    // --- Track cells ----------------------------------------------------------
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = cs * .035
      ..color = const Color(0xFFA9A18F);

    for (var i = 0; i < ringLength; i++) {
      final (x, y) = ringCells[i];
      final r = cell(x, y);
      int? startOf;
      for (var pl = 0; pl < 4; pl++) {
        if (i == playerStart[pl]) startOf = pl;
      }
      if (startOf != null) {
        _glossRect(canvas, r, playerColors[startOf], bevel: cs * .07);
      } else {
        canvas.drawRect(
          r,
          Paint()
            ..shader = LinearGradient(
              colors: [appState.theme.trackA, appState.theme.trackB],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(r),
        );
        // Top edge highlight.
        canvas.drawRect(
          Rect.fromLTWH(r.left, r.top, r.width, r.height * .35),
          Paint()..color = Colors.white.withValues(alpha: .5),
        );
      }
      canvas.drawRect(r, border);
      final c = r.center;
      if (startOf != null) {
        _arrow(canvas, c, cs * .3, _entryAngle(startOf));
      } else if (safeRing.contains(i)) {
        _star(canvas, c, cs * .38);
      }
    }

    // --- Home columns -----------------------------------------------------------
    for (var pl = 0; pl < 4; pl++) {
      for (final (x, y) in homeColumns[pl]) {
        final r = cell(x, y);
        _glossRect(canvas, r, playerColors[pl], bevel: cs * .07);
        canvas.drawRect(r, border);
      }
    }

    // --- Center ---------------------------------------------------------------
    final c = Offset(7.5 * cs, 7.5 * cs);
    final tl = Offset(6 * cs, 6 * cs);
    final tr = Offset(9 * cs, 6 * cs);
    final br = Offset(9 * cs, 9 * cs);
    final bl = Offset(6 * cs, 9 * cs);
    void tri(int pl, Offset a, Offset b) {
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(c.dx, c.dy)
        ..close();
      final color = playerColors[pl];
      canvas.drawPath(
        path,
        Paint()
          ..shader = RadialGradient(
            center: Alignment.center,
            radius: .9,
            colors: [lighten(color, .22), color, darken(color, .12)],
            stops: const [0, .5, 1],
          ).createShader(Rect.fromPoints(a, b)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cs * .05
          ..color = Colors.white.withValues(alpha: .9),
      );
    }

    tri(0, tl, bl);
    tri(1, tl, tr);
    tri(2, tr, br);
    tri(3, bl, br);

    // Center jewel.
    canvas.drawCircle(
      c,
      cs * .3,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.3),
          colors: [Colors.white, Color(0xFFFFD54F), Color(0xFFFF8F00)],
          stops: [0, .5, 1],
        ).createShader(Rect.fromCircle(center: c, radius: cs * .3)),
    );
    canvas.drawCircle(
      c,
      cs * .3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cs * .04
        ..color = Colors.white,
    );

    // --- Board-wide glass sheen ------------------------------------------------
    canvas.save();
    canvas.clipRect(bg);
    final sheen = Rect.fromLTWH(-size.width * .25, -size.height * .62,
        size.width * 1.5, size.height * 1.15);
    canvas.drawOval(
      sheen,
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.white.withValues(alpha: .26), Colors.white.withValues(alpha: .0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(sheen),
    );
    canvas.restore();
    // Fine inner edge.
    canvas.drawRect(
      bg.deflate(cs * .02),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cs * .04
        ..color = Colors.white.withValues(alpha: .6),
    );
  }

  /// Colored tile with gradient, top shine and a bevelled edge.
  void _glossRect(Canvas canvas, Rect r, Color color, {required double bevel}) {
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          colors: [lighten(color, .14), color, darken(color, .12)],
          stops: const [0, .5, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(r),
    );
    // Top shine.
    canvas.drawRect(
      Rect.fromLTWH(r.left, r.top, r.width, r.height * .42),
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.white.withValues(alpha: .38), Colors.white.withValues(alpha: 0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(r.left, r.top, r.width, r.height * .42)),
    );
    // Bevel: light on top/left, dark on bottom/right.
    final light = Paint()
      ..color = Colors.white.withValues(alpha: .55)
      ..strokeWidth = bevel * .5
      ..style = PaintingStyle.stroke;
    final dark = Paint()
      ..color = Colors.black.withValues(alpha: .28)
      ..strokeWidth = bevel * .5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(r.topLeft + Offset(0, bevel * .25), r.topRight + Offset(0, bevel * .25), light);
    canvas.drawLine(r.topLeft + Offset(bevel * .25, 0), r.bottomLeft + Offset(bevel * .25, 0), light);
    canvas.drawLine(r.bottomLeft - Offset(0, bevel * .25), r.bottomRight - Offset(0, bevel * .25), dark);
    canvas.drawLine(r.topRight - Offset(bevel * .25, 0), r.bottomRight - Offset(bevel * .25, 0), dark);
  }

  /// Glossy glass dome used for the token slots.
  void _dome(Canvas canvas, Offset c, double r, Color color) {
    canvas.drawCircle(
      c + Offset(0, r * .12),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: .3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .15),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.4),
          radius: 1.05,
          colors: [lighten(color, .3), color, darken(color, .2)],
          stops: const [0, .55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .1
        ..color = darken(color, .25),
    );
    // Specular highlight.
    canvas.drawOval(
      Rect.fromCenter(
          center: c + Offset(-r * .3, -r * .42), width: r * .75, height: r * .42),
      Paint()..color = Colors.white.withValues(alpha: .6),
    );
  }

  /// Direction (radians) a token faces when entering from base.
  double _entryAngle(int pl) => switch (pl) {
        0 => 0,
        1 => pi / 2,
        2 => pi,
        _ => -pi / 2,
      };

  void _arrow(Canvas canvas, Offset c, double r, double angle) {
    final path = Path()
      ..moveTo(r, 0)
      ..lineTo(-r * .7, r * .8)
      ..lineTo(-r * .3, 0)
      ..lineTo(-r * .7, -r * .8)
      ..close();
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(angle);
    canvas.drawPath(path, Paint()..color = Colors.white.withValues(alpha: .95));
    canvas.restore();
  }

  void _star(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * .45;
      final a = -pi / 2 + i * pi / 5;
      final p = Offset(c.dx + rad * cos(a), c.dy + rad * sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFE082), Color(0xFFFFA000)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .1
        ..color = const Color(0xFFB36B00),
    );
  }

  @override
  // Colors come from the equipped theme, so always repaint.
  bool shouldRepaint(covariant LudoBoardPainter old) => true;
}
