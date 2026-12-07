import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/fx.dart';
import '../core/progress.dart';
import '../widgets/wood_frame.dart';
import 'rewards.dart';

/// Daily streak, daily missions and achievements.
class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Rewards'),
          actions: const [
            Padding(padding: EdgeInsets.only(right: 12), child: CurrencyBar()),
          ],
          bottom: const TabBar(tabs: [
            Tab(text: 'Daily'),
            Tab(text: 'Achievements'),
          ]),
        ),
        body: TableBackground(
          child: ListenableBuilder(
            listenable: appState,
            builder: (context, _) => TabBarView(
              children: [
                _DailyTab(),
                _AchievementsTab(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _snack(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

// --- daily ---------------------------------------------------------------------------

class _DailyTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final canClaim = appState.canClaimStreak;
    final run = canClaim ? appState.nextRun : appState.shownRun;
    // Day (1..7) highlighted in the strip.
    final day = run == 0 ? 1 : ((run - 1) % 7) + 1;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Text('🔥', style: TextStyle(fontSize: 26)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      appState.shownRun > 0
                          ? 'Login streak: ${appState.shownRun} day${appState.shownRun == 1 ? '' : 's'}'
                          : 'Start your login streak!',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w900)),
                ),
              ]),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var d = 1; d <= 7; d++)
                    Expanded(
                      child: _DayTile(
                        day: d,
                        reward: streakRewards[d - 1],
                        state: d < day || (d == day && !canClaim)
                            ? _DayState.claimed
                            : d == day
                                ? _DayState.today
                                : _DayState.locked,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: canClaim
                      ? () {
                          final r = appState.claimStreak();
                          if (r != null) {
                            Fx.reward();
                            _snack(context,
                                '+${r.coins} coins${r.gems > 0 ? ' +${r.gems} gems' : ''}');
                            for (final n in appState.takeNotes()) {
                              Fx.celebrate();
                              _snack(context, n);
                            }
                          }
                        }
                      : null,
                  child: Text(canClaim
                      ? 'Claim day $day reward'
                      : 'Come back tomorrow to keep the streak'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: const Color(0xFF0E2A66),
          child: ListTile(
            leading: const Icon(Icons.casino, color: Colors.amber, size: 34),
            title: const Text('Daily spin',
                style: TextStyle(fontWeight: FontWeight.w900)),
            subtitle:
                Text(appState.canSpin ? 'Ready!' : 'Come back tomorrow'),
            trailing: FilledButton(
              onPressed: appState.canSpin
                  ? () {
                      Fx.tap();
                      showDailySpin(context);
                    }
                  : null,
              child: const Text('Spin'),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Daily missions',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        const Text('New missions every day. Finish all 3 for a bonus.',
            style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 10),
        for (final m in appState.todaysMissions) _MissionTile(m),
      ],
    );
  }
}

Widget _card({required Widget child}) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFF0E2A66),
        border: Border.all(color: Colors.amber.withValues(alpha: .7), width: 1.5),
      ),
      child: child,
    );

enum _DayState { claimed, today, locked }

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day, required this.reward, required this.state});
  final int day;
  final StreakReward reward;
  final _DayState state;

  @override
  Widget build(BuildContext context) {
    final today = state == _DayState.today;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: today
            ? Colors.amber.withValues(alpha: .25)
            : Colors.white.withValues(alpha: .06),
        border: Border.all(
            color: today ? Colors.amber : Colors.white12, width: today ? 2 : 1),
      ),
      child: Column(
        children: [
          Text('D$day',
              style: const TextStyle(fontSize: 11, color: Colors.white60)),
          const SizedBox(height: 4),
          state == _DayState.claimed
              ? const Icon(Icons.check_circle, color: Colors.greenAccent, size: 20)
              : Text(reward.gems > 0 ? '💎' : '🪙',
                  style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 2),
          Text('${reward.coins}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _MissionTile extends StatelessWidget {
  const _MissionTile(this.m);
  final Mission m;

  @override
  Widget build(BuildContext context) {
    final count = appState.missionCount(m);
    final done = appState.missionDone(m);
    final paid = appState.missionPaid(m);
    return Card(
      color: const Color(0xFF0E2A66),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.title,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: count / m.target,
                      minHeight: 8,
                      color: done ? Colors.greenAccent : Colors.amber,
                      backgroundColor: Colors.white12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                      '$count / ${m.target}   •   🪙 ${m.coins}${m.gems > 0 ? '  💎 ${m.gems}' : ''}',
                      style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            paid
                ? const Icon(Icons.check_circle, color: Colors.greenAccent)
                : FilledButton(
                    onPressed: done
                        ? () {
                            final msg = appState.claimMission(m);
                            if (msg != null) {
                              Fx.reward();
                              _snack(context, msg);
                            }
                          }
                        : null,
                    child: const Text('Claim'),
                  ),
          ],
        ),
      ),
    );
  }
}

// --- achievements -----------------------------------------------------------------------

class _AchievementsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final stats = appState.statSnapshot();
    final done = appState.unlocked.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('$done / ${achievements.length} unlocked',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        for (final a in achievements)
          _AchievementTile(
              a: a,
              unlocked: appState.unlocked.contains(a.id),
              value: (stats[a.stat] ?? 0).clamp(0, a.target).toInt()),
      ],
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile(
      {required this.a, required this.unlocked, required this.value});
  final Achievement a;
  final bool unlocked;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: unlocked ? 1 : .7,
      child: Card(
        color: const Color(0xFF0E2A66),
        child: ListTile(
          leading: Text(unlocked ? a.emoji : '🔒',
              style: const TextStyle(fontSize: 30)),
          title: Text(a.title,
              style: const TextStyle(fontWeight: FontWeight.w900)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(a.desc),
              if (!unlocked) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: value / a.target,
                    minHeight: 6,
                    color: Colors.amber,
                    backgroundColor: Colors.white12,
                  ),
                ),
                const SizedBox(height: 2),
                Text('$value / ${a.target}',
                    style: const TextStyle(color: Colors.white60, fontSize: 11)),
              ],
            ],
          ),
          trailing: Text('💎 ${a.gems}',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: unlocked ? Colors.greenAccent : Colors.white60)),
        ),
      ),
    );
  }
}

/// Start-up popups: season result, then today's login reward.
Future<void> showStartupPopups(BuildContext context) async {
  if (!appState.autoPopups) return;
  final note = appState.takeSeasonNote();
  if (note != null && context.mounted) {
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('New season!'),
        content: Text(note),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))
        ],
      ),
    );
  }
  if (!context.mounted || !appState.canClaimStreak) return;
  final run = appState.nextRun;
  final r = streakRewardFor(run);
  final claim = await showDialog<bool>(
    context: context,
    builder: (c) => Dialog(
      backgroundColor: const Color(0xFF0E2A66),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Colors.amber, width: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔥', style: TextStyle(fontSize: 48)),
            Text(run == 1 ? 'Daily reward' : 'Day $run streak!',
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Colors.amber)),
            const SizedBox(height: 8),
            Text(
                '🪙 ${r.coins} coins${r.gems > 0 ? '   💎 ${r.gems} gems' : ''}',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Come back every day for bigger rewards.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.amber,
                  foregroundColor: Colors.black87),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('CLAIM',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ),
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Later')),
          ],
        ),
      ),
    ),
  );
  if (claim == true && appState.claimStreak() != null) Fx.reward();
}
