import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../widgets/pawn.dart';
import 'snake_board.dart';

/// The Snakes & Ladders board plus every pawn. Shared by the offline and
/// online screens.
class SnakeBoardView extends StatelessWidget {
  const SnakeBoardView({
    super.key,
    required this.side,
    required this.ids,
    required this.shown,
    required this.turnColor,
    required this.jumping,
  });

  final double side;

  /// Color ids of the players in the game.
  final List<int> ids;

  /// Square per color id (0 = waiting to start).
  final Map<int, int> shown;

  /// Color id whose turn it is (drawn on top).
  final int turnColor;

  /// Slower animation for snake and ladder moves.
  final bool jumping;

  @override
  Widget build(BuildContext context) {
    final cs = side / 10;
    final pw = cs * .62;
    final ph = cs * .74;

    // Fan out pawns that share a square.
    final bySquare = <int, List<int>>{};
    for (final id in ids) {
      bySquare.putIfAbsent(shown[id] ?? 0, () => []).add(id);
    }

    final entries = <(double, Widget)>[];
    for (final id in ids) {
      final sq = shown[id] ?? 0;
      // Square 0: wait just below the board's first square.
      final base = sq == 0 ? Offset(cs * .5, side - cs * .3) : squareCenter(sq, side);
      final group = bySquare[sq]!;
      final k = group.indexOf(id);
      final shift = group.length == 1 ? 0.0 : (k - (group.length - 1) / 2) * cs * .3;
      final c = Offset(base.dx + shift, base.dy);
      final active = id == turnColor;
      entries.add((
        c.dy + (active ? 50 : 0),
        AnimatedPositioned(
          key: ValueKey('tok-$id'),
          duration: Duration(milliseconds: jumping ? 650 : 160),
          curve: jumping ? Curves.easeInOutCubic : Curves.easeOut,
          left: c.dx - pw / 2,
          top: c.dy - ph * .72,
          width: pw,
          height: ph,
          child: TweenAnimationBuilder<double>(
            key: ValueKey('hop-$id-$sq'),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 170),
            builder: (context, v, child) => Transform.translate(
              offset: Offset(0, jumping ? 0 : -sin(v * pi) * cs * .25),
              child: child,
            ),
            child: Pawn(colorId: id, width: pw, height: ph),
          ),
        ),
      ));
    }
    entries.sort((a, b) => a.$1.compareTo(b.$1));

    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(child: CustomPaint(painter: SnakeBoardPainter())),
        for (final e in entries) e.$2,
      ],
    );
  }
}
