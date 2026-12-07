import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Falling confetti, for the winner screen.
class Confetti extends StatefulWidget {
  const Confetti({super.key});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _P {
  _P(Random r)
      : x = r.nextDouble(),
        speed = .35 + r.nextDouble() * .6,
        phase = r.nextDouble(),
        size = 6 + r.nextDouble() * 8,
        spin = r.nextDouble() * 6,
        color = _colors[r.nextInt(_colors.length)];

  static const _colors = [
    Color(0xFFE53935),
    Color(0xFF43A047),
    Color(0xFFFDD835),
    Color(0xFF1E88E5),
    Color(0xFFAB47BC),
    Color(0xFFFF7043),
  ];

  final double x, speed, phase, size, spin;
  final Color color;
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();
  final _rng = Random(3);
  late final List<_P> _ps = List.generate(90, (_) => _P(_rng));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) =>
            CustomPaint(painter: _ConfettiPainter(_ps, _c.value), size: Size.infinite),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.ps, this.t);
  final List<_P> ps;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in ps) {
      final prog = (t * p.speed + p.phase) % 1.0;
      final y = prog * (size.height + 40) - 20;
      final x = p.x * size.width + sin((t + p.phase) * 2 * pi * 2) * 22;
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(t * 2 * pi * p.spin);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * .55),
        Paint()..color = p.color,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
