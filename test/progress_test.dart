import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/core/app_state.dart';
import 'package:ludo_snake/core/progress.dart';
import 'package:ludo_snake/models/player_setup.dart';

String _day(DateTime d) => d.toIso8601String().substring(0, 10);

void main() {
  test('levels', () {
    expect(levelFor(0), 1);
    expect(levelFor(59), 1);
    expect(levelFor(60), 2);
    expect(levelFor(240), 3);
    expect(xpForLevel(3), 240);
  });

  test('login streak: first claim, no double claim, consecutive and broken', () {
    final s = AppState();
    final r1 = s.claimStreak();
    expect(r1!.coins, 50);
    expect(s.counter('loginRun'), 1);
    expect(s.claimStreak(), isNull); // already claimed today

    // Claimed yesterday: today continues the run.
    s.lastStreakClaim = _day(DateTime.now().subtract(const Duration(days: 1)));
    expect(s.canClaimStreak, isTrue);
    expect(s.nextRun, 2);
    expect(s.claimStreak()!.coins, 75);

    // Missed days: run restarts at 1.
    s.lastStreakClaim = _day(DateTime.now().subtract(const Duration(days: 3)));
    expect(s.shownRun, 0);
    expect(s.nextRun, 1);
  });

  test('day 7 pays the big reward, then the cycle repeats', () {
    expect(streakRewardFor(7).gems, 25);
    expect(streakRewardFor(8).coins, 50);
  });

  test('missions are the same for a day, three of them, and can be paid', () {
    expect(missionsForDay('2026-12-07').map((m) => m.id).toList(),
        missionsForDay('2026-12-07').map((m) => m.id).toList());
    final s = AppState();
    final ms = s.todaysMissions;
    expect(ms.length, 3);
    final m = ms.first;
    expect(s.claimMission(m), isNull); // not done yet
    s.track(m.event, n: m.target);
    expect(s.missionDone(m), isTrue);
    final coins = s.coins;
    expect(s.claimMission(m), isNotNull);
    expect(s.coins, coins + m.coins);
    expect(s.claimMission(m), isNull); // only once
  });

  test('achievements unlock once and pay gems', () {
    final s = AppState();
    final gems = s.gems;
    s.track(Ev.capture, n: 10);
    expect(s.unlocked, contains('captures_10'));
    expect(s.gems, gems + 5);
    s.track(Ev.capture);
    expect(s.gems, gems + 5); // not paid twice
    expect(s.takeNotes().single, contains('Hunter'));
  });

  test('a finished game gives XP, counters and a first-win achievement', () {
    final s = AppState();
    final change = s.recordResult(GameKind.ludo, won: true);
    expect(s.xp, 30);
    expect(s.counter('wins'), 1);
    expect(s.unlocked, contains('first_win'));
    expect(change.notes.any((n) => n.contains('First Victory')), isTrue);
    s.recordResult(GameKind.ludo, won: false);
    expect(s.counter('winStreak'), 0);
    expect(s.counter('bestWinStreak'), 1);
  });

  test('level-up pays coins', () {
    final s = AppState()..xp = 55;
    final coins = s.coins;
    s.recordResult(GameKind.snakes, won: false); // +10 XP -> level 2
    expect(s.level, 2);
    expect(s.coins, coins + 20 /* game */ + 50 /* level 2 */);
  });

  test('rewarded ads are limited per day', () {
    final s = AppState();
    for (var i = 0; i < AppState.adLimitPerDay; i++) {
      expect(s.claimAdReward(), isTrue);
    }
    expect(s.claimAdReward(), isFalse);
    expect(s.adsLeftToday, 0);
  });

  test('new season: reward by tier and rank points halved', () {
    final s = AppState();
    s.adoptCloud({'coins': 0, 'gems': 0, 'rankPoints': 600, 'season': '2020-01'});
    expect(s.season, seasonOf(DateTime.now()));
    expect(s.rankPoints, 300);
    expect(s.gems, 30); // Platinum (index 3) x 10
    expect(s.takeSeasonNote(), contains('Platinum'));
  });

  test('progress survives a save/load round trip', () {
    final a = AppState()
      ..xp = 123
      ..coins = 777
      ..unlocked = {'first_win'};
    a.counters['wins'] = 4;
    final b = AppState()..applyProgress(a.progressMap());
    expect(b.xp, 123);
    expect(b.coins, 777);
    expect(b.counter('wins'), 4);
    expect(b.unlocked, {'first_win'});
  });
}
