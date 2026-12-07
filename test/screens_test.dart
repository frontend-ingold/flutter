import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:ludo_snake/core/app_state.dart';
import 'package:ludo_snake/main.dart';
import 'package:ludo_snake/widgets/dice_view.dart';
import 'package:ludo_snake/widgets/turn_ring.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _bootToHome(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'loggedIn': true, 'tutorialSeen': true});
  appState.autoPopups = false;
  tester.view.physicalSize = const Size(900, 2200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const LudoSnakeApp());
  expect(find.text('LUDO & SNAKES'), findsOneWidget); // splash is showing
  await tester.pump(const Duration(seconds: 4)); // splash finishes
  await tester.pump(const Duration(milliseconds: 700)); // fade to home
}

void main() {
  testWidgets('splash -> home shows both games', (tester) async {
    await _bootToHome(tester);
    expect(find.text('COMPUTER'), findsOneWidget);
    expect(find.text('TOURNAMENT'), findsOneWidget);
    expect(find.textContaining('SNAKES &'), findsOneWidget);
  });

  testWidgets('home -> setup -> Ludo shows players and dice', (tester) async {
    await _bootToHome(tester);
    await tester.tap(find.text('COMPUTER'));
    await tester.pumpAndSettle();
    expect(find.text('Start game'), findsOneWidget);

    await tester.tap(find.text('Start game'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('hold the dice'), findsOneWidget);
    expect(find.text('Bot 1'), findsWidgets);
  });

  testWidgets('Snakes & Ladders screen opens', (tester) async {
    await _bootToHome(tester);
    await tester.tap(find.textContaining('SNAKES &'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('With friends'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start game'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('hold the dice'), findsOneWidget);
    expect(find.text('Player 2'), findsWidgets);
  });

  testWidgets('Snakes & Ladders does not overflow on a short screen',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 1700); // ~ 360x567 dp
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await _bootToHome(tester);
    await tester.tap(find.textContaining('SNAKES &'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('With friends'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start game'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('human turn shows the countdown ring around the avatar',
      (tester) async {
    await _bootToHome(tester);
    await tester.tap(find.text('COMPUTER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start game'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(TurnRing), findsOneWidget);
    // Timer runs down while the player waits.
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(TurnRing), findsOneWidget);
  });

  testWidgets('press and hold the dice, then release, rolls without errors',
      (tester) async {
    await _bootToHome(tester);
    await tester.tap(find.text('COMPUTER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start game'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final gesture = await tester.startGesture(tester.getCenter(find.byType(DiceView)));
    await tester.pump(const Duration(milliseconds: 1500)); // holding: tumbling
    // While held, the die is tumbling.
    expect(tester.widget<DiceView>(find.byType(DiceView)).rolling, isTrue);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 2));
    // The roll resolved: the game moved on without throwing.
    expect(tester.takeException(), isNull);

    // Tear down the screen and let the game's pause timers drain.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile and settings tabs open', (tester) async {
    await _bootToHome(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Your stats'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Sound effects'), findsOneWidget);
  });
}
