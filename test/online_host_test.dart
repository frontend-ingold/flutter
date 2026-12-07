import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/online/ludo_host.dart';

void main() {
  restoreTests();
  botAndRematchTests();
  test('only the current player can roll, and only once per turn', () {
    final h = LudoHost(['a', 'b'], rng: Random(1));
    h.start();
    expect(h.onAction('b', 'roll'), isNull); // not b's turn
    expect(h.onAction('a', 'move', 0), isNull); // must roll first
    expect(h.onAction('a', 'roll'), isNotNull);
  });

  test('seq increases with every published state', () {
    final h = LudoHost(['a', 'b'], rng: Random(2));
    var last = h.start()['seq'] as int;
    for (var i = 0; i < 20 && !h.finished; i++) {
      final m = h.onTimeout()!;
      expect(m['seq'] as int, greaterThan(last));
      last = m['seq'] as int;
    }
  });

  test('state round-trips through LudoNetState', () {
    final h = LudoHost(['a', 'b', 'c'], rng: Random(3));
    h.start();
    final map = h.onTimeout()!;
    final s = LudoNetState.fromMap(map);
    expect(s.ids, [0, 1, 2]);
    expect(s.uids, ['a', 'b', 'c']);
    expect(s.tokens.length, 4);
    expect(s.tokens[0].length, 4);
    expect(s.seq, map['seq']);
  });

  test('a bad move choice is rejected when choosing a token', () {
    // Search seeds for a roll that leaves the player a choice.
    for (var seed = 0; seed < 400; seed++) {
      final h = LudoHost(['a', 'b'], rng: Random(seed));
      h.start();
      for (var i = 0; i < 60 && !h.finished; i++) {
        if (h.phase == 'move') {
          final bad = [0, 1, 2, 3].firstWhere((t) => !h.movable.contains(t),
              orElse: () => -1);
          if (bad != -1) {
            expect(h.onAction(h.currentUid, 'move', bad), isNull);
          }
          expect(h.onAction(h.currentUid, 'move', h.movable.first), isNotNull);
          return;
        }
        h.onTimeout();
      }
    }
    fail('never reached a token choice');
  });

  test('full games finish with a winner and a valid final state', () {
    for (var seed = 0; seed < 25; seed++) {
      final n = 2 + seed % 3;
      final h = LudoHost([for (var i = 0; i < n; i++) 'u$i'], rng: Random(seed));
      h.start();
      var guard = 0;
      while (!h.finished && guard++ < 20000) {
        // Play like real players: roll, then pick a token when asked.
        var m = h.onAction(h.currentUid, 'roll')!;
        if (h.phase == 'move') {
          m = h.onAction(h.currentUid, 'move', h.movable.first)!;
        }
        final s = LudoNetState.fromMap(m);
        for (final p in s.ids) {
          for (final t in s.tokens[p]) {
            expect(t, inInclusiveRange(-1, 56));
          }
        }
      }
      expect(h.finished, isTrue, reason: 'seed $seed did not finish');
      final w = h.game.winner!;
      expect(h.game.tokens[w].every((t) => t == 56), isTrue);
      expect(h.onAction(h.currentUid, 'roll'), isNull); // game over
    }
  });

  test('move events describe the token that moved', () {
    final h = LudoHost(['a', 'b'], rng: Random(5));
    h.start();
    var sawMove = false;
    for (var i = 0; i < 200 && !sawMove; i++) {
      final m = h.onTimeout()!;
      final ev = m['ev'] as Map<String, dynamic>;
      if (ev.containsKey('t')) {
        sawMove = true;
        final to = ev['to'] as int;
        final from = ev['from'] as int;
        expect(to, from == -1 ? 0 : from + (ev['d'] as int));
        final s = LudoNetState.fromMap(m);
        // Unless it was captured later, the mover's token is at 'to'.
        expect(s.tokens[ev['p'] as int][ev['t'] as int], to);
      }
    }
    expect(sawMove, isTrue);
  });

  group('leaving', () {
    test('in a 2-player game the other player wins', () {
      final h = LudoHost(['a', 'b'], rng: Random(1));
      h.start();
      final m = h.onAction('b', 'leave')!; // not b's turn: leaving still works
      final s = LudoNetState.fromMap(m);
      expect(s.winner, 0); // a is red (id 0)
      expect(s.ev!['k'], 'left');
      expect(s.ids, [0]);
      expect(h.finished, isTrue);
      expect(h.onAction('a', 'roll'), isNull);
    });

    test('in a 3-player game the game goes on without them', () {
      final h = LudoHost(['a', 'b', 'c'], rng: Random(1));
      h.start();
      final m = h.onAction('b', 'leave')!;
      final s = LudoNetState.fromMap(m);
      expect(s.uids, ['a', 'c']);
      expect(s.ids, [0, 2]);
      expect(s.winner, -1);
      expect(s.tokens[1], [-1, -1, -1, -1]);
      expect(h.onAction('b', 'roll'), isNull); // removed players can't act
      expect(h.onAction('a', 'roll'), isNotNull);
    });

    test('when the current player leaves, the turn passes on', () {
      final h = LudoHost(['a', 'b', 'c'], rng: Random(1));
      h.start();
      expect(h.currentUid, 'a');
      final s = LudoNetState.fromMap(h.onAction('a', 'leave')!);
      expect(s.uids, ['b', 'c']);
      expect(s.currentUid, 'b');
      expect(s.phase, 'roll');
    });

    test('a player who is not in the game cannot leave it', () {
      final h = LudoHost(['a', 'b'], rng: Random(1));
      h.start();
      expect(h.onAction('zzz', 'leave'), isNull);
    });

    test('three timeouts in a row remove the player', () {
      final h = LudoHost(['a', 'b'], rng: Random(7));
      h.start();
      // Keep timing out whoever is up; a is removed or b is, never both.
      Map<String, dynamic>? last;
      for (var i = 0; i < 100 && !h.finished; i++) {
        last = h.onTimeout();
      }
      expect(h.finished, isTrue);
      expect((last!['ev'] as Map)['why'], 'inactive');
    });

    test('a real action resets the idle count', () {
      final h = LudoHost(['a', 'b'], rng: Random(3));
      h.start();
      // Only ever timeout 'a'; b keeps acting. a is removed after 3 in a row.
      var removed = false;
      for (var i = 0; i < 200 && !h.finished; i++) {
        final cur = h.currentUid;
        Map<String, dynamic>? m;
        if (cur == 'b') {
          m = h.onAction('b', 'roll');
          if (m == null) continue;
          if (h.phase == 'move') h.onAction('b', 'move', h.movable.first);
        } else {
          m = h.onTimeout();
          if (m != null && (m['ev'] as Map?)?['k'] == 'left') removed = true;
        }
      }
      expect(removed, isTrue);
      expect(h.finished, isTrue);
    });
  });
}

void restoreTests() {
  group('restoring a host', () {
    test('Ludo: a restored host continues the same game', () {
      final a = LudoHost(['a', 'b', 'c'], rng: Random(11));
      a.start();
      for (var i = 0; i < 40 && !a.finished; i++) {
        a.onAction(a.currentUid, 'roll');
        if (a.phase == 'move') a.onAction(a.currentUid, 'move', a.movable.first);
      }
      final saved = a.toMap();
      final b = LudoHost.restore(saved, rng: Random(1));
      expect(b.toMap()['tokens'], saved['tokens']);
      expect(b.toMap()['turnIdx'], saved['turnIdx']);
      expect(b.toMap()['phase'], saved['phase']);
      expect(b.toMap()['sixes'], saved['sixes']);
      expect(b.currentUid, a.currentUid);
      // The restored host accepts the right player and moves the game on.
      final next = b.onAction(b.currentUid, 'roll');
      expect(next, isNotNull);
      expect(next!['seq'] as int, greaterThan(saved['seq'] as int));
      expect(b.onAction('nobody', 'roll'), isNull);
    });

    test('Ludo: restore keeps a pending token choice', () {
      for (var seed = 0; seed < 300; seed++) {
        final a = LudoHost(['a', 'b'], rng: Random(seed));
        a.start();
        for (var i = 0; i < 80 && !a.finished; i++) {
          a.onAction(a.currentUid, 'roll');
          if (a.phase == 'move') {
            final b = LudoHost.restore(a.toMap());
            expect(b.phase, 'move');
            expect(b.movable, a.movable);
            expect(b.onAction(b.currentUid, 'move', b.movable.first), isNotNull);
            return;
          }
        }
      }
      fail('never reached a token choice');
    });
  });
}

void botAndRematchTests() {
  group('bots and rematch', () {
    test('a computer player is never removed for being idle', () {
      final h = LudoHost(['a', 'bot-1'], rng: Random(9));
      h.start();
      // Auto-play only the bot's turns many times; a (human) acts for real.
      var botTurns = 0;
      for (var i = 0; i < 400 && !h.finished; i++) {
        if (h.currentUid == 'bot-1') {
          final m = h.onTimeout()!;
          botTurns++;
          expect((m['ev'] as Map)['k'], isNot('left'));
        } else {
          h.onAction('a', 'roll');
          if (h.phase == 'move') h.onAction('a', 'move', h.movable.first);
        }
      }
      expect(botTurns, greaterThan(10));
      expect(h.uidsStillInGame, contains('bot-1'));
    });

    test('a rematch host continues the state numbering', () {
      final old = LudoHost(['a', 'b'], rng: Random(2));
      old.start();
      for (var i = 0; i < 30; i++) {
        old.onTimeout();
        if (old.finished) break;
      }
      final fresh = LudoHost(['a', 'b'])..seq = old.seq;
      final m = fresh.start();
      expect(m['seq'] as int, greaterThan(old.seq));
      expect(m['winner'], -1);
      expect((m['tokens'] as List).every((t) => t == -1), isTrue);
    });
  });
}
