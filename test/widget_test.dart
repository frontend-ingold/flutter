import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/games/ludo/ludo_engine.dart';
import 'package:ludo_snake/games/snakes/snake_engine.dart';

void main() {
  group('Ludo board geometry', () {
    test('ring has 52 unique cells, adjacent cells are neighbours', () {
      expect(ringCells.length, ringLength);
      expect(ringCells.toSet().length, ringLength);
      for (var i = 0; i < ringLength; i++) {
        final a = ringCells[i];
        final b = ringCells[(i + 1) % ringLength];
        // Neighbours, allowing the 4 diagonal corner transitions of a real board.
        final dx = (a.$1 - b.$1).abs();
        final dy = (a.$2 - b.$2).abs();
        expect(dx <= 1 && dy <= 1 && (dx + dy) >= 1, isTrue,
            reason: 'cells $i and ${i + 1} must touch');
      }
    });

    test('each home column starts next to its ring entry cell', () {
      for (var pl = 0; pl < 4; pl++) {
        final entry = ringCells[(playerStart[pl] + 50) % ringLength];
        final first = homeColumns[pl].first;
        final dist = (entry.$1 - first.$1).abs() + (entry.$2 - first.$2).abs();
        expect(dist, 1, reason: 'player $pl');
        for (var k = 0; k < 4; k++) {
          final a = homeColumns[pl][k];
          final b = homeColumns[pl][k + 1];
          expect((a.$1 - b.$1).abs() + (a.$2 - b.$2).abs(), 1);
        }
        // Column cells are never ring cells.
        for (final c in homeColumns[pl]) {
          expect(ringCells.contains(c), isFalse);
        }
      }
    });
  });

  group('Ludo rules', () {
    test('needs a 6 to leave base', () {
      final g = LudoGame([0, 1]);
      expect(g.legalMoves(3), isEmpty);
      expect(g.legalMoves(6).length, 4);
    });

    test('cannot overshoot home; exact roll needed', () {
      final g = LudoGame([0, 1]);
      g.tokens[0][0] = 54;
      expect(g.legalMoves(2), contains(0)); // 54 + 2 = 56 = home
      expect(g.legalMoves(3), isNot(contains(0))); // would overshoot
    });

    test('capture sends opponent token to base, grants extra turn', () {
      final g = LudoGame([0, 1]);
      // Red token moves to p=5 -> ring 5. Green token on ring 5:
      // green start 13, p = (5 - 13) mod 52 = 44.
      g.tokens[0][0] = 3;
      g.tokens[1][0] = 44;
      g.setProgress(0, 5);
      final out = g.finishMove(0, 2);
      expect(out.captured, isTrue);
      expect(out.extraTurn, isTrue);
      expect(g.tokens[1][0], -1);
      expect(g.current, 0);
    });

    test('no capture on a safe cell', () {
      final g = LudoGame([0, 1]);
      // Ring 8 is a star. Green p for ring 8 = (8 - 13) mod 52 = 47.
      g.tokens[1][0] = 47;
      g.tokens[0][0] = 8;
      final out = g.finishMove(0, 3);
      expect(out.captured, isFalse);
      expect(g.tokens[1][0], 47);
      expect(g.current, 1); // turn passed
    });

    test('three sixes forfeit the turn', () {
      final g = LudoGame([0, 1]);
      expect(g.registerRoll(6), isFalse);
      expect(g.registerRoll(6), isFalse);
      expect(g.registerRoll(6), isTrue);
      expect(g.current, 1);
    });

    test('winning when all four tokens are home', () {
      final g = LudoGame([0, 1]);
      g.tokens[0] = [56, 56, 56, 55];
      g.setProgress(3, 56);
      final out = g.finishMove(3, 1);
      expect(out.reachedHome, isTrue);
      expect(g.winner, 0);
    });

    test('bot always picks a legal move', () {
      final g = LudoGame([0, 1, 2, 3]);
      g.tokens[0] = [-1, 10, 30, 56];
      for (var d = 1; d <= 6; d++) {
        final moves = g.legalMoves(d);
        if (moves.isEmpty) continue;
        expect(moves, contains(chooseBotMove(g, moves, d)));
      }
    });
  });

  group('Snakes & Ladders rules', () {
    test('ladder climbs and snake slides', () {
      final g = SnakeGame(2);
      var r = g.applyRoll(1); // 0 -> 1 -> ladder to 38
      expect(r.kind, JumpKind.ladder);
      expect(g.pos[0], 38);
      g.pos[1] = 12;
      r = g.applyRoll(4); // 12 -> 16 -> snake to 6
      expect(r.kind, JumpKind.snake);
      expect(g.pos[1], 6);
    });

    test('exact roll needed for 100 and winner is set', () {
      final g = SnakeGame(2);
      g.pos[0] = 97;
      g.applyRoll(5); // overshoot: stays
      expect(g.pos[0], 97);
      expect(g.winner, isNull);
      g.pos[0] = 97;
      g.turn = 0;
      final r = g.applyRoll(3);
      expect(r.won, isTrue);
      expect(g.winner, 0);
    });

    test('rolling a six gives another turn', () {
      final g = SnakeGame(2);
      g.pos[0] = 10;
      final r = g.applyRoll(6);
      expect(r.extraTurn, isTrue);
      expect(g.turn, 0);
    });

    test('square cells zig-zag correctly', () {
      expect(squareCell(1), (0, 0));
      expect(squareCell(10), (9, 0));
      expect(squareCell(11), (9, 1));
      expect(squareCell(20), (0, 1));
      expect(squareCell(100), (0, 9));
    });

    test('no snake or ladder shares a square', () {
      for (final k in snakes.keys) {
        expect(ladders.containsKey(k), isFalse);
      }
    });
  });
}
