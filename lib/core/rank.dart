import 'package:material_ui/material_ui.dart';

/// A rank tier, reached by collecting rank points (RP).
class RankTier {
  const RankTier(this.name, this.emoji, this.minRp, this.color);
  final String name;
  final String emoji;
  final int minRp;
  final Color color;
}

const rankTiers = [
  RankTier('Bronze', '🥉', 0, Color(0xFFCD7F32)),
  RankTier('Silver', '🥈', 100, Color(0xFFC0C7D1)),
  RankTier('Gold', '🥇', 250, Color(0xFFFFC107)),
  RankTier('Platinum', '💠', 500, Color(0xFF4DD0E1)),
  RankTier('Diamond', '💎', 900, Color(0xFF64B5F6)),
  RankTier('Master', '🔮', 1400, Color(0xFFBA68C8)),
  RankTier('Legend', '👑', 2000, Color(0xFFFF7043)),
];

/// Index into [rankTiers] for [rp].
int tierIndexFor(int rp) {
  var i = 0;
  for (var t = 0; t < rankTiers.length; t++) {
    if (rp >= rankTiers[t].minRp) i = t;
  }
  return i;
}

RankTier tierFor(int rp) => rankTiers[tierIndexFor(rp)];

/// 0..1 progress from this tier to the next (1 for the top tier).
double tierProgress(int rp) {
  final i = tierIndexFor(rp);
  if (i == rankTiers.length - 1) return 1;
  final a = rankTiers[i].minRp, b = rankTiers[i + 1].minRp;
  return ((rp - a) / (b - a)).clamp(0.0, 1.0).toDouble();
}

/// RP won or lost for a finished match.
int rpDelta({required bool won, required bool online}) =>
    won ? (online ? 30 : 20) : (online ? -15 : -8);

/// What a finished match did to the player's rank.
class RankChange {
  const RankChange({
    required this.delta,
    required this.before,
    required this.after,
    this.gems = 0,
    this.notes = const [],
  });

  final int delta;
  final int before, after;

  /// Gems awarded for reaching a tier for the first time.
  final int gems;

  /// Level-ups and achievements earned by this match.
  final List<String> notes;

  RankTier get tierBefore => tierFor(before);
  RankTier get tierAfter => tierFor(after);
  bool get promoted => tierIndexFor(after) > tierIndexFor(before);
  bool get demoted => tierIndexFor(after) < tierIndexFor(before);
}
