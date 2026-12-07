import 'dart:math';

import '../games/ludo/ludo_engine.dart';
import 'online_host.dart';

/// Player color ids used for a game of [n] players (same as offline play).
List<int> seatIdsFor(int n) => switch (n) {
  2 => [0, 2],
  3 => [0, 1, 2],
  _ => [0, 1, 2, 3],
};

/// What a client sees of an online Ludo game. Plain data, no rules.
class LudoNetState {
  LudoNetState({
    required this.seq,
    required this.ids,
    required this.uids,
    required this.turnIdx,
    required this.dice,
    required this.tokens,
    required this.winner,
    required this.phase,
    required this.movable,
    required this.ev,
  });

  final int seq;
  final List<int> ids;
  final List<String> uids;
  final int turnIdx;
  final int dice; // 0 = none
  final List<List<int>> tokens; // [player id][token]
  final int winner; // -1 = none
  final String phase; // 'roll' | 'move'
  final List<int> movable;
  final Map<String, dynamic>? ev;

  int get current => ids[turnIdx];
  String get currentUid => uids[turnIdx];

  static LudoNetState fromMap(Map<String, dynamic> m) {
    final flat = (m['tokens'] as List).cast<int>();
    return LudoNetState(
      seq: m['seq'] as int,
      ids: (m['ids'] as List).cast<int>(),
      uids: (m['uids'] as List).cast<String>(),
      turnIdx: m['turnIdx'] as int,
      dice: m['dice'] as int,
      tokens: [for (var p = 0; p < 4; p++) flat.sublist(p * 4, p * 4 + 4)],
      winner: m['winner'] as int,
      phase: m['phase'] as String,
      movable: (m['movable'] as List).cast<int>(),
      ev: (m['ev'] as Map?)?.cast<String, dynamic>(),
    );
  }
}

/// The referee. Runs on the room host's phone: it owns the real game, rolls
/// the dice and validates every move request from players.
class LudoHost implements OnlineHost {
  LudoHost(this.uids, {Random? rng})
    : ids = seatIdsFor(uids.length),
      _rng = rng ?? Random.secure() {
    game = LudoGame(ids);
  }

  /// Rebuilds the referee from a published state (the host rejoined after
  /// closing the app).
  LudoHost.restore(Map<String, dynamic> m, {Random? rng})
    : uids = (m['uids'] as List).cast<String>().toList(),
      ids = (m['ids'] as List).cast<int>().toList(),
      _rng = rng ?? Random.secure() {
    game = LudoGame(ids);
    final flat = (m['tokens'] as List).cast<int>();
    for (var p = 0; p < 4; p++) {
      for (var i = 0; i < 4; i++) {
        game.tokens[p][i] = flat[p * 4 + i];
      }
    }
    game.turnIdx = m['turnIdx'] as int;
    game.dice = (m['dice'] as int) == 0 ? null : m['dice'] as int;
    game.sixes = (m['sixes'] as int?) ?? 0;
    game.winner = (m['winner'] as int) < 0 ? null : m['winner'] as int;
    phase = m['phase'] as String;
    movable = (m['movable'] as List).cast<int>().toList();
    seq = m['seq'] as int;
  }

  final List<String> uids; // one per seat, host first
  final List<int> ids;
  final Random _rng;
  late final LudoGame game;

  /// Timeouts in a row per player. Reaching [maxIdleTurns] removes the player.
  final Map<String, int> _idle = {};

  @override
  int seq = 0;
  String phase = 'roll';
  List<int> movable = [];
  Map<String, dynamic>? _ev;

  @override
  String get currentUid => uids[game.turnIdx];
  @override
  bool get finished => game.winner != null;

  /// Players still in the game (for tests and the screen).
  List<String> get uidsStillInGame => List.unmodifiable(uids);

  /// The state clients should see.
  @override
  Map<String, dynamic> toMap() => {
    'seq': seq,
    'ids': [...ids],
    'uids': [...uids],
    'turnIdx': game.turnIdx,
    'sixes': game.sixes,
    'dice': game.dice ?? 0,
    'tokens': [for (final t in game.tokens) ...t],
    'winner': game.winner ?? -1,
    'phase': phase,
    'movable': movable,
    'ev': _ev,
  };

  /// A player asked to roll or to move a token. Returns the new state, or null
  /// if the request is not allowed right now.
  @override
  Map<String, dynamic>? onAction(String uid, String type, [int token = -1]) {
    if (finished) return null;
    if (type == 'leave') return removePlayer(uid);
    if (uid != currentUid) return null;
    _idle.remove(uid); // a real action: the player is still here
    if (type == 'roll' && phase == 'roll') return _roll();
    if (type == 'move' && phase == 'move' && movable.contains(token)) {
      return _move(token, game.dice!, auto: false);
    }
    return null;
  }

  /// The current player ran out of time: play for them.
  @override
  Map<String, dynamic>? onTimeout() {
    if (finished) return null;
    final u = currentUid;
    if (!isBotUid(u)) {
      _idle[u] = (_idle[u] ?? 0) + 1;
      if (_idle[u]! >= maxIdleTurns) return removePlayer(u, reason: 'inactive');
    }
    if (phase == 'roll') return _roll(timedOut: true);
    return _move(
      chooseBotMove(game, movable, game.dice!),
      game.dice!,
      auto: true,
    );
  }

  Map<String, dynamic> _roll({bool timedOut = false}) {
    final who = game.current;
    final d = _rng.nextInt(6) + 1;
    _ev = {'k': 'roll', 'p': who, 'd': d, if (timedOut) 'timeout': true};

    if (game.registerRoll(d)) {
      // Third six: turn already passed on.
      _ev!['note'] = 'triple';
      return _publish('roll', []);
    }
    final moves = game.legalMoves(d);
    if (moves.isEmpty) {
      game.nextTurn();
      _ev!['note'] = 'nomove';
      return _publish('roll', []);
    }
    final cur = game.tokens[who];
    final allSame = moves.map((i) => cur[i]).toSet().length == 1;
    if (moves.length == 1 || allSame) {
      return _move(moves.first, d, auto: true, keepEvent: true);
    }
    return _publish('move', moves);
  }

  Map<String, dynamic> _move(
    int token,
    int d, {
    required bool auto,
    bool keepEvent = false,
  }) {
    final who = game.current;
    final from = game.tokens[who][token];
    final path = game.pathFor(token, d);
    game.setProgress(token, path.last);
    final out = game.finishMove(token, d);
    final ev = keepEvent ? _ev! : (_ev = {'k': 'move', 'p': who, 'd': d});
    ev
      ..['t'] = token
      ..['from'] = from
      ..['to'] = path.last
      ..['cap'] = out.captured
      ..['home'] = out.reachedHome;
    return _publish('roll', []);
  }

  /// Takes a player out of the game (they left, or stopped playing). If only
  /// one player remains, that player wins.
  Map<String, dynamic>? removePlayer(String uid, {String reason = 'left'}) {
    final i = uids.indexOf(uid);
    if (i < 0 || finished) return null;
    final color = ids[i];
    game.tokens[color].fillRange(0, 4, -1);
    final wasCurrent = i == game.turnIdx;
    uids.removeAt(i);
    ids.removeAt(i); // same list the game uses for its turn order
    _idle.remove(uid);
    _ev = {'k': 'left', 'p': color, 'uid': uid, 'why': reason};

    if (ids.length == 1) {
      game.turnIdx = 0;
      game.dice = null;
      game.winner = ids.first;
      return _publish('roll', []);
    }
    if (i < game.turnIdx) {
      game.turnIdx--;
    } else if (wasCurrent) {
      game.turnIdx %= ids.length;
      game.dice = null;
      game.sixes = 0;
      return _publish('roll', []);
    }
    return _publish(phase, movable);
  }

  Map<String, dynamic> _publish(String nextPhase, List<int> nextMovable) {
    phase = nextPhase;
    movable = nextMovable;
    seq++;
    return toMap();
  }

  /// Initial state (before anyone has rolled).
  @override
  Map<String, dynamic> start() {
    _ev = null;
    return _publish('roll', []);
  }
}
