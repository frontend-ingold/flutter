import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/bot_profiles.dart';
import '../core/invite.dart';
import '../core/palette.dart';
import '../widgets/avatar_view.dart';
import '../widgets/pawn.dart';
import '../widgets/wood_frame.dart';
import 'ludo_host.dart' show seatIdsFor;
import 'active_room.dart';
import 'match_search_view.dart';
import 'online_games.dart';
import 'online_service.dart';

/// Entry point for online play: sign in as a guest, then create or join a room.
class OnlineLobbyScreen extends StatefulWidget {
  const OnlineLobbyScreen({super.key});

  @override
  State<OnlineLobbyScreen> createState() => _OnlineLobbyScreenState();
}

class _OnlineLobbyScreenState extends State<OnlineLobbyScreen> {
  String? _uid;
  String? _error;
  bool _busy = false;
  String _game = 'ludo';
  RoomInfo? _rejoin; // a game this phone can go back to

  @override
  void initState() {
    super.initState();
    _signIn();
  }

  Future<void> _signIn() async {
    setState(() => _error = null);
    try {
      if (!OnlineService.available) {
        throw StateError('Online play is not set up');
      }
      final uid = await OnlineService.instance.signIn();
      if (mounted) setState(() => _uid = uid);
      OnlineService.instance.cleanupMyRooms(); // fire and forget
      _findRejoin(uid);
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              _error = 'Could not connect. Check your internet and try again.',
        );
      }
    }
  }

  /// Offers to go back into a game that is still running (app was closed).
  Future<void> _findRejoin(String uid) async {
    try {
      final code = await ActiveRoom.load();
      if (code == null) return;
      final r = await OnlineService.instance.getRoom(code);
      final inGame =
          r != null &&
          r.status == 'playing' &&
          (r.state?['uids'] as List?)?.contains(uid) == true;
      if (!inGame) {
        await ActiveRoom.clear();
        return;
      }
      if (mounted) setState(() => _rejoin = r);
    } catch (_) {
      // Not being able to check just means no rejoin offer.
    }
  }

  void _rejoinGame() {
    final r = _rejoin!;
    // A returning host gets the referee back, rebuilt from the saved state.
    final host = r.hostUid == _uid ? restoreOnlineHost(r.game, r.state!) : null;
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => onlineGameScreen(
              r.game,
              code: r.code,
              myUid: _uid!,
              host: host,
            ),
          ),
        )
        .then((_) => _findRejoin(_uid!));
  }

  RoomPlayer get _me => RoomPlayer(_uid!, appState.name, appState.avatarEmoji);

  /// Quick match: join an open public room, or open one and wait for others.
  Future<void> _quick(int n) async {
    setState(() => _busy = true);
    try {
      final svc = OnlineService.instance;
      for (final r in await svc.findPublicRooms(_game, n)) {
        if (await svc.joinRoom(r.code, _me) == null) {
          if (mounted) _openRoom(r.code);
          return;
        }
      }
      final code = await svc.createRoom(
        game: _game,
        maxPlayers: n,
        me: _me,
        isPublic: true,
      );
      if (mounted) _openRoom(code);
    } catch (_) {
      _toast('Could not start quick match. Check your internet and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openRoom(String code) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoomScreen(code: code, myUid: _uid!),
      ),
    );
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${onlineGameTitle(_game)} · Online')),
      body: TableBackground(
        child: _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off,
                        size: 48,
                        color: Colors.white54,
                      ),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _signIn,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              )
            : _uid == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Play online',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pick a game and get matched with real players. No room codes: the match starts automatically.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  if (_rejoin != null) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: const Color(0xFF2E7D32).withValues(alpha: .35),
                        border: Border.all(
                          color: Colors.greenAccent,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.replay_circle_filled,
                            color: Colors.greenAccent,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Your ${onlineGameTitle(_rejoin!.game)} game is still going',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          FilledButton(
                            onPressed: _rejoinGame,
                            child: const Text('Rejoin'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SegmentedButton<String>(
                    segments: [
                      for (final g in onlineGames)
                        ButtonSegment(
                          value: g,
                          label: Text(onlineGameTitle(g)),
                        ),
                    ],
                    selected: {_game},
                    onSelectionChanged: (s) => setState(() => _game = s.first),
                  ),
                  const SizedBox(height: 18),
                  _card(
                    title: 'Find a match',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Choose how many players. If not enough people are online, computer players fill the empty seats.',
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            for (final (n, label, icon, color) in const [
                              (2, '1 vs 1', Icons.bolt, Color(0xFF43A047)),
                              (3, '3 players', Icons.group, Color(0xFF8E24AA)),
                              (4, '4 players', Icons.groups, Color(0xFF1E88E5)),
                            ]) ...[
                              Expanded(
                                child: SizedBox(
                                  height: 54,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: color,
                                      padding: EdgeInsets.zero,
                                    ),
                                    onPressed: _busy ? null : () => _quick(n),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(icon, size: 20),
                                        Text(
                                          label,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (n != 4) const SizedBox(width: 8),
                            ],
                          ],
                        ),
                        if (_busy)
                          const Padding(
                            padding: EdgeInsets.only(top: 14),
                            child: LinearProgressIndicator(),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      color: Colors.white.withValues(alpha: .06),
      border: Border.all(color: Colors.white12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

/// The waiting room: shows the code and who has joined. The host starts the game.
class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, required this.code, required this.myUid});

  final String code;
  final String myUid;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  StreamSubscription<RoomInfo?>? _sub;
  RoomInfo? _room;
  bool _starting = false;
  bool _gone = false;
  bool _openedGame = false;

  // Quick-match rooms (host side).
  Timer? _tick;
  int _ticks = 0;
  int _lastCount = 0;
  DateTime _countAt = DateTime.now();
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _sub = OnlineService.instance
        .watchRoom(widget.code)
        .listen(
          _onRoom,
          onError: (_) {
            if (mounted) setState(() => _gone = true);
          },
        );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  bool get _isHost => _room?.hostUid == widget.myUid;

  void _onRoom(RoomInfo? r) {
    if (!mounted) return;
    if (r == null || r.status == 'closed') {
      setState(() => _gone = true);
      return;
    }
    if (r.players.length != _lastCount) {
      _lastCount = r.players.length;
      _countAt = DateTime.now();
    }
    setState(() => _room = r);
    if (r.isPublic && _isHost && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) => _quickTick());
    }
    // A player's phone follows the host into the game once it starts.
    if (r.status == 'playing' && !_isHost && !_openedGame) {
      _openedGame = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              onlineGameScreen(r.game, code: widget.code, myUid: widget.myUid),
        ),
      );
    }
  }

  /// Once a second while hosting a quick-match room.
  void _quickTick() {
    final r = _room;
    if (!mounted || r == null || r.status != 'waiting' || _starting) return;
    _ticks++;
    if (_ticks % 8 == 0) {
      OnlineService.instance.heartbeat(widget.code).catchError((_) {});
    }
    final n = r.players.length;
    final waited = DateTime.now().difference(_countAt).inSeconds;
    // Start when full, or when enough have joined and nobody else is coming.
    if (n >= 2 && (n >= r.maxPlayers || waited >= 12)) {
      _start();
      return;
    }
    // Alone for a while: another open room may exist (two people searching at
    // once). The room with the higher code gives way to the lower one.
    if (n == 1 && _ticks >= 6 && _ticks % 3 == 0) _mergeIntoOlderRoom(r);
    // Still nobody after a while: the computer fills the empty seats.
    if (n == 1 && waited >= 15) _startWithBots(r);
  }

  Future<void> _mergeIntoOlderRoom(RoomInfo mine) async {
    if (_scanning) return;
    _scanning = true;
    try {
      final svc = OnlineService.instance;
      final me = mine.players.first;
      for (final other in await svc.findPublicRooms(
        mine.game,
        mine.maxPlayers,
      )) {
        if (other.code.compareTo(widget.code) >= 0) continue;
        if (await svc.joinRoom(other.code, me) == null) {
          await svc.deleteRoom(widget.code);
          if (!mounted) return;
          _openedGame = true; // keep this screen from reacting any more
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => RoomScreen(code: other.code, myUid: widget.myUid),
            ),
          );
          return;
        }
      }
    } catch (_) {
      // Try again on the next round.
    } finally {
      _scanning = false;
    }
  }

  /// Fills the empty seats with computer players and starts.
  Future<void> _startWithBots(RoomInfo r) async {
    if (_starting) return;
    final need = r.maxPlayers - r.players.length;
    final profiles = randomBotProfiles(need);
    final bots = [
      for (var i = 0; i < need; i++)
        RoomPlayer('bot-${i + 1}', profiles[i].name, profiles[i].avatar),
    ];
    await _launch(r, [...r.players, ...bots]);
  }

  Future<void> _start() async {
    final r = _room;
    if (r == null || r.players.length < 2) return;
    await _launch(r, r.players);
  }

  /// Starts the game with [all] as the players (host's phone).
  Future<void> _launch(RoomInfo r, List<RoomPlayer> all) async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      final host = newOnlineHost(r.game, [for (final p in all) p.uid]);
      await OnlineService.instance.startGame(
        widget.code,
        host.start(),
        players: all,
      );
      if (!mounted) return;
      _openedGame = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => onlineGameScreen(
            r.game,
            code: widget.code,
            myUid: widget.myUid,
            host: host,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _starting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not start. Try again.')),
        );
      }
    }
  }

  Future<void> _leave() async {
    if (_isHost) {
      await OnlineService.instance.deleteRoom(widget.code);
    } else {
      try {
        await OnlineService.instance.leaveLobby(widget.code, widget.myUid);
      } catch (_) {}
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_gone) {
      return Scaffold(
        appBar: AppBar(title: const Text('Room')),
        body: TableBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('This room is closed.'),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Back'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final r = _room;
    // Colors follow how many players there are right now (as in the game).
    final ids = seatIdsFor((r?.players.length ?? 2).clamp(2, 4));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(r?.isPublic == true ? 'Online match' : 'Waiting room'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _leave,
          ),
        ),
        body: TableBackground(
          child: r == null
              ? const Center(child: CircularProgressIndicator())
              : r.isPublic
              ? MatchSearchView(
                  players: r.players,
                  maxPlayers: r.maxPlayers,
                  seatColors: seatIdsFor(r.maxPlayers),
                  myUid: widget.myUid,
                  gameTitle: onlineGameTitle(r.game),
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (r.isPublic)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: Colors.white.withValues(alpha: .08),
                          border: Border.all(color: Colors.amber, width: 2),
                        ),
                        child: Column(
                          children: [
                            const SizedBox(
                              width: 30,
                              height: 30,
                              child: CircularProgressIndicator(strokeWidth: 3),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              r.players.length >= r.maxPlayers
                                  ? 'Match found!'
                                  : 'Finding players…',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      const Text(
                        'Room code',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: widget.code));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Code copied')),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: Colors.white.withValues(alpha: .08),
                            border: Border.all(color: Colors.amber, width: 2),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                widget.code,
                                style: const TextStyle(
                                  fontSize: 38,
                                  letterSpacing: 8,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Icon(Icons.copy, color: Colors.white54),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF25D366),
                              foregroundColor: Colors.white),
                          onPressed: () =>
                              shareRoomInvite(widget.code, onlineGameTitle(r.game)),
                          icon: const Icon(Icons.share),
                          label: const Text('Invite friends (WhatsApp...)',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap the code to copy it, or invite friends directly',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                    if (r.isPublic && _isHost && r.players.length == 1)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text(
                          'If nobody joins in a few seconds, computer players take the empty seats.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    Text(
                      'Players ${r.players.length}/${r.maxPlayers}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < r.maxPlayers; i++)
                      _seat(
                        i < r.players.length ? r.players[i] : null,
                        i < r.players.length ? ids[i] : null,
                        r.hostUid,
                      ),
                    const SizedBox(height: 20),
                    if (_isHost && !r.isPublic)
                      SizedBox(
                        height: 56,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFFB300),
                            foregroundColor: Colors.black87,
                          ),
                          onPressed: r.players.length >= 2 && !_starting
                              ? _start
                              : null,
                          icon: const Icon(Icons.play_arrow_rounded, size: 28),
                          label: Text(
                            r.players.length >= 2
                                ? 'Start game'
                                : 'Waiting for players…',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      )
                    else if (!r.isPublic)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text(
                          'Waiting for the host to start the game…',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _seat(RoomPlayer? p, int? colorId, String hostUid) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            height: 44,
            child: colorId == null
                ? null
                : Pawn(colorId: colorId, width: 36, height: 44),
          ),
          const SizedBox(width: 10),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1E1A33),
              border: Border.all(
                color: colorId == null ? Colors.white24 : playerColors[colorId],
                width: 3,
              ),
            ),
            alignment: Alignment.center,
            child: p == null
                ? const Text('…', style: TextStyle(fontSize: 22))
                : AvatarView(p.avatar, size: 40),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              p == null
                  ? 'Waiting…'
                  : p.name + (p.uid == widget.myUid ? ' (you)' : ''),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: p == null ? Colors.white38 : Colors.white,
              ),
            ),
          ),
          if (p != null && p.uid == hostUid)
            const Chip(
              label: Text('Host'),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }
}
