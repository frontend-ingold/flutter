import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/fx.dart';
import '../core/themes.dart';
import '../widgets/wood_frame.dart';
import 'rewards.dart';

/// Board themes: buy with coins, equip what you own.
class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  void _tap(BuildContext context, LudoTheme t) {
    final m = ScaffoldMessenger.of(context);
    if (appState.ownsTheme(t.id)) {
      appState.equipTheme(t.id);
      Fx.tap();
      m.showSnackBar(SnackBar(content: Text('${t.name} theme equipped')));
    } else if (appState.buyTheme(t)) {
      Fx.reward();
      m.showSnackBar(SnackBar(content: Text('Bought ${t.name} theme!')));
    } else {
      Fx.error();
      m.showSnackBar(const SnackBar(content: Text('Not enough coins')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inventory'), actions: const [
        Padding(padding: EdgeInsets.only(right: 12), child: CurrencyBar()),
      ]),
      body: TableBackground(
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) => GridView.count(
            crossAxisCount: 2,
            padding: const EdgeInsets.all(16),
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: .82,
            children: [
              for (final t in ludoThemes) _ThemeCard(t: t, onTap: () => _tap(context, t)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.t, required this.onTap});
  final LudoTheme t;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final owned = appState.ownsTheme(t.id);
    final active = appState.themeId == t.id;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
              colors: [t.table[0], t.table[1]],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter),
          border: Border.all(
              color: active ? Colors.amber : Colors.white24,
              width: active ? 3 : 1.5),
        ),
        child: Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: LinearGradient(colors: [t.boardA, t.boardB]),
                ),
                child: Stack(
                  children: [
                    Align(
                        alignment: Alignment.topLeft,
                        child: _quad(const Color(0xFFE53935))),
                    Align(
                        alignment: Alignment.topRight,
                        child: _quad(const Color(0xFF43A047))),
                    Align(
                        alignment: Alignment.bottomRight,
                        child: _quad(const Color(0xFFFDD835))),
                    Align(
                        alignment: Alignment.bottomLeft,
                        child: _quad(const Color(0xFF1E88E5))),
                    Center(
                        child: Text(t.emoji,
                            style: const TextStyle(fontSize: 34))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(t.name,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            if (active)
              const Text('EQUIPPED',
                  style: TextStyle(
                      color: Colors.amber, fontWeight: FontWeight.w900))
            else if (owned)
              const Text('Tap to equip', style: TextStyle(color: Colors.white70))
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.monetization_on, color: Colors.amber, size: 18),
                  const SizedBox(width: 4),
                  Text('${t.price}',
                      style: const TextStyle(fontWeight: FontWeight.w900)),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _quad(Color c) => Container(
        width: 34,
        height: 34,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(6)),
      );
}
