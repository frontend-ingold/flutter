import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/fx.dart';

/// A tappable 3D-looking die. While [rolling] it tumbles through random faces.
class DiceView extends StatefulWidget {
  const DiceView({
    super.key,
    required this.value,
    required this.rolling,
    required this.enabled,
    required this.color,
    required this.onPressDown,
    required this.onPressUp,
    this.size = 60,
  });

  /// Last rolled value (1-6), or null before the first roll.
  final int? value;
  final bool rolling;

  /// True when the current player may roll now (pulses to invite a tap).
  final bool enabled;
  final Color color;
  /// Finger touches the die (start tumbling).
  final VoidCallback onPressDown;

  /// Finger lifts (or slides off): resolve the roll.
  final VoidCallback onPressUp;
  final double size;

  @override
  State<DiceView> createState() => _DiceViewState();
}

class _DiceViewState extends State<DiceView>
    with SingleTickerProviderStateMixin {
  final _rng = Random();
  Timer? _timer;
  int _shown = 1;
  double _angle = 0;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _shown = widget.value ?? 1;
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant DiceView old) {
    super.didUpdateWidget(old);
    if (old.rolling && !widget.rolling && widget.value == 6) {
      Fx.play(Sfx.six);
      Fx.bump();
    }
    if (!widget.rolling && widget.value != null) {
      _shown = widget.value!;
      _angle = 0;
    }
    _syncTimer();
  }

  void _syncTimer() {
    if (widget.rolling && _timer == null) {
      _timer = Timer.periodic(const Duration(milliseconds: 85), (_) {
        setState(() {
          _shown = _rng.nextInt(6) + 1;
          _angle = (_rng.nextDouble() - .5) * .9;
        });
      });
    } else if (!widget.rolling && _timer != null) {
      _timer!.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return GestureDetector(
      // Callbacks stay non-null so a release is never missed mid-press.
      onTapDown: (_) {
        if (widget.enabled) widget.onPressDown();
      },
      onTapUp: (_) => widget.onPressUp(),
      onTapCancel: widget.onPressUp,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final glow = widget.enabled ? 4 + _pulse.value * 12 : 0.0;
          final lift = widget.rolling ? -6.0 : (widget.enabled ? -_pulse.value * 3 : 0.0);
          return Transform.translate(
            offset: Offset(0, lift),
            child: Transform.rotate(
              angle: _angle,
              child: Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(s * .22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFFFFF), Color(0xFFE8E4F2), Color(0xFFC9C3DA)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: widget.color, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .45),
                      blurRadius: 6,
                      offset: const Offset(0, 4),
                    ),
                    if (glow > 0)
                      BoxShadow(
                        color: widget.color.withValues(alpha: .85),
                        blurRadius: glow,
                        spreadRadius: glow / 4,
                      ),
                  ],
                ),
                child: CustomPaint(painter: _DotsPainter(_shown)),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.value);
  final int value;

  static const _layout = {
    1: [Offset(.5, .5)],
    2: [Offset(.28, .28), Offset(.72, .72)],
    3: [Offset(.27, .27), Offset(.5, .5), Offset(.73, .73)],
    4: [Offset(.28, .28), Offset(.72, .28), Offset(.28, .72), Offset(.72, .72)],
    5: [
      Offset(.27, .27),
      Offset(.73, .27),
      Offset(.5, .5),
      Offset(.27, .73),
      Offset(.73, .73)
    ],
    6: [
      Offset(.3, .25),
      Offset(.7, .25),
      Offset(.3, .5),
      Offset(.7, .5),
      Offset(.3, .75),
      Offset(.7, .75)
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    for (final o in _layout[value] ?? const <Offset>[]) {
      final c = Offset(o.dx * size.width, o.dy * size.height);
      final r = size.width * .09;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.3, -.3),
            colors: value == 1
                ? const [Color(0xFFFF6B6B), Color(0xFFC62828)]
                : const [Color(0xFF555555), Color(0xFF111111)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DotsPainter old) => old.value != value;
}
