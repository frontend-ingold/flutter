import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'wood_frame.dart';

/// Lays out the four corner player panels around a framed board.
/// Corners by color id: 0 top-left, 1 top-right, 2 bottom-right, 3 bottom-left.
class GameTable extends StatelessWidget {
  const GameTable({
    super.key,
    required this.panels,
    required this.boardBuilder,
    required this.status,
  });

  /// colorId -> panel widget (missing = empty corner).
  final Map<int, Widget> panels;

  /// Builds the board for a square of [side] pixels.
  final Widget Function(double side) boardBuilder;
  final String status;

  Widget _slot(int id) => FittedBox(
        fit: BoxFit.scaleDown,
        child: panels[id] ?? const SizedBox(height: 90),
      );

  /// A corner row whose panels shrink to fit [h] instead of overflowing.
  Widget _row(double h, int a, int b, EdgeInsets pad) => Padding(
        padding: pad,
        child: SizedBox(
          height: h,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [_slot(a), _slot(b)],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // Keep the board roughly square-ish; panels take what is left (max 104).
      const fixed = 26.0 + 8.0 + 8.0; // status line + paddings
      final panelH =
          ((c.maxHeight - fixed - min(c.maxWidth, c.maxHeight * .6)) / 2)
              .clamp(56.0, 104.0);
      return _table(panelH);
    });
  }

  Widget _table(double panelH) {
    return Column(
      children: [
        _row(panelH, 0, 1, const EdgeInsets.symmetric(horizontal: 10)),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: LayoutBuilder(builder: (context, box) {
                const frame = 9.0;
                final side = min(box.maxWidth, box.maxHeight) - frame * 2;
                return SizedBox(
                  width: side + frame * 2,
                  height: side + frame * 2,
                  child: WoodFrame(
                    padding: frame,
                    child: SizedBox(
                        width: side, height: side, child: boardBuilder(side)),
                  ),
                );
              }),
            ),
          ),
        ),
        SizedBox(
          height: 26,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              status,
              key: ValueKey(status),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white70),
            ),
          ),
        ),
        _row(panelH, 3, 2, const EdgeInsets.fromLTRB(10, 0, 10, 8)),
      ],
    );
  }
}
