import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/palette.dart';

/// Glossy pin-shaped pawn. Anchored so its base sits near the bottom center.
class PawnPainter extends CustomPainter {
  const PawnPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * .9), width: w * .78, height: h * .17),
      Paint()
        ..color = Colors.black.withValues(alpha: .35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    // Body (cone with rounded base).
    final body = Path()
      ..moveTo(w * .16, h * .86)
      ..quadraticBezierTo(w * .22, h * .64, w * .40, h * .50)
      ..lineTo(w * .60, h * .50)
      ..quadraticBezierTo(w * .78, h * .64, w * .84, h * .86)
      ..quadraticBezierTo(w * .5, h * .97, w * .16, h * .86)
      ..close();
    final bodyRect = Rect.fromLTWH(w * .16, h * .5, w * .68, h * .47);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: [darken(color, .2), lighten(color, .12), color, darken(color, .28)],
          stops: const [0, .3, .6, 1],
        ).createShader(bodyRect),
    );
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = darken(color, .35),
    );

    // Head.
    final c = Offset(w / 2, h * .34);
    final r = w * .27;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.4),
          colors: [lighten(color, .38), color, darken(color, .25)],
          stops: const [0, .5, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = darken(color, .35),
    );
    // Specular highlight.
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(c.dx - r * .35, c.dy - r * .4), width: r * .55, height: r * .38),
      Paint()..color = Colors.white.withValues(alpha: .6),
    );
  }

  @override
  bool shouldRepaint(covariant PawnPainter old) => old.color != color;
}

/// A pawn that bobs and glows when [highlight] is true (it can be moved).
class Pawn extends StatefulWidget {
  const Pawn({
    super.key,
    required this.colorId,
    required this.width,
    required this.height,
    this.highlight = false,
  });

  final int colorId;
  final double width;
  final double height;
  final bool highlight;

  @override
  State<Pawn> createState() => _PawnState();
}

class _PawnState extends State<Pawn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  @override
  void initState() {
    super.initState();
    if (widget.highlight) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant Pawn old) {
    super.didUpdateWidget(old);
    if (widget.highlight && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.highlight && _c.isAnimating) {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = playerColors[widget.colorId];
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_c.value);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (widget.highlight)
                Positioned(
                  left: widget.width * .05,
                  right: widget.width * .05,
                  bottom: widget.height * .02,
                  height: widget.height * .3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: .5 + t * .4),
                          blurRadius: 8 + t * 6,
                          spreadRadius: 1 + t * 2,
                        ),
                      ],
                    ),
                  ),
                ),
              Transform.translate(
                offset: Offset(0, -sin(t * pi) * widget.height * .1 * (widget.highlight ? 1 : 0)),
                child: CustomPaint(
                  size: Size(widget.width, widget.height),
                  painter: PawnPainter(color),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
