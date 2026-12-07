import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../core/cloud_service.dart';
import '../core/rank.dart';
import '../online/online_service.dart';
import '../widgets/wood_frame.dart';

/// Top players of this season by rank points.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late Future<List<LeaderEntry>> _future = _load();

  Future<List<LeaderEntry>> _load() async {
    if (!OnlineService.available) {
      throw StateError('The leaderboard needs an internet connection');
    }
    await OnlineService.instance.signIn(); // guests read it anonymously
    await CloudService.push(); // make sure you are on the board
    return CloudService.topPlayers();
  }

  String? get _me => OnlineService.available
      ? FirebaseAuth.instance.currentUser?.uid
      : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: TableBackground(
        child: FutureBuilder<List<LeaderEntry>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off, size: 48, color: Colors.white54),
                      const SizedBox(height: 12),
                      const Text('Could not load the leaderboard',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      const Text('Check your internet connection and try again.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white60)),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () => setState(() => _future = _load()),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }
            final list = snap.data!;
            if (list.isEmpty) {
              return const Center(child: Text('No players yet. Win a game!'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final e = list[i];
                final mine = e.uid == _me;
                final t = tierFor(e.rankPoints);
                return Card(
                  color: mine ? const Color(0xFF3B2A8F) : const Color(0xFF0E2A66),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                        color: mine ? Colors.amber : Colors.transparent, width: 2),
                  ),
                  child: ListTile(
                    leading: SizedBox(
                      width: 78,
                      child: Row(children: [
                        SizedBox(
                          width: 34,
                          child: Text(
                              i < 3 ? ['🥇', '🥈', '🥉'][i] : '${i + 1}',
                              style: TextStyle(
                                  fontSize: i < 3 ? 24 : 16,
                                  fontWeight: FontWeight.w900)),
                        ),
                        Text(e.avatar, style: const TextStyle(fontSize: 28)),
                      ]),
                    ),
                    title: Text(mine ? '${e.name} (you)' : e.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w900)),
                    subtitle: Text('${t.emoji} ${t.name}  •  Level ${e.level}'),
                    trailing: Text('${e.rankPoints} RP',
                        style: TextStyle(
                            fontWeight: FontWeight.w900, color: t.color)),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
