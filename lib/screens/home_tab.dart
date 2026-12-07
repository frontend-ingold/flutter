import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/fx.dart';
import '../core/palette.dart';
import '../games/ludo/ludo_board.dart';
import '../models/player_setup.dart';
import '../online/lobby_screen.dart';
import 'how_to_play_screen.dart';
import 'inventory_screen.dart';
import 'rewards.dart';
import 'rewards_screen.dart';
import 'setup_screen.dart';
import 'shop_screen.dart';
import 'tournament_screen.dart';

/// Arcade-style home: header, logo, gold mode tiles, tournament banner.
class HomeTab extends StatelessWidget {
  const HomeTab({super.key, required this.onOpenProfile});

  final VoidCallback onOpenProfile;

  void _push(BuildContext context, Widget w) {
    Fx.tap();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
  }

  void _go(BuildContext context, GameKind kind, PlayMode mode) =>
      _push(context, SetupScreen(kind: kind, mode: mode));

  void _snakes(BuildContext context) {
    Fx.tap();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0E2A66),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Snakes & Ladders',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.smart_toy),
              title: const Text('vs Computer'),
              onTap: () {
                Navigator.pop(c);
                _go(context, GameKind.snakes, PlayMode.vsComputer);
              },
            ),
            ListTile(
              leading: const Icon(Icons.groups),
              title: const Text('With friends'),
              onTap: () {
                Navigator.pop(c);
                _go(context, GameKind.snakes, PlayMode.local);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A4FB5), Color(0xFF123A8C), Color(0xFF0B2766)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
        child: Column(
          children: [
            // Header.
            ListenableBuilder(
              listenable: appState,
              builder: (context, _) => Row(
                children: [
                  GestureDetector(
                    onTap: onOpenProfile,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF1E1A33),
                        border: Border.all(color: Colors.amber, width: 3),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        appState.avatarEmoji,
                        style: const TextStyle(fontSize: 25),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      appState.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: CurrencyBar(
                          onTap: () => _push(context, const ShopScreen())),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Daily rewards & spin',
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(6),
                    constraints:
                        const BoxConstraints(minWidth: 40, minHeight: 40),
                    icon: Badge(
                      isLabelVisible: appState.hasRewardWaiting,
                      smallSize: 10,
                      child: Icon(
                        Icons.card_giftcard,
                        color: appState.hasRewardWaiting
                            ? Colors.amber
                            : Colors.white54,
                      ),
                    ),
                    onPressed: () => _push(context, const RewardsScreen()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            const Expanded(
              flex: 5,
              child: FittedBox(fit: BoxFit.scaleDown, child: _Logo()),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Expanded(
                    child: _Tile(
                      label: 'ONLINE',
                      icon: Icons.public,
                      onTap: () => _push(context, const OnlineLobbyScreen()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Tile(
                      label: 'FRIENDS',
                      icon: Icons.favorite,
                      onTap: () => _go(context, GameKind.ludo, PlayMode.local),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Expanded(
                    child: _Tile(
                      label: 'COMPUTER',
                      icon: Icons.smart_toy,
                      onTap: () =>
                          _go(context, GameKind.ludo, PlayMode.vsComputer),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Tile(
                      label: 'PASS N PLAY',
                      icon: Icons.groups,
                      onTap: () => _go(context, GameKind.ludo, PlayMode.local),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => _push(context, const TournamentScreen()),
              child: Container(
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(35),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFC107), Color(0xFFFF8F00)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: .4),
                      blurRadius: 16,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('👑', style: TextStyle(fontSize: 28)),
                      SizedBox(width: 10),
                      Text(
                        'TOURNAMENT',
                        style: TextStyle(
                          color: Color(0xFF3A1F00),
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Small(
                    label: 'SNAKES &\nLADDERS',
                    emoji: '🐍',
                    onTap: () => _snakes(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Small(
                    label: 'INVENTORY',
                    emoji: '🎨',
                    onTap: () => _push(context, const InventoryScreen()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Small(
                    label: 'HOW TO\nPLAY',
                    emoji: '❓',
                    onTap: () => _push(context, const HowToPlayScreen()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Original logo: colored letter bubbles over a mini board.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    const letters = ['L', 'U', 'D', 'O'];
    return Column(
      children: [
        const Text('👑', style: TextStyle(fontSize: 34)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                width: 52,
                height: 52,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(
                    color: playerColors[[0, 1, 2, 3][i]],
                    width: 5,
                  ),
                ),
                child: Text(
                  letters[i],
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: playerColors[i],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: 120,
          height: 120,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.amber, width: 3),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: const CustomPaint(painter: LudoBoardPainter([0, 1, 2, 3])),
            ),
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [Color(0xFF2E6FD8), Color(0xFF1546A0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          border: Border.all(color: Colors.amber, width: 3),
          boxShadow: const [
            BoxShadow(
              color: Colors.black38,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: Colors.amber),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Small extends StatelessWidget {
  const _Small({required this.label, required this.emoji, required this.onTap});
  final String label;
  final String emoji;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 78,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: const Color(0xFF0E2A66),
          border: Border.all(
            color: Colors.amber.withValues(alpha: .7),
            width: 2,
          ),
        ),
        // Scales down instead of overflowing on small screens / big fonts.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 26)),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
