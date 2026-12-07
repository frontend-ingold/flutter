import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/widgets/game_top_bar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final w in [320.0, 360.0]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('top bar with reaction button fits $w x$scale', (t) async {
        t.view.physicalSize = Size(w * 2, 1200);
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);
        var opened = 0;
        await t.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
                size: Size(w, 600), textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: GameTopBar(
                title: 'Snakes & Ladders · ABC123',
                onBack: () {},
                actions: [
                  IconButton(
                      onPressed: () => opened++,
                      icon: const Text('😊'),
                      tooltip: 'Send a reaction'),
                ],
              ),
            ),
          ),
        ));
        expect(t.takeException(), isNull);
        await t.tap(find.byTooltip('Send a reaction'));
        expect(opened, 1);
      });
    }
  }
}
