import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';

/// A beveled wooden frame around a game board.
class WoodFrame extends StatelessWidget {
  const WoodFrame({super.key, required this.child, this.padding = 9});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFFB67B3F), Color(0xFF7A4A1E), Color(0xFF9C6431)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFF4E2D0F), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .55),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand, // board fills the frame (no zero-size children)
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: child,
          ),
          // Polished edge where the board meets the wood.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .35),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// App-wide background used behind game screens.
class TableBackground extends StatelessWidget {
  const TableBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -.2),
            radius: 1.2,
            colors: appState.theme.table,
            stops: const [0, .6, 1],
          ),
        ),
        // The background fills the whole screen (behind the system bars), but
        // content keeps clear of the bottom navigation / gesture bar. Pages
        // that already use SafeArea are not padded twice.
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: child,
        ),
      ),
    );
  }
}
