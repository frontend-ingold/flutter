import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/core/app_state.dart';
import 'package:ludo_snake/core/progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ludo_snake/screens/rewards_screen.dart';

void main() {
  testWidgets('rewards screen shows streak, missions and achievements',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: RewardsScreen()));
    await tester.pump();

    expect(find.text('Start your login streak!'), findsOneWidget);
    expect(find.text('Claim day 1 reward'), findsOneWidget);
    for (final m in appState.todaysMissions) {
      expect(find.text(m.title), findsOneWidget);
    }

    await tester.tap(find.text('Claim day 1 reward'));
    await tester.pump();
    expect(find.textContaining('Login streak: 1 day'), findsOneWidget);

    await tester.tap(find.text('Achievements'));
    await tester.pumpAndSettle();
    expect(find.text('0 / ${achievements.length} unlocked'), findsOneWidget);
    expect(find.text('First Victory'), findsOneWidget);
  });
}
