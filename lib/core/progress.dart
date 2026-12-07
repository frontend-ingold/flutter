import 'dart:math';

/// Things that happen in a game and can move a mission forward.
enum Ev { played, won, ludoWon, snakesWon, online, capture, ladder, home }

// --- levels -----------------------------------------------------------------

/// Level 1 at 0 XP, 2 at 60, 3 at 240, 4 at 540, ...
int levelFor(int xp) => sqrt(xp / 60).floor() + 1;

/// XP needed to reach [level].
int xpForLevel(int level) => 60 * (level - 1) * (level - 1);

/// XP for a finished game.
int xpForGame({required bool won, required bool online}) =>
    10 + (won ? (online ? 30 : 20) : 0);

// --- daily login streak ---------------------------------------------------------

class StreakReward {
  const StreakReward(this.coins, this.gems);
  final int coins, gems;
}

/// Day 1..7 of the streak; the cycle repeats after day 7.
const streakRewards = [
  StreakReward(50, 0),
  StreakReward(75, 0),
  StreakReward(100, 0),
  StreakReward(150, 5),
  StreakReward(200, 0),
  StreakReward(300, 10),
  StreakReward(500, 25),
];

/// Reward for being on consecutive-day number [run] (1-based).
StreakReward streakRewardFor(int run) =>
    streakRewards[(run - 1) % streakRewards.length];

// --- daily missions -------------------------------------------------------------

class Mission {
  const Mission(this.id, this.title, this.event, this.target, this.coins,
      {this.gems = 0});
  final String id;
  final String title;
  final Ev event;
  final int target;
  final int coins;
  final int gems;
}

const missionPool = [
  Mission('play3', 'Play 3 games', Ev.played, 3, 60),
  Mission('win1', 'Win a game', Ev.won, 1, 80),
  Mission('win2', 'Win 2 games', Ev.won, 2, 150, gems: 2),
  Mission('ludo_win', 'Win a Ludo game', Ev.ludoWon, 1, 90),
  Mission('snakes_win', 'Win a Snakes & Ladders game', Ev.snakesWon, 1, 90),
  Mission('capture3', 'Capture 3 tokens', Ev.capture, 3, 80),
  Mission('ladder5', 'Climb 5 ladders', Ev.ladder, 5, 80),
  Mission('home4', 'Bring 4 tokens home', Ev.home, 4, 100),
  Mission('online1', 'Play an online match', Ev.online, 1, 100, gems: 1),
];

/// Bonus for finishing all three of the day's missions.
const allMissionsBonusGems = 5;

/// Three missions for [day] (yyyy-mm-dd), the same for everyone that day.
List<Mission> missionsForDay(String day) {
  final seed = day.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0x7fffffff);
  final list = [...missionPool]..shuffle(Random(seed));
  return list.take(3).toList();
}

// --- achievements ---------------------------------------------------------------

class Achievement {
  const Achievement(this.id, this.emoji, this.title, this.desc, this.stat,
      this.target, this.gems);
  final String id, emoji, title, desc;

  /// Key in the stats snapshot (see AppState.statSnapshot).
  final String stat;
  final int target;
  final int gems;
}

const achievements = [
  Achievement('first_win', '🎉', 'First Victory', 'Win your first game', 'wins', 1, 5),
  Achievement('wins_10', '🏅', 'Veteran', 'Win 10 games', 'wins', 10, 10),
  Achievement('wins_50', '🏆', 'Champion', 'Win 50 games', 'wins', 50, 25),
  Achievement('played_50', '🎲', 'Regular', 'Play 50 games', 'played', 50, 15),
  Achievement('captures_10', '🎯', 'Hunter', 'Capture 10 tokens', 'captures', 10, 5),
  Achievement('captures_50', '🗡️', 'Assassin', 'Capture 50 tokens', 'captures', 50, 15),
  Achievement('ladders_25', '🪜', 'Climber', 'Climb 25 ladders', 'ladders', 25, 10),
  Achievement('homes_20', '🏠', 'Homecoming', 'Bring 20 tokens home', 'homes', 20, 10),
  Achievement('online_1', '🌐', 'Online Debut', 'Win an online match', 'onlineWins', 1, 10),
  Achievement('online_10', '⭐', 'Arena Star', 'Win 10 online matches', 'onlineWins', 10, 20),
  Achievement('streak_3', '🔥', 'Hot Streak', 'Win 3 games in a row', 'bestWinStreak', 3, 10),
  Achievement('streak_5', '⚡', 'On Fire', 'Win 5 games in a row', 'bestWinStreak', 5, 20),
  Achievement('login_7', '📅', 'Loyal Player', 'Play 7 days in a row', 'bestLoginRun', 7, 20),
  Achievement('level_5', '🌟', 'Rising Star', 'Reach level 5', 'level', 5, 10),
  Achievement('level_10', '💫', 'Pro Gamer', 'Reach level 10', 'level', 10, 30),
  Achievement('gold', '🥇', 'Gold Rank', 'Reach Gold rank', 'tier', 2, 10),
  Achievement('diamond', '💎', 'Diamond Rank', 'Reach Diamond rank', 'tier', 4, 30),
];

// --- seasons --------------------------------------------------------------------

/// Month id like `2026-12`.
String seasonOf(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}';

/// Days left in [d]'s month, counting today.
int seasonDaysLeft(DateTime d) =>
    DateTime(d.year, d.month + 1, 1).difference(DateTime(d.year, d.month, d.day)).inDays;

/// Gems for finishing a season in tier [tierIndex].
int seasonRewardGems(int tierIndex) => tierIndex * 10;

/// Rank points kept after a season reset (half, so ranks stay meaningful).
int seasonResetRp(int rp) => rp ~/ 2;
