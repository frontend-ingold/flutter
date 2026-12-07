// Snakes & Ladders rules (pure Dart, no UI). Squares are 1..100; 0 = off board.

/// Snake head -> tail.
const Map<int, int> snakes = {
  16: 6,
  47: 26,
  49: 11,
  56: 53,
  62: 19,
  64: 60,
  87: 24,
  93: 73,
  95: 75,
  98: 78,
};

/// Ladder bottom -> top.
const Map<int, int> ladders = {
  1: 38,
  4: 14,
  9: 31,
  21: 42,
  28: 84,
  36: 44,
  51: 67,
  71: 91,
  80: 100,
};

enum JumpKind { none, ladder, snake }

class RollResult {
  const RollResult({
    required this.player,
    required this.from,
    required this.to,
    required this.landed,
    required this.kind,
    required this.extraTurn,
    required this.won,
  });

  final int player;
  final int from;

  /// Square reached by walking (before any snake/ladder).
  final int to;

  /// Final square after a snake/ladder (same as [to] if none).
  final int landed;
  final JumpKind kind;
  final bool extraTurn;
  final bool won;

  bool get moved => to != from;
}

class SnakeGame {
  SnakeGame(int playerCount)
      : assert(playerCount >= 2 && playerCount <= 4),
        // Growable so an online player can be removed mid-game.
        pos = List.filled(playerCount, 0, growable: true);

  final List<int> pos;
  int turn = 0;
  int? winner;

  int get players => pos.length;

  /// Applies a roll of [d] for the current player and passes the turn
  /// (a 6 gives another turn). Needs an exact roll to land on 100.
  RollResult applyRoll(int d) {
    final player = turn;
    final from = pos[player];
    var to = from + d;
    if (to > 100) to = from; // overshoot: stay

    var landed = to;
    var kind = JumpKind.none;
    if (ladders.containsKey(to)) {
      landed = ladders[to]!;
      kind = JumpKind.ladder;
    } else if (snakes.containsKey(to)) {
      landed = snakes[to]!;
      kind = JumpKind.snake;
    }

    pos[player] = landed;
    final won = landed == 100;
    if (won) winner = player;

    final extra = !won && d == 6;
    if (!extra && !won) turn = (turn + 1) % players;

    return RollResult(
      player: player,
      from: from,
      to: to,
      landed: landed,
      kind: kind,
      extraTurn: extra,
      won: won,
    );
  }
}

/// Grid cell (col, row-from-bottom) of square [n] (1..100), zig-zag layout.
(int, int) squareCell(int n) {
  final r = (n - 1) ~/ 10;
  final c = (n - 1) % 10;
  return (r.isEven ? c : 9 - c, r);
}
