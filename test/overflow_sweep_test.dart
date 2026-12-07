// Opens the main screens at small phone sizes and large font scales and fails
// on any RenderFlex overflow ("BOTTOM OVERFLOWED BY n PIXELS").
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/core/app_state.dart';
import 'package:ludo_snake/core/rank.dart';
import 'package:ludo_snake/games/ludo/ludo_screen.dart';
import 'package:ludo_snake/games/snakes/snake_screen.dart';
import 'package:ludo_snake/main.dart';
import 'package:ludo_snake/models/player_setup.dart';
import 'package:ludo_snake/screens/login_screen.dart';
import 'package:ludo_snake/screens/profile_tab.dart';
import 'package:ludo_snake/screens/result_screen.dart';
import 'package:ludo_snake/screens/rewards_screen.dart';
import 'package:ludo_snake/screens/settings_tab.dart';
import 'package:ludo_snake/screens/setup_screen.dart';
import 'package:ludo_snake/screens/shop_screen.dart';
import 'package:ludo_snake/screens/tournament_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const sizes = {
  'tiny 320x534': Size(320, 534),
  'small 360x592': Size(360, 592),
  'normal 360x640': Size(360, 640),
  'tall 411x890': Size(411, 890),
};

String _describe(Object? ex) {
  if (ex is! FlutterError) return '$ex';
  final lines = ex.toStringDeep().split(RegExp(r'[\r\n]+'));
  return lines
      .where(
        (l) =>
            l.contains('overflowed') ||
            l.contains('creator:') ||
            l.contains('.dart:'),
      )
      .take(3)
      .join(' | ');
}

void main() {
  for (final scale in [1.0, 1.3]) {
    for (final e in sizes.entries) {
      Future<void> pumpAt(WidgetTester t, Widget app, {int ms = 600}) async {
        appState.autoPopups = false;
        t.view.physicalSize = e.value * 2;
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: e.value,
              textScaler: TextScaler.linear(scale),
            ),
            child: app,
          ),
        );
        await t.pump(Duration(milliseconds: ms));
      }

      void check(WidgetTester t, String name) {
        final ex = t.takeException();
        if (ex != null) {
          // ignore: avoid_print
          print('OVERFLOW $name @ ${e.key} x$scale :: ${_describe(ex)}');
        }
        expect(ex, isNull);
      }

      testWidgets('HOME @ ${e.key} x$scale', (t) async {
        SharedPreferences.setMockInitialValues({
          'loggedIn': true,
          'tutorialSeen': true,
        });
        await pumpAt(t, const LudoSnakeApp(), ms: 4700);
        check(t, 'HOME');
      });

      final screens = <String, Widget Function()>{
        'login': () => const LoginScreen(),
        'setup ludo vs computer': () =>
            const SetupScreen(kind: GameKind.ludo, mode: PlayMode.vsComputer),
        'setup snakes friends': () =>
            const SetupScreen(kind: GameKind.snakes, mode: PlayMode.local),
        'ludo game (4 players)': () => LudoScreen(
          players: [
            for (var i = 0; i < 4; i++) PlayerSetup('Player $i', isBot: i > 0),
          ],
        ),
        'snakes game (4 players)': () => SnakeScreen(
          players: [
            for (var i = 0; i < 4; i++) PlayerSetup('Player $i', isBot: i > 0),
          ],
        ),
        'result (promotion + notes)': () => const ResultScreen(
          colorId: 0,
          name: 'Aarav',
          avatar: '🦁',
          detail: 'got all four tokens home',
          rank: RankChange(
            delta: 20,
            before: 490,
            after: 510,
            gems: 10,
            notes: [
              '🌟 Level 4 reached  +100 coins',
              '🔥 Hot Streak unlocked  +10 gems',
            ],
          ),
        ),
        'shop': () => const ShopScreen(),
        'tournament': () => const TournamentScreen(),
        'rewards': () => const RewardsScreen(),
        'profile': () => const Scaffold(body: ProfileTab()),
        'settings': () => const Scaffold(body: SettingsTab()),
      };
      for (final s in screens.entries) {
        testWidgets('${s.key} @ ${e.key} x$scale', (t) async {
          SharedPreferences.setMockInitialValues({});
          await pumpAt(t, MaterialApp(home: s.value()));
          check(t, s.key);
        });
      }
    }
  }
}
