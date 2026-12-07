import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../widgets/pawn.dart';
import 'ludo_board.dart';
import 'ludo_engine.dart';

/// The Ludo board plus every pawn. Shared by the offline and online screens.
///
/// [tokens] is indexed by player id (0-3), then token (0-3), holding progress.
class LudoBoardView extends StatelessWidget {
  const LudoBoardView({
    super.key,
    required this.side,
    required this.ids,
    required this.tokens,
    required this.current,
    required this.movable,
    required this.busy,
    required this.onTokenTap,
    this.tokenCount = 4,
  });

  final double side;
  final List<int> ids;
  final List<List<int>> tokens;
  final int current;
  final List<int> movable;
  final bool busy;
  final void Function(int player, int tokenIdx) onTokenTap;

  /// Tokens drawn per player (2 in Quick mode).
  final int tokenCount;

  @override
  Widget build(BuildContext context) {
    final cs = side / 15;
    final pw = cs * .95;
    final ph = cs * 1.12;

    // Group tokens by location so stacked tokens fan out.
    final groups = <String, List<(int, int)>>{};
    for (final pl in ids) {
      for (var i = 0; i < tokenCount; i++) {
        final p = tokens[pl][i];
        final pos = ludoTokenPos(pl, i, p);
        final key = p == -1
            ? 'base-$pl-$i'
            : '${pos.dx.toStringAsFixed(2)},${pos.dy.toStringAsFixed(2)}';
        groups.putIfAbsent(key, () => []).add((pl, i));
      }
    }

    final entries = <(double, Widget)>[];
    for (final g in groups.values) {
      for (var k = 0; k < g.length; k++) {
        final (pl, i) = g[k];
        final p = tokens[pl][i];
        final base = ludoTokenPos(pl, i, p);
        final shift = g.length == 1 ? 0.0 : (k - (g.length - 1) / 2) * .3;
        final pos = Offset(base.dx + shift, base.dy);
        final canMove = pl == current && movable.contains(i) && !busy;
        final z = pos.dy + (canMove ? 100 : 0) + k * .01;
        entries.add((
          z,
          AnimatedPositioned(
            key: ValueKey('pawn-$pl-$i'),
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            left: pos.dx * cs - pw / 2,
            top: pos.dy * cs - ph * .74,
            width: pw,
            height: ph,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTokenTap(pl, i),
              child: TweenAnimationBuilder<double>(
                key: ValueKey('hop-$pl-$i-$p'),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 170),
                builder: (context, v, child) => Transform.translate(
                  offset: Offset(0, -sin(v * pi) * cs * .32),
                  child: child,
                ),
                child: Pawn(
                    colorId: pl, width: pw, height: ph, highlight: canMove),
              ),
            ),
          ),
        ));
      }
    }
    entries.sort((a, b) => a.$1.compareTo(b.$1));

    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: LudoBoardPainter(ids))),
        for (final e in entries) e.$2,
      ],
    );
  }
}
