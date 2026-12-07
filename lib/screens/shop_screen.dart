import 'package:material_ui/material_ui.dart';

import '../core/ads_service.dart';
import '../core/app_state.dart';
import '../core/fx.dart';
import '../core/purchase_service.dart';
import '../widgets/wood_frame.dart';
import 'inventory_screen.dart';
import 'rewards.dart';

/// Exchange gems for coins, and claim a small free top-up when low.
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  static const _packs = [(10, 500), (25, 1500), (50, 3500)];

  void _buy(BuildContext context, int gems, int coins) {
    final m = ScaffoldMessenger.of(context);
    if (appState.spendGems(gems)) {
      appState.addCoins(coins);
      Fx.reward();
      m.showSnackBar(SnackBar(content: Text('Got $coins coins')));
    } else {
      Fx.error();
      m.showSnackBar(const SnackBar(content: Text('Not enough gems')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shop'), actions: const [
        Padding(padding: EdgeInsets.only(right: 12), child: CurrencyBar()),
      ]),
      body: TableBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([appState, purchases]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const _ProCard(),
              const SizedBox(height: 18),
              const Text('Coin packs',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              for (final (g, c) in _packs)
                Card(
                  color: const Color(0xFF0E2A66),
                  child: ListTile(
                    leading: const Icon(Icons.monetization_on,
                        color: Colors.amber, size: 34),
                    title: Text('$c coins',
                        style: const TextStyle(fontWeight: FontWeight.w900)),
                    trailing: FilledButton.icon(
                      onPressed: () => _buy(context, g, c),
                      icon: const Icon(Icons.diamond, size: 18),
                      label: Text('$g'),
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              Card(
                color: const Color(0xFF0E2A66),
                child: ListTile(
                  leading: const Text('🎨', style: TextStyle(fontSize: 30)),
                  title: const Text('Board themes',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: const Text('Buy with coins in your inventory'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const InventoryScreen())),
                ),
              ),
              const SizedBox(height: 18),
              const Text('Free',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              Card(
                color: const Color(0xFF0E2A66),
                child: ListTile(
                  leading: const Icon(Icons.play_circle_fill,
                      color: Colors.greenAccent, size: 34),
                  title: Text('Watch an ad: +${AppState.adReward} coins',
                      style: const TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: Text(appState.adsLeftToday > 0
                      ? '${appState.adsLeftToday} left today'
                      : 'Come back tomorrow'),
                  trailing: FilledButton(
                    onPressed: appState.adsLeftToday > 0
                        ? () async {
                            final m = ScaffoldMessenger.of(context);
                            if (!AdsService.ready) {
                              AdsService.start();
                              m.showSnackBar(const SnackBar(
                                  content: Text(
                                      'No ad available right now. Try again in a moment.')));
                              return;
                            }
                            if (await AdsService.watchForCoins()) {
                              Fx.reward();
                              m.showSnackBar(SnackBar(
                                  content: Text(
                                      'Got ${AppState.adReward} coins!')));
                            }
                          }
                        : null,
                    child: const Text('Watch'),
                  ),
                ),
              ),
              Card(
                color: const Color(0xFF0E2A66),
                child: ListTile(
                  leading: const Icon(Icons.casino, color: Colors.amber, size: 34),
                  title: const Text('Daily spin',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: Text(appState.canSpin
                      ? 'Ready!'
                      : 'Come back tomorrow'),
                  trailing: FilledButton(
                    onPressed:
                        appState.canSpin ? () => showDailySpin(context) : null,
                    child: const Text('Spin'),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text('Win a game for 100 coins, finish one for 20.',
                  style: TextStyle(color: Colors.white60)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One-time purchase: pay once, own forever.
class _ProCard extends StatelessWidget {
  const _ProCard();

  @override
  Widget build(BuildContext context) {
    final m = ScaffoldMessenger.of(context);
    final msg = purchases.takeMessage();
    if (msg != null) {
      final good = msg.contains('unlocked') || msg.contains('restored');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        good ? Fx.celebrate() : Fx.error();
        m.showSnackBar(SnackBar(content: Text(msg)));
      });
    }
    final pro = appState.isPro;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
            colors: [Color(0xFF7C4DFF), Color(0xFFFF9800)]),
        border: Border.all(color: Colors.amber, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('👑', style: TextStyle(fontSize: 30)),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('Ludo Pro',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            ),
            if (pro)
              const Chip(
                  label: Text('OWNED',
                      style: TextStyle(fontWeight: FontWeight.w900))),
          ]),
          const SizedBox(height: 6),
          const Text('Pay once, own forever. No subscription.',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          const Text('Unlock every board theme, now and future ones.\n'
              'Crown badge on your profile.\n'
              'Supports the development of the game.'),
          const SizedBox(height: 14),
          if (pro)
            const Text('Thank you for supporting us! 💜',
                style: TextStyle(fontWeight: FontWeight.w900))
          else
            Row(children: [
              Expanded(
                child: FilledButton(
                  onPressed: purchases.available && !purchases.busy
                      ? purchases.buyPro
                      : null,
                  child: purchases.busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(purchases.available
                          ? 'Unlock for ${purchases.price}'
                          : 'Store unavailable'),
                ),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed:
                    purchases.available && !purchases.busy ? purchases.restore : null,
                child: const Text('Restore'),
              ),
            ]),
        ],
      ),
    );
  }
}
