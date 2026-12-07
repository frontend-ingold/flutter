import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../online/online_service.dart';
import 'app_state.dart';
import 'progress.dart';

/// One row of the leaderboard.
class LeaderEntry {
  const LeaderEntry(this.uid, this.name, this.avatar, this.rankPoints, this.level);
  final String uid, name, avatar;
  final int rankPoints, level;
}

/// Cloud save (signed-in players) and the rank leaderboard (everyone online).
///
/// * `saves/{uid}`: the player's whole progress; only for Google/Facebook
///   accounts, so it follows them to a new phone.
/// * `leaderboard/{uid}`: name, avatar, rank points, level. Public to read.
///   The leaderboard is honor-based: Firestore rules only slow cheating (see
///   firestore.rules), they cannot prove a game was really played.
class CloudService {
  static Timer? _debounce;
  static bool _started = false;

  static User? get _user =>
      OnlineService.available ? FirebaseAuth.instance.currentUser : null;

  /// Starts auto-upload after local saves, and pulls the cloud copy once.
  static Future<void> start() async {
    if (_started) return;
    _started = true;
    appState.onSaved = () {
      _debounce?.cancel();
      _debounce = Timer(const Duration(seconds: 6), push);
    };
    await pull();
  }

  /// Uploads progress (accounts) and the leaderboard entry.
  static Future<void> push() async {
    final u = _user;
    if (u == null) return;
    final db = FirebaseFirestore.instance;
    try {
      if (!u.isAnonymous) {
        await db.collection('saves').doc(u.uid).set({
          ...appState.progressMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await db.collection('leaderboard').doc(u.uid).set({
        'name': appState.name,
        'avatar': appState.avatarEmoji,
        'rankPoints': appState.rankPoints,
        'level': appState.level,
        'season': appState.season,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Offline or rules not deployed: local play is unaffected.
    }
  }

  /// If this account has a cloud save with more XP than this phone, use it.
  /// Otherwise upload this phone's progress.
  static Future<void> pull() async {
    final u = _user;
    if (u == null || u.isAnonymous) return;
    try {
      final d =
          await FirebaseFirestore.instance.collection('saves').doc(u.uid).get();
      final data = d.data();
      if (data != null && ((data['xp'] as num?)?.toInt() ?? 0) > appState.xp) {
        data.remove('updatedAt');
        appState.adoptCloud(data);
      } else {
        await push();
      }
    } catch (_) {}
  }

  /// Top players of the current season, best first (up to [limit]).
  static Future<List<LeaderEntry>> topPlayers({int limit = 50}) async {
    final snap = await FirebaseFirestore.instance
        .collection('leaderboard')
        .orderBy('rankPoints', descending: true)
        .limit(limit * 2)
        .get();
    final now = seasonOf(DateTime.now());
    return [
      for (final d in snap.docs)
        if ((d.data()['season'] as String? ?? now) == now)
          LeaderEntry(
            d.id,
            d.data()['name'] as String? ?? 'Player',
            d.data()['avatar'] as String? ?? '🙂',
            (d.data()['rankPoints'] as num?)?.toInt() ?? 0,
            (d.data()['level'] as num?)?.toInt() ?? 1,
          )
    ].take(limit).toList();
  }
}
