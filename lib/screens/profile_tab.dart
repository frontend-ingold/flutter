import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/auth_service.dart';
import 'leaderboard_screen.dart';
import '../core/progress.dart';
import '../core/rank.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final _name = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name.text = appState.name;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _pickAvatar() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1B1538),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choose your avatar',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (var i = 0; i < avatarEmojis.length; i++)
                    GestureDetector(
                      onTap: () {
                        appState.setAvatar(i);
                        Navigator.pop(c);
                      },
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF2A2250),
                          border: Border.all(
                            color: i == appState.avatar
                                ? Colors.amber
                                : Colors.white12,
                            width: 3,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          avatarEmojis[i],
                          style: const TextStyle(fontSize: 32),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text(
            'Profile',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 20),
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1E1A33),
                      border: Border.all(color: Colors.amber, width: 5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withValues(alpha: .45),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      appState.avatarEmoji,
                      style: const TextStyle(fontSize: 62),
                    ),
                  ),
                  if (appState.isPro)
                    const Positioned(
                      left: 0,
                      top: 0,
                      child: Text('👑', style: TextStyle(fontSize: 34)),
                    ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: const Icon(Icons.edit, size: 18),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          TextField(
            controller: _name,
            maxLength: 12,
            textInputAction: TextInputAction.done,
            onSubmitted: appState.setName,
            onTapOutside: (_) {
              appState.setName(_name.text);
              FocusScope.of(context).unfocus();
            },
            decoration: InputDecoration(
              labelText: 'Your name',
              prefixIcon: const Icon(Icons.badge_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          if (AuthService.providerLabel != null) ...[
            const SizedBox(height: 8),
            Text(
              'Signed in with ${AuthService.providerLabel}'
              '${AuthService.email != null ? ' (${AuthService.email})' : ''}',
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          const _RankCard(),
          const SizedBox(height: 12),
          const _LevelCard(),
          const SizedBox(height: 16),
          const Text(
            'Your stats',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          _StatCard(
            title: 'Ludo',
            icon: Icons.grid_view_rounded,
            color: const Color(0xFFE53935),
            played: appState.ludoPlayed,
            won: appState.ludoWon,
          ),
          const SizedBox(height: 12),
          _StatCard(
            title: 'Snakes & Ladders',
            icon: Icons.stairs_rounded,
            color: const Color(0xFF2E7D32),
            played: appState.snakePlayed,
            won: appState.snakeWon,
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.played,
    required this.won,
  });

  final String title;
  final IconData icon;
  final Color color;
  final int played;
  final int won;

  @override
  Widget build(BuildContext context) {
    final rate = played == 0 ? 0 : (won * 100 / played).round();
    Widget stat(String label, String value) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: .06),
        border: Border.all(color: color.withValues(alpha: .6), width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              stat('Played', '$played'),
              stat('Won', '$won'),
              stat('Win rate', '$rate%'),
            ],
          ),
        ],
      ),
    );
  }
}

/// Current rank tier, rank points, and progress to the next tier.
class _RankCard extends StatelessWidget {
  const _RankCard();

  @override
  Widget build(BuildContext context) {
    final rp = appState.rankPoints;
    final i = tierIndexFor(rp);
    final t = rankTiers[i];
    final next = i + 1 < rankTiers.length ? rankTiers[i + 1] : null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            t.color.withValues(alpha: .30),
            Colors.white.withValues(alpha: .05),
          ],
        ),
        border: Border.all(color: t.color, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(t.emoji, style: const TextStyle(fontSize: 40)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'RANK',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 3,
                        color: Colors.white60,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      t.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$rp RP',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: t.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: tierProgress(rp),
              minHeight: 10,
              color: t.color,
              backgroundColor: Colors.white12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            next == null
                ? 'Top rank reached!'
                : '${next.minRp - rp} RP to ${next.name} ${next.emoji}',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
              ),
              icon: const Icon(Icons.leaderboard),
              label: const Text('Leaderboard'),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Season ends in ${seasonDaysLeft(DateTime.now())} days  •  '
            'Win +20 RP (online +30)  •  Loss -8 (online -15)',
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// Player level and XP progress.
class _LevelCard extends StatelessWidget {
  const _LevelCard();

  @override
  Widget build(BuildContext context) {
    final xp = appState.xp;
    final lv = levelFor(xp);
    final a = xpForLevel(lv), b = xpForLevel(lv + 1);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: .06),
        border: Border.all(color: Colors.lightBlueAccent.withValues(alpha: .6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🌟', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Level $lv',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text('$xp XP', style: const TextStyle(color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ((xp - a) / (b - a)).clamp(0.0, 1.0).toDouble(),
              minHeight: 10,
              color: Colors.lightBlueAccent,
              backgroundColor: Colors.white12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${b - xp} XP to level ${lv + 1}  •  each level pays coins',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
