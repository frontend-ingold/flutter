import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/online/snake_host.dart';

void main() {
  test('only the current player can roll', () {
    final h = SnakeHost(['a', 'b'], rng: Random(1));
    h.start();
    expect(h.onAction('b', 'roll'), isNull);
    expect(h.onAction('a', 'move', 0), isNull); // not an action in this game
    expect(h.onAction('a', 'roll'), isNotNull);
  });

  test('state round-trips and seq increases', () {
    final h = SnakeHost(['a', 'b', 'c'], rng: Random(2));
    var last = h.start()['seq'] as int;
    final s0 = SnakeNetState.fromMap(h.toMap());
    expect(s0.ids, [0, 1, 2]);
    expect(s0.pos, [0, 0, 0]);
    for (var i = 0; i < 10; i++) {
      final m = h.onAction(h.currentUid, 'roll')!;
      expect(m['seq'] as int, greaterThan(last));
      last = m['seq'] as int;
    }
  });

  test('full games end with a winner on square 100', () {
    for (var seed = 0; seed < 25; seed++) {
      final n = 2 + seed % 3;
      final h = SnakeHost([for (var i = 0; i < n; i++) 'u$i'], rng: Random(seed));
      h.start();
      var guard = 0;
      Map<String, dynamic>? m;
      while (!h.finished && guard++ < 20000) {
        m = h.onAction(h.currentUid, 'roll')!;
        final s = SnakeNetState.fromMap(m);
        for (final p in s.pos) {
          expect(p, inInclusiveRange(0, 100));
        }
      }
      expect(h.finished, isTrue, reason: 'seed $seed did not finish');
      final s = SnakeNetState.fromMap(m!);
      expect(s.winner, isNonNegative);
      expect(s.byColor[s.winner], 100);
      expect(h.onAction(h.currentUid, 'roll'), isNull);
    }
  });

  test('roll events describe the walk and any snake or ladder', () {
    final h = SnakeHost(['a', 'b'], rng: Random(4));
    h.start();
    var sawJump = false;
    for (var i = 0; i < 400 && !h.finished; i++) {
      final m = h.onAction(h.currentUid, 'roll')!;
      final ev = m['ev'] as Map<String, dynamic>;
      final from = ev['from'] as int, to = ev['to'] as int, d = ev['d'] as int;
      expect(to == from || to == from + d, isTrue);
      final s = SnakeNetState.fromMap(m);
      expect(s.byColor[ev['p']], ev['landed']);
      if (ev['kind'] != 0) sawJump = true;
    }
    expect(sawJump, isTrue);
  });

  group('leaving', () {
    test('in a 2-player game the other player wins', () {
      final h = SnakeHost(['a', 'b'], rng: Random(1));
      h.start();
      final s = SnakeNetState.fromMap(h.onAction('b', 'leave')!);
      expect(s.winner, 0);
      expect(s.ev!['k'], 'left');
      expect(h.finished, isTrue);
      expect(h.onAction('a', 'roll'), isNull);
    });

    test('in a 3-player game the game goes on without them', () {
      final h = SnakeHost(['a', 'b', 'c'], rng: Random(1));
      h.start();
      final s = SnakeNetState.fromMap(h.onAction('b', 'leave')!);
      expect(s.uids, ['a', 'c']);
      expect(s.ids, [0, 2]);
      expect(s.pos.length, 2);
      expect(s.winner, -1);
      expect(h.onAction('b', 'roll'), isNull);
      expect(h.onAction('a', 'roll'), isNotNull);
    });

    test('when the current player leaves, the turn passes on', () {
      final h = SnakeHost(['a', 'b', 'c'], rng: Random(1));
      h.start();
      final s = SnakeNetState.fromMap(h.onAction('a', 'leave')!);
      expect(s.uids, ['b', 'c']);
      expect(s.currentUid, 'b');
    });

    test('three timeouts in a row remove the player', () {
      final h = SnakeHost(['a', 'b'], rng: Random(7));
      h.start();
      Map<String, dynamic>? last;
      for (var i = 0; i < 100 && !h.finished; i++) {
        last = h.onTimeout();
      }
      expect(h.finished, isTrue);
      expect((last!['ev'] as Map)['why'], 'inactive');
    });
  });

  test('a restored host continues the same game', () {
    final a = SnakeHost(['a', 'b', 'c'], rng: Random(5));
    a.start();
    for (var i = 0; i < 30 && !a.finished; i++) {
      a.onAction(a.currentUid, 'roll');
    }
    final saved = a.toMap();
    final b = SnakeHost.restore(saved, rng: Random(1));
    expect(b.toMap()['pos'], saved['pos']);
    expect(b.toMap()['turnIdx'], saved['turnIdx']);
    expect(b.currentUid, a.currentUid);
    final next = b.onAction(b.currentUid, 'roll');
    expect(next, isNotNull);
    expect(next!['seq'] as int, greaterThan(saved['seq'] as int));
  });
}
