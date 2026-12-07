import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/core/app_state.dart';
import 'package:ludo_snake/screens/inventory_screen.dart';
import 'package:ludo_snake/screens/shop_screen.dart';
import 'package:ludo_snake/widgets/wood_frame.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A phone with a 3-button / gesture navigation bar (edge-to-edge on
/// Android 15+): the app is drawn behind it, so pages must leave room.
void _phoneWithNavBar(WidgetTester t, {double navBarPx = 144}) {
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 3;
  t.view.padding = FakeViewPadding(top: 120, bottom: navBarPx);
  t.view.viewPadding = FakeViewPadding(top: 120, bottom: navBarPx);
  addTearDown(t.view.reset);
}

void main() {
  const navBar = 48.0; // 144 px / 3

  testWidgets('TableBackground keeps content above the system bar',
      (t) async {
    _phoneWithNavBar(t);
    await t.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: TableBackground(
          child: SizedBox.expand(key: ValueKey('content')),
        ),
      ),
    ));
    final content = t.getRect(find.byKey(const ValueKey('content')));
    final screen = t.view.physicalSize / t.view.devicePixelRatio;
    expect(content.bottom, screen.height - navBar);
  });

  for (final entry in {
    'Shop': () => const ShopScreen(),
    'Inventory': () => const InventoryScreen(),
  }.entries) {
    testWidgets('${entry.key}: last item can scroll clear of the system bar',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      appState.autoPopups = false;
      _phoneWithNavBar(t);
      await t.pumpWidget(MaterialApp(home: entry.value()));
      await t.pump(const Duration(milliseconds: 300));
      // Scroll to the very end.
      await t.fling(find.byType(Scrollable).first, const Offset(0, -3000), 3000);
      await t.pumpAndSettle();
      final screen = t.view.physicalSize / t.view.devicePixelRatio;
      final scrollable = t.getRect(find.byType(Scrollable).first);
      expect(scrollable.bottom, lessThanOrEqualTo(screen.height - navBar));
    });
  }
}
