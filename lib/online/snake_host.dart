import 'dart:math';

import '../games/snakes/snake_engine.dart';
import 'ludo_host.dart' show seatIdsFor;
import 'online_host.dart';

/// What a client sees of an online Snakes & Ladders game.
class SnakeNetState {
  SnakeNetState({
    required this.seq,
    required this.ids,
    required this.uids,
    required this.turnIdx,
    required this.dice,
    required this.pos,
    required this.winner,
    required this.ev,
  });

  final int seq;
  final List<int> ids;
  final List<String> uids;
  final int turnIdx;
  final int dice; // 0 = none yet
  final List<int> pos; // square per seat (0 = not started)
  final int winner; // color id, or -1
  final Map<String, dynamic>? ev;

  int get current => ids[turnIdx];
  String get currentUid => uids[turnIdx];

  /// Square per color id.
  Map<int, int> get byColor => {
    for (var i = 0; i < ids.length; i++) ids[i]: pos[i],
  };

  static SnakeNetState fromMap(Map<String, dynamic> m) => SnakeNetState(
    seq: m['seq'] as int,
    ids: (m['ids'] as List).cast<int>(),
    uids: (m['uids'] as List).cast<String>(),
    turnIdx: m['turnIdx'] as int,
    dice: m['dice'] as int,
    pos: (m['pos'] as List).cast<int>(),
    winner: m['winner'] as int,
    ev: (m['ev'] as Map?)?.cast<String, dynamic>(),
  );
}

class SnakeHost implements OnlineHost {
  SnakeHost(this.uids, {Random? rng})
    : ids = seatIdsFor(uids.length),
      game = SnakeGame(uids.length),
      _rng = rng ?? Random.secure();

  /// Rebuilds the referee from a published state (the host rejoined after
  /// closing the app).
  SnakeHost.restore(Map<String, dynamic> m, {Random? rng})
    : uids = (m['uids'] as List).cast<String>().toList(),
      ids = (m['ids'] as List).cast<int>().toList(),
      game = SnakeGame((m['uids'] as List).length),
      _rng = rng ?? Random.secure() {
    game.pos.setAll(0, (m['pos'] as List).cast<int>());
    game.turn = m['turnIdx'] as int;
    _dice = m['dice'] as int;
    _winnerColor = m['winner'] as int;
    seq = m['seq'] as int;
  }

  final List<String> uids; // one per seat, host first
  final List<int> ids;
  final SnakeGame game;
  final Random _rng;

  final Map<String, int> _idle = {};
  @override
  int seq = 0;
  int _dice = 0;
  int _winnerColor = -1;
  Map<String, dynamic>? _ev;

  @override
  String get currentUid => uids[game.turn];

  @override
  bool get finished => _winnerColor >= 0;

  @override
  Map<String, dynamic> toMap() => {
    'seq': seq,
    'ids': [...ids],
    'uids': [...uids],
    'turnIdx': game.turn,
    'dice': _dice,
    'pos': [...game.pos],
    'winner': _winnerColor,
    'ev': _ev,
  };

  @override
  Map<String, dynamic> start() {
    _ev = null;
    return _publish();
  }

  @override
  Map<String, dynamic>? onAction(String uid, String type, [int token = -1]) {
    if (finished) return null;
    if (type == 'leave') return removePlayer(uid);
    if (uid != currentUid || type != 'roll') return null;
    _idle.remove(uid);
    return _roll();
  }

  @override
  Map<String, dynamic>? onTimeout() {
    if (finished) return null;
    final u = currentUid;
    if (!isBotUid(u)) {
      _idle[u] = (_idle[u] ?? 0) + 1;
      if (_idle[u]! >= maxIdleTurns) return removePlayer(u, reason: 'inactive');
    }
    return _roll(timedOut: true);
  }

  Map<String, dynamic> _roll({bool timedOut = false}) {
    final d = _rng.nextInt(6) + 1;
    final color = ids[game.turn];
    final r = game.applyRoll(d);
    _dice = d;
    if (r.won) _winnerColor = color;
    _ev = {
      'k': 'roll',
      'p': color,
      'd': d,
      'from': r.from,
      'to': r.to,
      'landed': r.landed,
      'kind': r.kind.index, // 0 none, 1 ladder, 2 snake
      'won': r.won,
      if (timedOut) 'timeout': true,
    };
    return _publish();
  }

  /// Takes a player out of the game (they left, or stopped playing). If only
  /// one player remains, that player wins.
  Map<String, dynamic>? removePlayer(String uid, {String reason = 'left'}) {
    final i = uids.indexOf(uid);
    if (i < 0 || finished) return null;
    final color = ids[i];
    final wasCurrent = i == game.turn;
    uids.removeAt(i);
    ids.removeAt(i);
    game.pos.removeAt(i);
    _idle.remove(uid);
    _ev = {'k': 'left', 'p': color, 'uid': uid, 'why': reason};

    if (ids.length == 1) {
      game.turn = 0;
      _winnerColor = ids.first;
    } else if (i < game.turn) {
      game.turn--;
    } else if (wasCurrent) {
      game.turn %= ids.length;
    }
    return _publish();
  }

  Map<String, dynamic> _publish() {
    seq++;
    return toMap();
  }
}
