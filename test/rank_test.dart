import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/core/app_state.dart';
import 'package:ludo_snake/core/rank.dart';
import 'package:ludo_snake/models/player_setup.dart';

void main() {
  test('tiers map from rank points', () {
    expect(tierFor(0).name, 'Bronze');
    expect(tierFor(99).name, 'Bronze');
    expect(tierFor(100).name, 'Silver');
    expect(tierFor(2500).name, 'Legend');
    expect(tierProgress(2500), 1);
    expect(tierProgress(150), closeTo(.33, .01));
  });

  test('win gains, loss loses, never below zero', () {
    final s = AppState();
    final w = s.recordResult(GameKind.ludo, won: true);
    expect(w.delta, 20);
    expect(s.rankPoints, 20);
    s.recordResult(GameKind.ludo, won: false, online: true);
    expect(s.rankPoints, 5);
    s.recordResult(GameKind.ludo, won: false, online: true);
    expect(s.rankPoints, 0);
  });

  test('first promotion gives gems once', () {
    final s = AppState()..rankPoints = 90;
    final up = s.recordResult(GameKind.snakes, won: true); // 110 -> Silver
    expect(up.promoted, isTrue);
    expect(up.gems, 10);
    s.rankPoints = 95; // drop back and climb again: no second reward
    final again = s.recordResult(GameKind.snakes, won: true);
    expect(again.promoted, isTrue);
    expect(again.gems, 0);
  });
}
