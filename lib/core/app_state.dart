import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/player_setup.dart';
import 'progress.dart';
import 'rank.dart';
import 'themes.dart';

const avatarEmojis = [
  '🦁', '🐯', '🐼', '🦊', '🐸', '🐵', //
  '🦄', '🐲', '🐧', '🐙', '🦉', '🐻',
];

const botAvatars = ['🤖', '👾', '👽'];

/// Settings, profile and stats, saved on the device.
class AppState extends ChangeNotifier {
  bool sound = true;
  bool vibration = true;

  /// 15-second turn timer (auto-plays when it runs out).
  bool turnTimer = true;
  bool tutorialSeen = false;
  bool loggedIn = false;
  Set<String> ownedThemes = {'classic'};

  /// One-time "Ludo Pro" purchase: unlocks every theme.
  bool isPro = false;
  bool ownsTheme(String id) => isPro || ownedThemes.contains(id);
  String themeId = 'classic';
  LudoTheme get theme => themeById(themeId);
  int coins = 1000, gems = 50;

  /// Rank points and the highest tier ever reached (for one-time rewards).
  int rankPoints = 0, bestTier = 0;

  /// Day (yyyy-mm-dd) of the last daily spin.
  String lastSpin = '';

  // --- progress: XP, streak, missions, achievements, season -------------------
  int xp = 0;

  /// Lifetime counters: played, wins, captures, ladders, homes, onlineWins,
  /// winStreak, bestWinStreak, loginRun, bestLoginRun, ads.
  Map<String, int> counters = {};
  Set<String> unlocked = {};

  /// Day of the last streak claim, and the consecutive-day run it ended.
  String lastStreakClaim = '';

  String missionDay = '';
  Map<String, int> missionProgress = {};
  Set<String> missionClaimed = {};

  /// Season (yyyy-mm) the rank points belong to, and a note about the last reset.
  String season = '';
  String? seasonNote;

  /// Rewarded ads watched today (limited per day).
  String adDay = '';
  int adsToday = 0;

  /// Daily reminder notification.
  bool reminders = true;

  /// 0 easy, 1 normal, 2 hard (Ludo computer players).
  int botLevel = 1;

  /// Start-up popups (daily reward, season result). Tests turn this off.
  bool autoPopups = true;

  /// Set by the cloud-save service: called after every local save.
  VoidCallback? onSaved;

  int get level => levelFor(xp);
  int counter(String k) => counters[k] ?? 0;

  String name = 'Player';
  int avatar = 0;

  int ludoPlayed = 0, ludoWon = 0;
  int snakePlayed = 0, snakeWon = 0;

  String get avatarEmoji => avatarEmojis[avatar % avatarEmojis.length];

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      sound = p.getBool('sound') ?? true;
      vibration = p.getBool('vibration') ?? true;
      turnTimer = p.getBool('turnTimer') ?? true;
      tutorialSeen = p.getBool('tutorialSeen') ?? false;
      loggedIn = p.getBool('loggedIn') ?? false;
      ownedThemes = {'classic', ...?p.getStringList('ownedThemes')};
      isPro = p.getBool('isPro') ?? false;
      themeId = p.getString('themeId') ?? 'classic';
      coins = p.getInt('coins') ?? 1000;
      gems = p.getInt('gems') ?? 50;
      rankPoints = p.getInt('rankPoints') ?? 0;
      bestTier = p.getInt('bestTier') ?? tierIndexFor(rankPoints);
      lastSpin = p.getString('lastSpin') ?? '';
      botLevel = p.getInt('botLevel') ?? 1;
      reminders = p.getBool('reminders') ?? true;
      final pj = p.getString('progress');
      if (pj != null) applyProgress(jsonDecode(pj) as Map<String, dynamic>);
      name = p.getString('name') ?? 'Player';
      avatar = p.getInt('avatar') ?? 0;
      ludoPlayed = p.getInt('ludoPlayed') ?? 0;
      ludoWon = p.getInt('ludoWon') ?? 0;
      snakePlayed = p.getInt('snakePlayed') ?? 0;
      snakeWon = p.getInt('snakeWon') ?? 0;
    } catch (_) {
      // Storage unavailable: keep defaults.
    }
    _rollSeason();
    notifyListeners();
  }

  /// Progress that is saved to the cloud too (not settings, not the Pro flag).
  Map<String, dynamic> progressMap() => {
        'xp': xp,
        'counters': counters,
        'unlocked': unlocked.toList(),
        'lastStreakClaim': lastStreakClaim,
        'missionDay': missionDay,
        'missionProgress': missionProgress,
        'missionClaimed': missionClaimed.toList(),
        'season': season,
        'adDay': adDay,
        'adsToday': adsToday,
        'coins': coins,
        'gems': gems,
        'rankPoints': rankPoints,
        'bestTier': bestTier,
        'ownedThemes': ownedThemes.toList(),
        'themeId': themeId,
        'ludoPlayed': ludoPlayed,
        'ludoWon': ludoWon,
        'snakePlayed': snakePlayed,
        'snakeWon': snakeWon,
      };

  /// Loads [m] (from storage or the cloud); missing fields keep their values.
  void applyProgress(Map<String, dynamic> m) {
    int i(String k, int d) => (m[k] as num?)?.toInt() ?? d;
    Map<String, int> ints(String k) => {
          for (final e in ((m[k] as Map?) ?? {}).entries)
            e.key as String: (e.value as num).toInt()
        };
    xp = i('xp', xp);
    if (m['counters'] != null) counters = ints('counters');
    if (m['unlocked'] != null) {
      unlocked = {...(m['unlocked'] as List).cast<String>()};
    }
    lastStreakClaim = m['lastStreakClaim'] as String? ?? lastStreakClaim;
    missionDay = m['missionDay'] as String? ?? missionDay;
    if (m['missionProgress'] != null) missionProgress = ints('missionProgress');
    if (m['missionClaimed'] != null) {
      missionClaimed = {...(m['missionClaimed'] as List).cast<String>()};
    }
    season = m['season'] as String? ?? season;
    adDay = m['adDay'] as String? ?? adDay;
    adsToday = i('adsToday', adsToday);
    if (m.containsKey('coins')) {
      coins = i('coins', coins);
      gems = i('gems', gems);
      rankPoints = i('rankPoints', rankPoints);
      bestTier = i('bestTier', bestTier);
      if (m['ownedThemes'] != null) {
        ownedThemes = {'classic', ...(m['ownedThemes'] as List).cast<String>()};
      }
      themeId = m['themeId'] as String? ?? themeId;
      ludoPlayed = i('ludoPlayed', ludoPlayed);
      ludoWon = i('ludoWon', ludoWon);
      snakePlayed = i('snakePlayed', snakePlayed);
      snakeWon = i('snakeWon', snakeWon);
    }
  }

  /// Replaces local progress with a cloud copy and saves it.
  void adoptCloud(Map<String, dynamic> m) {
    applyProgress(m);
    _rollSeason();
    notifyListeners();
    _save(sync: false);
  }

  Future<void> _save({bool sync = true}) async {
    if (sync) onSaved?.call();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('sound', sound);
      await p.setBool('vibration', vibration);
      await p.setBool('turnTimer', turnTimer);
      await p.setBool('tutorialSeen', tutorialSeen);
      await p.setBool('loggedIn', loggedIn);
      await p.setStringList('ownedThemes', ownedThemes.toList());
      await p.setBool('isPro', isPro);
      await p.setString('themeId', themeId);
      await p.setInt('coins', coins);
      await p.setInt('gems', gems);
      await p.setInt('rankPoints', rankPoints);
      await p.setInt('bestTier', bestTier);
      await p.setString('lastSpin', lastSpin);
      await p.setInt('botLevel', botLevel);
      await p.setBool('reminders', reminders);
      await p.setString('progress', jsonEncode(progressMap()));
      await p.setString('name', name);
      await p.setInt('avatar', avatar);
      await p.setInt('ludoPlayed', ludoPlayed);
      await p.setInt('ludoWon', ludoWon);
      await p.setInt('snakePlayed', snakePlayed);
      await p.setInt('snakeWon', snakeWon);
    } catch (_) {}
  }

  void setSound(bool v) {
    sound = v;
    notifyListeners();
    _save();
  }

  void setVibration(bool v) {
    vibration = v;
    notifyListeners();
    _save();
  }

  void setTurnTimer(bool v) {
    turnTimer = v;
    notifyListeners();
    _save();
  }

  static String _today() => DateTime.now().toIso8601String().substring(0, 10);

  bool get canSpin => lastSpin != _today();

  void login(String n, int avatarIdx) {
    if (n.trim().isNotEmpty) name = n.trim();
    avatar = avatarIdx;
    loggedIn = true;
    notifyListeners();
    _save();
  }

  void addCoins(int n) {
    coins += n;
    notifyListeners();
    _save();
  }

  void addGems(int n) {
    gems += n;
    notifyListeners();
    _save();
  }

  /// Spend coins. Returns false if there isn't enough.
  bool spendCoins(int n) {
    if (coins < n) return false;
    coins -= n;
    notifyListeners();
    _save();
    return true;
  }

  bool spendGems(int n) {
    if (gems < n) return false;
    gems -= n;
    notifyListeners();
    _save();
    return true;
  }

  void setPro(bool v) {
    if (isPro == v) return;
    isPro = v;
    notifyListeners();
    _save();
  }

  bool buyTheme(LudoTheme t) {
    if (ownsTheme(t.id)) return true;
    if (!spendCoins(t.price)) return false;
    ownedThemes = {...ownedThemes, t.id};
    themeId = t.id;
    notifyListeners();
    _save();
    return true;
  }

  void equipTheme(String id) {
    if (!ownsTheme(id)) return;
    themeId = id;
    notifyListeners();
    _save();
  }

  void markSpun() {
    lastSpin = _today();
    notifyListeners();
    _save();
  }

  void markTutorialSeen() {
    if (!tutorialSeen) coins += 100; // thank-you for finishing the tutorial
    tutorialSeen = true;
    notifyListeners();
    _save();
  }

  void setReminders(bool v) {
    reminders = v;
    notifyListeners();
    _save();
  }

  void setBotLevel(int v) {
    botLevel = v.clamp(0, 2).toInt();
    notifyListeners();
    _save();
  }

  // --- season --------------------------------------------------------------------

  /// New month: pay the season reward and soft-reset rank points.
  void _rollSeason() {
    final now = seasonOf(DateTime.now());
    if (season == now) return;
    if (season.isNotEmpty) {
      final t = tierIndexFor(rankPoints);
      final g = seasonRewardGems(t);
      if (g > 0) gems += g;
      seasonNote = 'Season ended: you finished in ${rankTiers[t].name} '
          '${rankTiers[t].emoji}${g > 0 ? ' and earned $g gems' : ''}. '
          'Rank points were halved for the new season.';
      rankPoints = seasonResetRp(rankPoints);
    }
    season = now;
    _save();
  }

  String? takeSeasonNote() {
    final n = seasonNote;
    seasonNote = null;
    return n;
  }

  // --- daily login streak ----------------------------------------------------------

  static DateTime _day(String s) => DateTime.parse(s);

  /// Days since the last claim (large when never claimed).
  int get _daysSinceClaim {
    if (lastStreakClaim.isEmpty) return 999;
    final t = _day(_today());
    return t.difference(_day(lastStreakClaim)).inDays;
  }

  bool get canClaimStreak => lastStreakClaim != _today();

  /// The run (consecutive days) that claiming today would reach.
  int get nextRun => _daysSinceClaim == 1 ? counter('loginRun') + 1 : 1;

  /// Current run as shown to the player (0 once it has been broken).
  int get shownRun => _daysSinceClaim <= 1 ? counter('loginRun') : 0;

  StreakReward? claimStreak() {
    if (!canClaimStreak) return null;
    final run = nextRun;
    final r = streakRewardFor(run);
    counters['loginRun'] = run;
    if (run > counter('bestLoginRun')) counters['bestLoginRun'] = run;
    lastStreakClaim = _today();
    coins += r.coins;
    gems += r.gems;
    _checkAchievements();
    notifyListeners();
    _save();
    return r;
  }

  // --- missions ----------------------------------------------------------------------

  void _rollMissions() {
    if (missionDay == _today()) return;
    missionDay = _today();
    missionProgress = {};
    missionClaimed = {};
  }

  List<Mission> get todaysMissions => missionsForDay(_today());

  int missionCount(Mission m) {
    _rollMissions();
    return (missionProgress[m.id] ?? 0).clamp(0, m.target).toInt();
  }

  bool missionDone(Mission m) => missionCount(m) >= m.target;
  bool missionPaid(Mission m) => missionClaimed.contains(m.id);

  /// Missions that are finished but not collected yet (for the badge).
  int get missionsToCollect => [
        for (final m in todaysMissions)
          if (missionDone(m) && !missionPaid(m)) m
      ].length;

  /// Something to collect on the rewards screen (streak or missions).
  bool get hasRewardWaiting =>
      canClaimStreak || canSpin || missionsToCollect > 0;

  /// Returns a message, or null if it can't be collected.
  String? claimMission(Mission m) {
    if (!missionDone(m) || missionPaid(m)) return null;
    missionClaimed = {...missionClaimed, m.id};
    coins += m.coins;
    gems += m.gems;
    var msg = '+${m.coins} coins${m.gems > 0 ? ' +${m.gems} gems' : ''}';
    if (todaysMissions.every(missionPaid)) {
      gems += allMissionsBonusGems;
      msg += '  •  All done! +$allMissionsBonusGems gems';
    }
    notifyListeners();
    _save();
    return msg;
  }

  /// Something happened in a game: advance counters and missions.
  void track(Ev e, {int n = 1}) {
    _rollMissions();
    for (final m in todaysMissions) {
      if (m.event == e) missionProgress[m.id] = (missionProgress[m.id] ?? 0) + n;
    }
    final key = switch (e) {
      Ev.capture => 'captures',
      Ev.ladder => 'ladders',
      Ev.home => 'homes',
      _ => null,
    };
    if (key != null) counters[key] = counter(key) + n;
    if (key != null) _checkAchievements();
    notifyListeners();
    _save();
  }

  // --- achievements -----------------------------------------------------------------------

  Map<String, int> statSnapshot() => {
        'wins': counter('wins'),
        'played': counter('played'),
        'captures': counter('captures'),
        'ladders': counter('ladders'),
        'homes': counter('homes'),
        'onlineWins': counter('onlineWins'),
        'bestWinStreak': counter('bestWinStreak'),
        'bestLoginRun': counter('bestLoginRun'),
        'level': level,
        'tier': tierIndexFor(rankPoints),
      };

  final _notes = <String>[];

  /// Messages (level-ups, achievements) since the last call.
  List<String> takeNotes() {
    final n = [..._notes];
    _notes.clear();
    return n;
  }

  void _checkAchievements() {
    final stats = statSnapshot();
    for (final a in achievements) {
      if (unlocked.contains(a.id)) continue;
      if ((stats[a.stat] ?? 0) >= a.target) {
        unlocked = {...unlocked, a.id};
        gems += a.gems;
        _notes.add('${a.emoji} ${a.title} unlocked  +${a.gems} gems');
      }
    }
  }

  // --- rewarded ads ----------------------------------------------------------------------

  static const adLimitPerDay = 5;
  static const adReward = 100;

  int get adsLeftToday => adDay == _today() ? adLimitPerDay - adsToday : adLimitPerDay;

  /// Pay out one rewarded ad. False when today's limit is used up.
  bool claimAdReward() {
    if (adsLeftToday <= 0) return false;
    if (adDay != _today()) {
      adDay = _today();
      adsToday = 0;
    }
    adsToday++;
    coins += adReward;
    counters['ads'] = counter('ads') + 1;
    notifyListeners();
    _save();
    return true;
  }

  void setName(String v) {
    final n = v.trim();
    if (n.isEmpty) return;
    name = n;
    notifyListeners();
    _save();
  }

  void setAvatar(int i) {
    avatar = i;
    notifyListeners();
    _save();
  }

  /// Records a finished match and returns how it moved the player's rank.
  RankChange recordResult(GameKind kind,
      {required bool won, bool online = false}) {
    final before = rankPoints;
    rankPoints = (before + rpDelta(won: won, online: online))
        .clamp(0, 1 << 30)
        .toInt();
    var bonusGems = 0;
    final ti = tierIndexFor(rankPoints);
    if (ti > bestTier) {
      bonusGems = 10 * (ti - bestTier);
      bestTier = ti;
      gems += bonusGems;
    }
    // Rewards: 100 coins for a win, 20 for playing.
    coins += won ? 100 : 20;
    if (won && ludoWon % 5 == 4 && kind == GameKind.ludo) gems += 5;

    // XP, level-ups, counters, missions.
    final lvBefore = level;
    xp += xpForGame(won: won, online: online);
    for (var l = lvBefore + 1; l <= level; l++) {
      coins += 25 * l;
      _notes.add('🌟 Level $l reached  +${25 * l} coins');
    }
    counters['played'] = counter('played') + 1;
    track(Ev.played);
    if (online) track(Ev.online);
    if (won) {
      counters['wins'] = counter('wins') + 1;
      if (online) counters['onlineWins'] = counter('onlineWins') + 1;
      final streak = counter('winStreak') + 1;
      counters['winStreak'] = streak;
      if (streak > counter('bestWinStreak')) counters['bestWinStreak'] = streak;
      track(Ev.won);
      track(kind == GameKind.ludo ? Ev.ludoWon : Ev.snakesWon);
    } else {
      counters['winStreak'] = 0;
    }
    _checkAchievements();
    if (kind == GameKind.ludo) {
      ludoPlayed++;
      if (won) ludoWon++;
    } else {
      snakePlayed++;
      if (won) snakeWon++;
    }
    notifyListeners();
    _save();
    return RankChange(
        delta: rankPoints - before,
        before: before,
        after: rankPoints,
        gems: bonusGems,
        notes: takeNotes());
  }
}

final appState = AppState();
