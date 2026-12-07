import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/palette.dart';
import 'avatar_view.dart';
import 'turn_ring.dart';

/// Avatar + name + (dice when it's this player's turn), shown in a board corner.
class PlayerPanel extends StatelessWidget {
  const PlayerPanel({
    super.key,
    required this.colorId,
    required this.name,
    required this.avatar,
    required this.isBot,
    required this.isCurrent,
    required this.mirrored,
    required this.subtitle,
    this.dice,
    this.timer,
  });

  final int colorId;
  final String name;
  final String avatar;
  final bool isBot;
  final bool isCurrent;

  /// Right-hand corners put the dice on the inner (left) side.
  final bool mirrored;
  final Widget subtitle;
  final Widget? dice;

  /// Time left in this player's turn (1 -> 0). Null = no countdown ring.
  final ValueListenable<double>? timer;

  static const double diceSlot = 70;

  @override
  Widget build(BuildContext context) {
    final color = playerColors[colorId];
    final avatarCircle = AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF1E1A33),
            border: Border.all(color: color, width: isCurrent ? 4 : 3),
            boxShadow: [
              if (isCurrent)
                BoxShadow(
                  color: color.withValues(alpha: .8),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Center(child: AvatarView(avatar, size: 48)),
              if (isBot)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                        color: Color(0xFF37474F), shape: BoxShape.circle),
                    child: const Icon(Icons.smart_toy, size: 11),
                  ),
                ),
            ],
          ),
        );

    final avatarBlock = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        timer != null
            ? TurnRing(
                fraction: timer!,
                size: 68,
                child: avatarCircle,
              )
            : SizedBox(
                width: 68,
                height: 68,
                child: Center(child: avatarCircle),
              ),
        const SizedBox(height: 3),
        SizedBox(
          width: 74,
          child: Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: isCurrent ? Colors.white : Colors.white70,
            ),
          ),
        ),
        subtitle,
      ],
    );

    final diceBlock = SizedBox(
      width: diceSlot,
      height: diceSlot,
      child: Center(child: isCurrent ? dice : null),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: mirrored
          ? [diceBlock, avatarBlock]
          : [avatarBlock, diceBlock],
    );
  }
}

/// Small row of 4 dots (filled = token home).
class HomeDots extends StatelessWidget {
  const HomeDots({super.key, required this.colorId, required this.count});

  final int colorId;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 4; i++)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < count ? playerColors[colorId] : Colors.white12,
              border: Border.all(color: Colors.white24, width: .5),
            ),
          ),
      ],
    );
  }
}
