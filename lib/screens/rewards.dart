import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/fx.dart';

/// Coin + gem balances shown at the top of the home screen.
class CurrencyBar extends StatelessWidget {
  const CurrencyBar({super.key, this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFF0B1F4D),
            border: Border.all(color: Colors.amber.withValues(alpha: .6)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.diamond, color: Colors.lightBlueAccent, size: 18),
              const SizedBox(width: 4),
              Text('${appState.gems}',
                  style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(width: 12),
              const Icon(Icons.monetization_on, color: Colors.amber, size: 18),
              const SizedBox(width: 4),
              Text('${appState.coins}',
                  style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(width: 4),
              const Icon(Icons.add_box, color: Colors.greenAccent, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

// --- daily spin -----------------------------------------------------------------

class _Prize {
  const _Prize(this.label, this.coins, this.gems, this.color);
  final String label;
  final int coins;
  final int gems;
  final Color color;
}

const _prizes = [
  _Prize('50', 50, 0, Color(0xFFE53935)),
  _Prize('100', 100, 0, Color(0xFF1E88E5)),
  _Prize('5 💎', 0, 5, Color(0xFF43A047)),
  _Prize('250', 250, 0, Color(0xFF8E24AA)),
  _Prize('150', 150, 0, Color(0xFFFB8C00)),
  _Prize('10 💎', 0, 10, Color(0xFF00ACC1)),
  _Prize('500', 500, 0, Color(0xFFD81B60)),
  _Prize('75', 75, 0, Color(0xFF3949AB)),
];

Future<void> showDailySpin(BuildContext context) => showDialog<void>(
      context: context,
      builder: (_) => const _SpinDialog(),
    );

class _SpinDialog extends StatefulWidget {
  const _SpinDialog();

  @override
  State<_SpinDialog> createState() => _SpinDialogState();
}

class _SpinDialogState extends State<_SpinDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3400));
  double _from = 0, _to = 0;
  bool _spinning = false;
  _Prize? _won;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _spin() async {
    if (_spinning || !appState.canSpin) return;
    final idx = Random().nextInt(_prizes.length);
    final seg = 2 * pi / _prizes.length;
    // Pointer is at the top; segment idx must end under it.
    _from = 0;
    _to = 2 * pi * 5 + (2 * pi - (idx + .5) * seg);
    setState(() => _spinning = true);
    var lastSeg = -1;
    void ticker() {
      final angle = _to * Curves.easeOutCubic.transform(_c.value);
      final s = (angle / seg).floor();
      if (s != lastSeg) {
        lastSeg = s;
        Fx.play(Sfx.tap);
        Fx.tick();
      }
    }

    _c.addListener(ticker);
    await _c.forward(from: 0);
    _c.removeListener(ticker);
    final p = _prizes[idx];
    Fx.reward();
    appState.markSpun();
    appState.addCoins(p.coins);
    appState.addGems(p.gems);
    if (mounted) {
      setState(() {
        _spinning = false;
        _won = p;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final can = appState.canSpin;
    return Dialog(
      backgroundColor: const Color(0xFF0E2A66),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Colors.amber, width: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('DAILY SPIN',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.amber)),
            const SizedBox(height: 12),
            SizedBox(
              width: 240,
              height: 250,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: 14,
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) => Transform.rotate(
                        angle: _from +
                            (_to - _from) * Curves.easeOutCubic.transform(_c.value),
                        child: SizedBox(
                          width: 230,
                          height: 230,
                          child: CustomPaint(painter: _WheelPainter()),
                        ),
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down,
                      size: 48, color: Colors.white),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (_won != null)
              Text('You won ${_won!.label}!',
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.greenAccent))
            else if (!can)
              const Text('Come back tomorrow for another spin',
                  style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 10),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.amber, foregroundColor: Colors.black87),
              onPressed: _won != null || !can
                  ? () => Navigator.pop(context)
                  : (_spinning ? null : _spin),
              child: Text(_won != null || !can ? 'Close' : 'SPIN',
                  style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final seg = 2 * pi / _prizes.length;
    final rect = Rect.fromCircle(center: c, radius: r);
    for (var i = 0; i < _prizes.length; i++) {
      // Segment i is centered at angle (i + .5) * seg measured clockwise from top.
      final start = -pi / 2 + i * seg;
      canvas.drawArc(rect, start, seg, true, Paint()..color = _prizes[i].color);
      canvas.drawArc(
          rect,
          start,
          seg,
          true,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.white);
      final tp = TextPainter(
        text: TextSpan(
            text: _prizes[i].label,
            style: const TextStyle(
                color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr,
      )..layout();
      final a = start + seg / 2;
      canvas.save();
      canvas.translate(c.dx + cos(a) * r * .66, c.dy + sin(a) * r * .66);
      canvas.rotate(a + pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(c, 16, Paint()..color = Colors.amber);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
