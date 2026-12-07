import 'package:material_ui/material_ui.dart';

import '../core/fx.dart';
import '../core/palette.dart';
import '../core/rank.dart';
import '../widgets/avatar_view.dart';
import '../widgets/confetti.dart';
import '../widgets/wood_frame.dart';

enum ResultChoice { playAgain, home }

/// Full-screen winner celebration. Pops with a [ResultChoice].
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.colorId,
    required this.name,
    required this.avatar,
    required this.detail,
    this.rank,
  });

  final int colorId;
  final String name;
  final String avatar;
  final String detail;

  /// How this match changed the player's rank (null = not shown).
  final RankChange? rank;

  @override
  Widget build(BuildContext context) {
    final color = playerColors[colorId];
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: TableBackground(
          child: Stack(
            children: [
              const Positioned.fill(child: Confetti()),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, box) {
                    // Short phones: shrink the trophy/avatar, and scroll if
                    // the rank card + buttons still do not fit.
                    final compact = box.maxHeight < 700;
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.all(compact ? 16 : 24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: 1),
                                  duration: const Duration(milliseconds: 900),
                                  curve: Curves.elasticOut,
                                  builder: (context, v, child) =>
                                      Transform.scale(scale: v, child: child),
                                  child: Text(
                                    '🏆',
                                    style: TextStyle(
                                      fontSize: compact ? 56 : 96,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  width: compact ? 84 : 110,
                                  height: compact ? 84 : 110,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF1E1A33),
                                    border: Border.all(color: color, width: 5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: color.withValues(alpha: .7),
                                        blurRadius: 28,
                                        spreadRadius: 3,
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: AvatarView(
                                    avatar,
                                    size: compact ? 76 : 100,
                                  ),
                                ),
                                SizedBox(height: compact ? 10 : 18),
                                const Text(
                                  'WINNER',
                                  style: TextStyle(
                                    fontSize: 16,
                                    letterSpacing: 6,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.amber,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  name,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  detail,
                                  style: const TextStyle(color: Colors.white60),
                                ),
                                if (rank != null) ...[
                                  SizedBox(height: compact ? 12 : 18),
                                  RankChangeCard(change: rank!),
                                ],
                                SizedBox(height: compact ? 16 : 28),
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      Fx.tap();
                                      Navigator.pop(
                                        context,
                                        ResultChoice.playAgain,
                                      );
                                    },
                                    icon: const Icon(Icons.replay),
                                    label: const Text(
                                      'Play again',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Fx.tap();
                                      Navigator.pop(context, ResultChoice.home);
                                    },
                                    icon: const Icon(Icons.home_rounded),
                                    label: const Text(
                                      'Home',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "+20 RP" with the tier and progress bar; announces promotions.
class RankChangeCard extends StatefulWidget {
  const RankChangeCard({super.key, required this.change});
  final RankChange change;

  @override
  State<RankChangeCard> createState() => _RankChangeCardState();
}

class _RankChangeCardState extends State<RankChangeCard> {
  @override
  void initState() {
    super.initState();
    final c = widget.change;
    // After the win jingle: celebrate promotions, level-ups and achievements.
    if (c.promoted || c.notes.isNotEmpty) {
      Future<void>.delayed(const Duration(milliseconds: 1300), () {
        if (mounted) Fx.celebrate();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.change;
    final t = c.tierAfter;
    final up = c.delta >= 0;
    final next = tierIndexFor(c.after) + 1 < rankTiers.length
        ? rankTiers[tierIndexFor(c.after) + 1]
        : null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withValues(alpha: .07),
        border: Border.all(color: t.color.withValues(alpha: .8), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (c.promoted)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                'PROMOTED to ${t.name}!${c.gems > 0 ? '  +${c.gems} gems' : ''}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: t.color,
                  letterSpacing: 1,
                ),
              ),
            )
          else if (c.demoted)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text(
                'Dropped a tier',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Colors.white60,
                ),
              ),
            ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(t.emoji, style: const TextStyle(fontSize: 30)),
                const SizedBox(width: 10),
                Text(
                  t.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  c.delta == 0
                      ? '0 RP'
                      : '${up ? '+' : '-'}${c.delta.abs()} RP',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: up ? Colors.greenAccent : Colors.redAccent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(
              begin: tierProgress(c.before),
              end: tierProgress(c.after),
            ),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 10,
                color: t.color,
                backgroundColor: Colors.white12,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            next == null
                ? '${c.after} RP  •  top rank'
                : '${c.after} / ${next.minRp} RP to ${next.name}',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          for (final n in c.notes)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                n,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Colors.amber,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
