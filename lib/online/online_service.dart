import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';

class RoomPlayer {
  const RoomPlayer(this.uid, this.name, this.avatar);

  final String uid;
  final String name;
  final String avatar;

  Map<String, dynamic> toMap() => {'uid': uid, 'name': name, 'avatar': avatar};

  static RoomPlayer fromMap(Map<String, dynamic> m) => RoomPlayer(
    m['uid'] as String,
    m['name'] as String? ?? 'Player',
    m['avatar'] as String? ?? '🙂',
  );
}

class RoomInfo {
  RoomInfo({
    required this.code,
    required this.game,
    required this.hostUid,
    required this.status,
    required this.maxPlayers,
    required this.players,
    required this.state,
    this.isPublic = false,
    this.touched,
    this.fromCache = false,
  });

  final String code;
  final String game; // ludo | snakes
  final String hostUid;
  final String status; // waiting | playing | finished | closed
  final int maxPlayers;
  final List<RoomPlayer> players;
  final Map<String, dynamic>? state;
  final bool isPublic; // listed for quick match
  final DateTime? touched; // last host heartbeat (or creation)
  final bool fromCache; // true while this phone is offline

  static RoomInfo fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return RoomInfo(
      code: d.id,
      game: m['game'] as String? ?? 'ludo',
      hostUid: m['hostUid'] as String,
      status: m['status'] as String,
      maxPlayers: m['maxPlayers'] as int,
      players: [
        for (final p in (m['players'] as List? ?? const []))
          RoomPlayer.fromMap((p as Map).cast<String, dynamic>()),
      ],
      state: (m['state'] as Map?)?.cast<String, dynamic>(),
      isPublic: m['public'] == true,
      touched: ((m['beat'] ?? m['createdAt']) as Timestamp?)?.toDate(),
      fromCache: d.metadata.isFromCache,
    );
  }
}

/// A request from a player, waiting for the host to process it.
class RoomAction {
  const RoomAction(this.id, this.uid, this.type, this.token);

  final String id;
  final String uid;
  final String type; // roll | move
  final int token;
}

/// Online rooms on Firestore. The room host's phone acts as the referee.
class OnlineService {
  OnlineService._();
  static final OnlineService instance = OnlineService._();

  static bool _initialized = false;
  static bool get available => _initialized;

  /// Starts Firebase. Offline play keeps working if this fails.
  static Future<void> init() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _rooms =>
      _db.collection('rooms');

  /// Guest login. Returns the player's id.
  Future<String> signIn() async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
    return user!.uid;
  }

  String get uid => FirebaseAuth.instance.currentUser!.uid;

  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  String _newCode() {
    final r = Random.secure();
    return String.fromCharCodes([
      for (var i = 0; i < 6; i++)
        _alphabet.codeUnitAt(r.nextInt(_alphabet.length)),
    ]);
  }

  /// Creates a room and returns its code.
  Future<String> createRoom({
    required String game,
    required int maxPlayers,
    required RoomPlayer me,
    bool isPublic = false,
  }) async {
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = _newCode();
      final ref = _rooms.doc(code);
      final ok = await _db.runTransaction<bool>((tx) async {
        if ((await tx.get(ref)).exists) return false;
        tx.set(ref, {
          'game': game,
          'hostUid': me.uid,
          'status': 'waiting',
          'public': isPublic,
          'maxPlayers': maxPlayers,
          'playerUids': [me.uid],
          'players': [me.toMap()],
          'createdAt': FieldValue.serverTimestamp(),
          // When the room was opened (old rooms are cleaned up by their host).
          'expireAt': Timestamp.fromDate(
            DateTime.now().add(const Duration(hours: 24)),
          ),
        });
        return true;
      });
      if (ok) return code;
    }
    throw StateError('Could not create a room, try again');
  }

  /// Joins a room. Returns null on success, or a message explaining why not.
  Future<String?> joinRoom(String rawCode, RoomPlayer me) async {
    final code = rawCode.trim().toUpperCase();
    final ref = _rooms.doc(code);
    try {
      return await _db.runTransaction<String?>((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists) return 'No room with that code';
        final room = RoomInfo.fromDoc(snap);
        if (room.players.any((p) => p.uid == me.uid)) return null; // rejoin
        if (room.status != 'waiting') return 'That game has already started';
        if (room.players.length >= room.maxPlayers) return 'That room is full';
        tx.update(ref, {
          'players': [...room.players.map((p) => p.toMap()), me.toMap()],
          'playerUids': [...room.players.map((p) => p.uid), me.uid],
        });
        return null;
      });
    } on FirebaseException catch (e) {
      return 'Could not join (${e.code})';
    }
  }

  /// Open quick-match rooms for [maxPlayers], freshest first. Rooms whose host
  /// has gone quiet are skipped.
  Future<List<RoomInfo>> findPublicRooms(String game, int maxPlayers) async {
    final q = await _rooms
        .where('public', isEqualTo: true)
        .where('game', isEqualTo: game)
        .where('status', isEqualTo: 'waiting')
        .where('maxPlayers', isEqualTo: maxPlayers)
        .limit(15)
        .get();
    final now = DateTime.now();
    final rooms = [for (final d in q.docs) RoomInfo.fromDoc(d)].where((r) {
      final t = r.touched;
      return r.players.length < r.maxPlayers &&
          t != null &&
          now.difference(t).inSeconds < 60;
    }).toList()..sort((a, b) => b.touched!.compareTo(a.touched!));
    return rooms;
  }

  /// Deletes this player's own rooms that are over or long abandoned. The free
  /// plan has no automatic cleanup, so each host tidies up after themselves.
  Future<void> cleanupMyRooms() async {
    try {
      final q = await _rooms.where('hostUid', isEqualTo: uid).limit(25).get();
      final now = DateTime.now();
      for (final d in q.docs) {
        final m = d.data();
        final created = (m['createdAt'] as Timestamp?)?.toDate();
        final over = m['status'] == 'finished' || m['status'] == 'closed';
        final old = created != null && now.difference(created).inHours >= 3;
        if (over || old) {
          await deleteRoom(d.id);
        }
      }
    } catch (_) {
      // Housekeeping only: never bother the player with it.
    }
  }

  /// Leaves the lobby (only while waiting).
  Future<void> leaveLobby(String code, String myUid) async {
    final ref = _rooms.doc(code);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final room = RoomInfo.fromDoc(snap);
      if (room.status != 'waiting' || room.hostUid == myUid) return;
      final left = room.players.where((p) => p.uid != myUid).toList();
      tx.update(ref, {
        'players': [for (final p in left) p.toMap()],
        'playerUids': [for (final p in left) p.uid],
      });
    });
  }

  /// Live room. Includes metadata changes so a phone can tell "offline"
  /// ([RoomInfo.fromCache]) apart from "nothing is happening".
  Stream<RoomInfo?> watchRoom(String code) => _rooms
      .doc(code)
      .snapshots(includeMetadataChanges: true)
      .map((d) => d.exists ? RoomInfo.fromDoc(d) : null);

  /// One-off read of a room (null if it does not exist).
  Future<RoomInfo?> getRoom(String code) async {
    final d = await _rooms.doc(code).get();
    return d.exists ? RoomInfo.fromDoc(d) : null;
  }

  // --- host ---------------------------------------------------------------

  /// Starts the game. [players] replaces the player list (used to add bots).
  Future<void> startGame(
    String code,
    Map<String, dynamic> state, {
    List<RoomPlayer>? players,
  }) => _rooms.doc(code).update({
    'status': 'playing',
    'state': state,
    if (players != null) 'players': [for (final p in players) p.toMap()],
  });

  /// Publishes a new state. [status] changes the room status too (a rematch
  /// puts a finished room back to 'playing').
  Future<void> writeState(
    String code,
    Map<String, dynamic> state, {
    bool finished = false,
    String? status,
  }) => _rooms.doc(code).update({
    'state': state,
    if (finished) 'status': 'finished',
    'status': ?status,
  });

  /// Tells everyone the host is still here (also a write, so it wakes watchers).
  Future<void> heartbeat(String code) =>
      _rooms.doc(code).update({'beat': FieldValue.serverTimestamp()});

  Future<void> deleteRoom(String code) async {
    try {
      await _clearReactions(code);
      await _rooms.doc(code).delete();
    } catch (_) {}
  }

  Future<void> _clearReactions(String code) async {
    try {
      final q = await _rooms.doc(code).collection('reactions').limit(100).get();
      for (final d in q.docs) {
        await d.reference.delete();
      }
    } catch (_) {}
  }

  Future<void> closeRoom(String code) async {
    try {
      await _rooms.doc(code).update({'status': 'closed'});
    } catch (_) {}
  }

  /// New requests from players, oldest first.
  Stream<List<RoomAction>> watchActions(String code) => _rooms
      .doc(code)
      .collection('actions')
      .orderBy('at')
      .snapshots()
      .map(
        (q) => [
          for (final d in q.docs)
            if (d.data()['at'] != null)
              RoomAction(
                d.id,
                d.data()['uid'] as String,
                d.data()['type'] as String,
                (d.data()['token'] as int?) ?? -1,
              ),
        ],
      );

  Future<void> deleteAction(String code, String id) =>
      _rooms.doc(code).collection('actions').doc(id).delete();

  // --- reactions (emoji) ---------------------------------------------------

  Future<void> sendReaction(String code, int emoji) => _rooms
      .doc(code)
      .collection('reactions')
      .add({'uid': uid, 'emoji': emoji, 'at': FieldValue.serverTimestamp()});

  /// Reactions from other players that arrive while listening.
  Stream<({String uid, int emoji})> watchReactions(String code) {
    var first = true;
    return _rooms
        .doc(code)
        .collection('reactions')
        .orderBy('at', descending: true)
        .limit(10)
        .snapshots()
        .expand((q) {
          final out = <({String uid, int emoji})>[];
          if (!first) {
            for (final c in q.docChanges) {
              if (c.type != DocumentChangeType.added) continue;
              final m = c.doc.data();
              if (m == null || m['at'] == null) continue;
              out.add((
                uid: m['uid'] as String,
                emoji: (m['emoji'] as int?) ?? 0,
              ));
            }
          }
          first = false;
          return out;
        });
  }

  // --- players ------------------------------------------------------------

  Future<void> sendAction(String code, String type, {int token = -1}) =>
      _rooms.doc(code).collection('actions').add({
        'uid': uid,
        'type': type,
        'token': token,
        'at': FieldValue.serverTimestamp(),
      });
}
