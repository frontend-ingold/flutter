// Temporary: renders the real app screens to PNGs for the Play Store assets.
// Run:  flutter test test/zz_store_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/core/app_state.dart';
import 'package:ludo_snake/core/rank.dart';
import 'package:ludo_snake/games/ludo/ludo_screen.dart';
import 'package:ludo_snake/games/snakes/snake_screen.dart';
import 'package:ludo_snake/models/player_setup.dart';
import 'package:ludo_snake/screens/app_shell.dart';
import 'package:ludo_snake/screens/inventory_screen.dart';
import 'package:ludo_snake/screens/result_screen.dart';
import 'package:ludo_snake/screens/rewards_screen.dart';
import 'package:ludo_snake/screens/setup_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _font(String family, List<String> paths) async {
  final l = FontLoader(family);
  for (final p in paths) {
    final b = File(p).readAsBytesSync();
    l.addFont(Future.value(ByteData.sublistView(Uint8List.fromList(b))));
  }
  await l.load();
}

String _day(DateTime d) => d.toIso8601String().substring(0, 10);

void _seed({String theme = 'classic'}) {
  SharedPreferences.setMockInitialValues({});
  appState
    ..autoPopups = false
    ..sound = false
    ..vibration = false
    ..name = 'Aarav'
    ..avatar = 0
    ..coins = 2450
    ..gems = 120
    ..rankPoints = 640
    ..xp = 560
    ..ownedThemes = {'classic', 'desert', 'ocean', 'forest'}
    ..themeId = theme
    ..ludoPlayed = 31
    ..ludoWon = 14
    ..snakePlayed = 18
    ..snakeWon = 9
    ..tutorialSeen = true
    ..lastSpin = ''
    ..lastStreakClaim = _day(DateTime.now().subtract(const Duration(days: 1)))
    ..unlocked = {'first_win', 'wins_10', 'captures_10', 'streak_3'};
  appState.counters = {'loginRun': 2, 'bestLoginRun': 5, 'wins': 23, 'played': 49};
  appState.missionDay = _day(DateTime.now());
  final ms = appState.todaysMissions;
  appState.missionProgress = {
    ms[0].id: ms[0].target,
    ms[1].id: (ms[1].target / 2).ceil(),
    ms[2].id: 0,
  };
  appState.missionClaimed = {};
}

ThemeData _theme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Roboto',
      fontFamilyFallback: const ['Noto Color Emoji'],
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF7C4DFF),
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF0B0B18),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
    );

final _four = [
  PlayerSetup('Aarav', isBot: true, avatar: '🦁'),
  PlayerSetup('Diya', isBot: true, avatar: '🦄'),
  PlayerSetup('Kabir', isBot: true, avatar: '🐯'),
  PlayerSetup('Meera', isBot: true, avatar: '🐼'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const slow = Timeout(Duration(minutes: 8));

  setUpAll(() async {
    // Silence the audioplayers platform channels (no plugin in unit tests).
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final c in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
    ]) {
      m.setMockMethodCallHandler(MethodChannel(c), (_) async => null);
    }
    const sdk = 'C:/src/flutter/bin/cache/artifacts/material_fonts';
    await _font('Roboto', [
      '$sdk/roboto-light.ttf',
      '$sdk/roboto-regular.ttf',
      '$sdk/roboto-medium.ttf',
      '$sdk/roboto-bold.ttf',
      '$sdk/roboto-black.ttf',
    ]);
    await _font('MaterialIcons', ['$sdk/materialicons-regular.otf']);
    await _font('Noto Color Emoji', ['C:/Windows/Fonts/seguiemj.ttf']);
  });

  final key = GlobalKey();

  Future<void> boot(WidgetTester t, Widget home) async {
    // Lay the app out at 360x640 and paint it 3x larger -> a 1080x1920 capture.
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(
          width: 360,
          height: 640,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: _theme(),
            darkTheme: _theme(),
            themeMode: ThemeMode.dark,
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(ctx)
                  .copyWith(size: const Size(360, 640), devicePixelRatio: 3),
              child: child!,
            ),
            home: home,
          ),
        ),
      ),
    ));
  }

  Future<void> shot(WidgetTester t, String name) async {
    await expectLater(find.byKey(key), matchesGoldenFile('zz_out/$name.png'));
  }

  testWidgets('home', (t) async {
    _seed();
    await boot(t, const AppShell());
    await t.pump(const Duration(seconds: 1));
    await shot(t, 'home');
    // Profile tab.
    await t.tap(find.text('Profile'));
    for (var i = 0; i < 15; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await shot(t, 'profile');
  }, timeout: slow);

  testWidgets('setup', (t) async {
    _seed();
    await boot(t,
        const SetupScreen(kind: GameKind.ludo, mode: PlayMode.vsComputer));
    await t.pump(const Duration(seconds: 1));
    await shot(t, 'setup');
  }, timeout: slow);

  testWidgets('rewards', (t) async {
    _seed();
    await boot(t, const RewardsScreen());
    await t.pump(const Duration(seconds: 1));
    await shot(t, 'rewards');
  }, timeout: slow);

  testWidgets('themes', (t) async {
    _seed(theme: 'ocean');
    await boot(t, const InventoryScreen());
    await t.pump(const Duration(seconds: 1));
    await shot(t, 'themes');
  }, timeout: slow);

  testWidgets('result', (t) async {
    _seed();
    await boot(
        t,
        ResultScreen(
          colorId: 0,
          name: 'Aarav',
          avatar: '🦁',
          detail: 'got all four tokens home',
          rank: const RankChange(
            delta: 20,
            before: 490,
            after: 510,
            gems: 10,
            notes: ['🌟 Level 4 reached  +100 coins'],
          ),
        ));
    await t.pump(const Duration(milliseconds: 1400));
    await shot(t, 'result');
  }, timeout: slow);

  // Gameplay clips: four computer players play by themselves.
  Future<void> clip(WidgetTester t, Widget game, String name,
      {required Set<int> stillsAt, required int clipStart, int frames = 120}) async {
    // Sound/vibration icons should look "on" in the store shots; the audio
    // plugin does not exist in tests, so swallow its errors.
    appState
      ..sound = true
      ..vibration = true;
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is MissingPluginException) return;
      prev?.call(d);
    };
    addTearDown(() => FlutterError.onError = prev);
    await boot(t, game);
    for (var s = 1; s <= clipStart; s++) {
      await t.pump(const Duration(seconds: 1));
      if (stillsAt.contains(s)) {
        await shot(t, '${name}_still_${s.toString().padLeft(3, '0')}');
      }
    }
    for (var i = 0; i < frames; i++) {
      await t.pump(const Duration(milliseconds: 66)); // ~15 fps
      await shot(t, '${name}_${i.toString().padLeft(3, '0')}');
    }
    // Let pending bot timers run out after the tree is gone.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  }

  testWidgets('clip ludo', (t) async {
    _seed();
    await clip(t, LudoScreen(players: _four), 'ludo',
        stillsAt: {60, 100, 140, 180, 220, 260}, clipStart: 300);
  }, timeout: slow);

  testWidgets('clip snakes', (t) async {
    _seed(theme: 'forest');
    await clip(t, SnakeScreen(players: _four), 'snakes',
        stillsAt: {30, 60, 90, 120}, clipStart: 100);
  }, timeout: slow);
}
