import 'dart:math';
import 'dart:ui';

/// Ludo rules (pure Dart, no UI).
///
/// Board: 15x15 grid. A shared ring of 52 cells; each player has a private
/// 5-cell home column and a center "home".
///
/// A token's progress `p`:
///   -1      in base
///   0..50   on the ring, ring index = (start + p) % 52  (0 = its start cell)
///   51..55  in its home column
///   56      home (finished)
const int ringLength = 52;
const int homeProgress = 56;
const List<int> playerStart = [0, 13, 26, 39];

/// Ring indices where tokens can't be captured (4 start cells + 4 stars).
const Set<int> safeRing = {0, 13, 26, 39, 8, 21, 34, 47};

/// The 52 ring cells as (x, y), clockwise, starting at red's start cell.
final List<(int, int)> ringCells = _buildRing();

List<(int, int)> _buildRing() {
  final r = <(int, int)>[];
  for (var x = 1; x <= 5; x++) {
    r.add((x, 6));
  }
  for (var y = 5; y >= 0; y--) {
    r.add((6, y));
  }
  r
    ..add((7, 0))
    ..add((8, 0));
  for (var y = 1; y <= 5; y++) {
    r.add((8, y));
  }
  for (var x = 9; x <= 14; x++) {
    r.add((x, 6));
  }
  r
    ..add((14, 7))
    ..add((14, 8));
  for (var x = 13; x >= 9; x--) {
    r.add((x, 8));
  }
  for (var y = 9; y <= 14; y++) {
    r.add((8, y));
  }
  r
    ..add((7, 14))
    ..add((6, 14));
  for (var y = 13; y >= 9; y--) {
    r.add((6, y));
  }
  for (var x = 5; x >= 0; x--) {
    r.add((x, 8));
  }
  r
    ..add((0, 7))
    ..add((0, 6));
  return r;
}

/// Home column cells per player (5 cells, in walking order).
const List<List<(int, int)>> homeColumns = [
  [(1, 7), (2, 7), (3, 7), (4, 7), (5, 7)], // red
  [(7, 1), (7, 2), (7, 3), (7, 4), (7, 5)], // green
  [(13, 7), (12, 7), (11, 7), (10, 7), (9, 7)], // yellow
  [(7, 13), (7, 12), (7, 11), (7, 10), (7, 9)], // blue
];

/// Center of a token's cell, in board cell units (0..15).
Offset ludoTokenPos(int player, int tokenIdx, int p) {
  if (p == -1) {
    const origin = [Offset(0, 0), Offset(9, 0), Offset(9, 9), Offset(0, 9)];
    const slot = [Offset(2, 2), Offset(4, 2), Offset(2, 4), Offset(4, 4)];
    return origin[player] + slot[tokenIdx];
  }
  if (p <= 50) {
    final c = ringCells[(playerStart[player] + p) % ringLength];
    return Offset(c.$1 + 0.5, c.$2 + 0.5);
  }
  if (p <= 55) {
    final c = homeColumns[player][p - 51];
    return Offset(c.$1 + 0.5, c.$2 + 0.5);
  }
  const d = [Offset(-.3, 0), Offset(0, -.3), Offset(.3, 0), Offset(0, .3)];
  return const Offset(7.5, 7.5) + d[player];
}

class MoveOutcome {
  const MoveOutcome({
    required this.captured,
    required this.reachedHome,
    required this.extraTurn,
  });
  final bool captured;
  final bool reachedHome;
  final bool extraTurn;
}

/// Game variants (same board, different goals).
enum LudoMode {
  /// Bring all four tokens home.
  classic('Classic', 'All 4 tokens home'),

  /// First capture wins the game.
  oneKill('1 Kill Win', 'First capture wins'),

  /// Only 2 tokens each; bring both home.
  quick('Quick', '2 tokens each, race home'),

  /// A 1 or a 6 brings a token out of base.
  popular('Popular', 'A 1 or a 6 leaves base'),

  /// No safe stars: only start squares protect you.
  risky('Risky', 'Stars are not safe');

  const LudoMode(this.label, this.blurb);
  final String label;
  final String blurb;

  int get tokenCount => this == quick ? 2 : 4;
}

class LudoGame {
  /// [active] = player ids (0-3) in turn order.
  LudoGame(this.active, {this.mode = LudoMode.classic})
      : assert(active.length >= 2 && active.length <= 4),
        tokens = List.generate(4, (_) => List.filled(4, -1));

  final List<int> active;
  final List<List<int>> tokens;
  final LudoMode mode;

  int get tokenCount => mode.tokenCount;

  int turnIdx = 0;
  int? dice;
  int sixes = 0;
  int? winner;

  int get current => active[turnIdx];

  /// Ring index of a token, or null if in base / home column / home.
  int? ringIndex(int player, int p) =>
      (p >= 0 && p <= 50) ? (playerStart[player] + p) % ringLength : null;

  int tokensHome(int player) => tokens[player]
      .take(tokenCount)
      .where((p) => p == homeProgress)
      .length;

  /// Records a roll. Returns true if it was a third six in a row: the turn is
  /// forfeited and already passed to the next player.
  bool registerRoll(int d) {
    dice = d;
    if (d == 6) {
      sixes++;
      if (sixes >= 3) {
        nextTurn();
        return true;
      }
    } else {
      sixes = 0;
    }
    return false;
  }

  void nextTurn() {
    sixes = 0;
    dice = null;
    turnIdx = (turnIdx + 1) % active.length;
  }

  /// Whether ring index [ri] protects a token from capture in this mode.
  bool isSafe(int ri) => mode == LudoMode.risky
      ? playerStart.contains(ri)
      : safeRing.contains(ri);

  /// Token indices the current player may move with [d].
  List<int> legalMoves(int d) {
    final res = <int>[];
    final t = tokens[current];
    for (var i = 0; i < tokenCount; i++) {
      final p = t[i];
      if (p == homeProgress) continue;
      if (p == -1) {
        if (d == 6 || (d == 1 && mode == LudoMode.popular)) res.add(i);
      } else if (p + d <= homeProgress) {
        res.add(i);
      }
    }
    return res;
  }

  /// Progress values the token passes through (for step animation).
  List<int> pathFor(int tokenIdx, int d) {
    final p = tokens[current][tokenIdx];
    if (p == -1) return [0];
    return [for (var s = 1; s <= d; s++) p + s];
  }

  void setProgress(int tokenIdx, int p) => tokens[current][tokenIdx] = p;

  /// Call after the token reached its final cell: handles capture, home,
  /// win, extra turn and passing the turn.
  MoveOutcome finishMove(int tokenIdx, int d) {
    final p = tokens[current][tokenIdx];
    var captured = false;

    final ri = ringIndex(current, p);
    if (ri != null && !isSafe(ri)) {
      for (final pl in active) {
        if (pl == current) continue;
        for (var j = 0; j < 4; j++) {
          if (ringIndex(pl, tokens[pl][j]) == ri) {
            tokens[pl][j] = -1;
            captured = true;
          }
        }
      }
    }

    final home = p == homeProgress;
    if (tokens[current].take(tokenCount).every((x) => x == homeProgress)) {
      winner = current;
    }
    if (captured && mode == LudoMode.oneKill) winner = current;

    final extra = winner == null && (d == 6 || captured || home);
    if (!extra) {
      nextTurn();
    } else {
      dice = null;
    }
    return MoveOutcome(captured: captured, reachedHome: home, extraTurn: extra);
  }

  /// True if an opponent token is 1-6 cells behind ring index [ri].
  bool inDanger(int ri, int forPlayer) {
    if (isSafe(ri)) return false;
    for (final pl in active) {
      if (pl == forPlayer) continue;
      for (final q in tokens[pl]) {
        final qi = ringIndex(pl, q);
        if (qi == null) continue;
        final gap = (ri - qi) % ringLength;
        if (gap >= 1 && gap <= 6) return true;
      }
    }
    return false;
  }
}

final _botRng = Random();

/// Picks a token for the bot among [moves].
/// [level]: 0 easy (often random), 1 normal, 2 hard (sharper, no luck).
int chooseBotMove(LudoGame g, List<int> moves, int d, {int level = 1}) {
  if (level == 0 && moves.length > 1 && _botRng.nextDouble() < .55) {
    return moves[_botRng.nextInt(moves.length)];
  }
  final hard = level >= 2;
  var best = moves.first;
  var bestScore = double.negativeInfinity;
  final me = g.current;

  for (final i in moves) {
    final p = g.tokens[me][i];
    final np = p == -1 ? 0 : p + d;
    var score = np * 0.3;

    if (np == homeProgress) score += 100;
    if (p == -1) score += 60;
    if (np >= 51 && np < homeProgress) score += 40;

    final ri = g.ringIndex(me, np);
    if (ri != null) {
      if (g.isSafe(ri)) score += 25;
      // Capture?
      if (!g.isSafe(ri)) {
        for (final pl in g.active) {
          if (pl == me) continue;
          for (final q in g.tokens[pl]) {
            if (g.ringIndex(pl, q) == ri) score += (hard ? 110 : 80) + q * 0.5;
          }
        }
      }
      if (g.inDanger(ri, me)) score -= hard ? 35 : 20;
    }
    // Reward escaping a currently dangerous cell.
    final cur = g.ringIndex(me, p);
    if (cur != null && g.inDanger(cur, me)) score += hard ? 45 : 30;

    score += _botRng.nextDouble() * (hard ? 0.05 : 0.5); // tie-break
    if (score > bestScore) {
      bestScore = score;
      best = i;
    }
  }
  return best;
}
