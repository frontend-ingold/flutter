import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/player_setup.dart';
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
      name = p.getString('name') ?? 'Player';
      avatar = p.getInt('avatar') ?? 0;
      ludoPlayed = p.getInt('ludoPlayed') ?? 0;
      ludoWon = p.getInt('ludoWon') ?? 0;
      snakePlayed = p.getInt('snakePlayed') ?? 0;
      snakeWon = p.getInt('snakeWon') ?? 0;
    } catch (_) {
      // Storage unavailable: keep defaults.
    }
    notifyListeners();
  }

  Future<void> _save() async {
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
    tutorialSeen = true;
    _save();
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
        gems: bonusGems);
  }
}

final appState = AppState();
