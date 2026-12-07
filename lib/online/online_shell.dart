import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/fx.dart';
import '../core/palette.dart';
import '../models/player_setup.dart';
import '../screens/result_screen.dart';
import '../widgets/dice_view.dart';
import '../widgets/game_table.dart';
import '../widgets/game_top_bar.dart';
import '../widgets/player_panel.dart';
import '../widgets/wood_frame.dart';
import 'active_room.dart';
import 'online_games.dart';
import 'online_host.dart';
import 'online_service.dart';

/// The parts of a state that every game has.
class NetFrame {
  NetFrame(this.raw)
    : seq = raw['seq'] as int,
      ids = (raw['ids'] as List).cast<int>(),
      uids = (raw['uids'] as List).cast<String>(),
      turnIdx = raw['turnIdx'] as int,
      winner = raw['winner'] as int,
      ev = (raw['ev'] as Map?)?.cast<String, dynamic>();

  final Map<String, dynamic> raw;
  final int seq;
  final List<int> ids;
  final List<String> uids;
  final int turnIdx;
  final int winner; // color id, or -1
  final Map<String, dynamic>? ev;

  int get current => ids[turnIdx];
  String get currentUid => uids[turnIdx];
}

/// Base for the online game screens (Ludo, Snakes & Ladders). Every phone shows
/// the game from the state stored in the room. The host's phone ([host] set)
/// is also the referee: it processes the players' requests and publishes each
/// new state. A game screen only adds its own animation, board and input.
abstract class OnlineGameScreen extends StatefulWidget {
  const OnlineGameScreen({
    super.key,
    required this.code,
    required this.myUid,
    this.host,
  });

  final String code;
  final String myUid;
  final OnlineHost? host;
}

abstract class OnlineGameState<T extends OnlineGameScreen> extends State<T> {
  static const turnSeconds = 15;
  static const minTumbleMs = 700;
  static const _hostGraceMs = 2500;

  // --- what a game provides ---------------------------------------------------

  GameKind get kind;
  String get title;

  /// Name stored in the room: 'ludo' or 'snakes'.
  String get gameId;

  /// Back to the starting position (a rematch is beginning).
  void resetDisplay();

  /// True while the current player must roll (Ludo: not while choosing a token).
  bool get awaitingRoll => true;

  /// Extra time the host gives clients to animate [ev] before auto-playing.
  int animationMs(Map<String, dynamic>? ev) => 0;

  /// Clear game-specific bits when a new state starts being played.
  void onApplyStart() {}

  /// Animate what just happened ([f].ev is not a 'left' event).
  Future<void> playEvent(NetFrame f);

  /// Show the final state. Called inside setState.
  void settle(NetFrame f);

  /// Status line after settling.
  String statusAfter(NetFrame f);

  Widget subtitleFor(int colorId);
  Widget boardFor(double side);
  String get finishDetail => 'won the game';

  // --- shared state -----------------------------------------------------------

  final svc = OnlineService.instance;
  bool get isHost => widget.host != null;

  StreamSubscription<RoomInfo?>? _roomSub;
  StreamSubscription<List<RoomAction>>? _actionSub;
  Timer? _hostTimer;
  Timer? _beatTimer;
  Timer? _watchdog;
  DateTime _lastSnap = DateTime.now();

  List<RoomPlayer> players = [];
  List<int> ids = const [0, 2];
  List<String> uids = const [];
  int _lastSeq = -1;
  final List<NetFrame> _queue = [];
  bool _pumping = false;

  int current = 0;
  int? dice;
  int winner = -1;
  String status = 'Connecting…';
  bool rolling = false;
  bool busy = false; // animating
  bool ready = false; // first state received
  bool sent = false; // a request is on its way to the host
  bool offline = false; // this phone has lost its connection
  bool rematchWait = false; // waiting for others to accept a rematch

  OnlineHost? _host; // the referee (host's phone only); replaced on a rematch
  final _wantRematch = <String>{};
  Timer? _rematchTimer;

  // Emoji reactions.
  static const reactionEmojis = [
    '😀',
    '😂',
    '😎',
    '😡',
    '👍',
    '👏',
    '🔥',
    '😭',
    '🙏',
    '🎉',
    '😮',
    '🤝',
  ];
  StreamSubscription<({String uid, int emoji})>? _reactSub;
  Timer? _reactionTimer;
  DateTime _lastReaction = DateTime(2000);
  ({String emoji, String name})? _reaction;

  bool _pressing = false;
  DateTime? _downAt;

  final _timeLeft = ValueNotifier<double>(1);
  Timer? _ring;
  bool _ringActive = false;

  final _handledActions = <String>{};
  bool _finishing = false;
  bool _leaving = false;
  bool _disposed = false;

  bool get alive => mounted && !_disposed;
  int get _myIndex => uids.indexOf(widget.myUid);
  int? get myColor => _myIndex < 0 ? null : ids[_myIndex];
  bool get myTurn => ready && myColor == current && winner < 0;
  bool get queueEmpty => _queue.isEmpty;

  RoomPlayer? playerFor(int colorId) {
    final i = ids.indexOf(colorId);
    if (i < 0 || i >= uids.length) return null;
    for (final p in players) {
      if (p.uid == uids[i]) return p;
    }
    return null;
  }

  String nameOf(int colorId) => playerFor(colorId)?.name ?? 'Player';

  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  @override
  void initState() {
    super.initState();
    ActiveRoom.save(
      widget.code,
    ); // so the game can be rejoined if the app closes
    _host = widget.host;
    _roomSub = svc.watchRoom(widget.code).listen(_onRoom, onError: (_) {});
    _reactSub = svc
        .watchReactions(widget.code)
        .listen(_onReaction, onError: (_) {});
    if (isHost) {
      _actionSub = svc
          .watchActions(widget.code)
          .listen(_onActions, onError: (_) {});
      _beatTimer = Timer.periodic(const Duration(seconds: 10), (_) {
        svc.heartbeat(widget.code).catchError((_) {});
      });
      _armHostTimer(_host!.toMap());
    } else {
      // Players notice a vanished host when the room stops updating.
      _watchdog = Timer.periodic(const Duration(seconds: 5), (_) {
        if (winner < 0 &&
            !_leaving &&
            !offline &&
            DateTime.now().difference(_lastSnap).inSeconds > 45) {
          _hostGone();
        }
      });
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _roomSub?.cancel();
    _actionSub?.cancel();
    _hostTimer?.cancel();
    _beatTimer?.cancel();
    _watchdog?.cancel();
    _ring?.cancel();
    _rematchTimer?.cancel();
    _reactionTimer?.cancel();
    _reactSub?.cancel();
    _timeLeft.dispose();
    super.dispose();
  }

  // --- room updates -------------------------------------------------------------

  void _onRoom(RoomInfo? r) {
    if (!alive) return;
    // A snapshot "from cache" means this phone is offline, not that the host
    // went quiet. Only real updates reset the host-silence clock.
    final off = r?.fromCache ?? false;
    if (!off) _lastSnap = DateTime.now();
    if (off != offline) setState(() => offline = off);
    if (r == null || r.status == 'closed') {
      if (winner < 0 && !_leaving) _hostGone();
      return;
    }
    players = r.players;
    final st = r.state;
    if (st == null) return;
    final f = NetFrame(st);
    if (f.seq <= _lastSeq) return;
    if (!isHost && !f.uids.contains(widget.myUid)) {
      _lastSeq >= 0 ? _removed() : _notInGame();
      return;
    }
    _lastSeq = f.seq;
    ids = f.ids;
    uids = f.uids;
    _queue.add(f);
    _pump();
  }

  Future<void> _pump() async {
    if (_pumping) return;
    _pumping = true;
    try {
      while (_queue.isNotEmpty && alive) {
        await _apply(_queue.removeAt(0));
      }
    } finally {
      _pumping = false;
    }
  }

  /// Plays one new state on screen, then shows its final position.
  Future<void> _apply(NetFrame f) async {
    _stopRing();
    final ev = f.ev;
    setState(() {
      ids = f.ids;
      uids = f.uids;
      busy = true;
      sent = false;
      onApplyStart();
    });

    if (ev != null && ev['k'] == 'new') {
      // A rematch started: back to the starting position.
      _rematchTimer?.cancel();
      setState(() {
        resetDisplay();
        winner = -1;
        dice = null;
        rolling = false;
        rematchWait = false;
        _finishing = false;
        status = 'New game!';
      });
      await wait(900);
    } else if (ev != null && ev['k'] == 'left') {
      // Someone left (or was removed): say so before the board changes.
      final gone = players.where((p) => p.uid == ev['uid']);
      final name = gone.isEmpty ? 'A player' : gone.first.name;
      setState(
        () => status = ev['why'] == 'inactive'
            ? '$name was inactive and was removed'
            : '$name left the game',
      );
      await wait(1500);
    } else if (ev != null) {
      await playEvent(f);
    }
    if (!alive) return;

    setState(() {
      current = f.current;
      winner = f.winner;
      ready = true;
      busy = false;
      settle(f);
      if (f.winner < 0) status = statusAfter(f);
    });

    if (f.winner >= 0) {
      _finish(f.winner, forfeit: ev != null && ev['k'] == 'left');
    } else if (!isBotUid(f.currentUid)) {
      _startRing(); // the computer needs no countdown
    }
  }

  // --- countdown ring -------------------------------------------------------------

  int _lastWarn = 99;

  void _startRing() {
    _stopRing();
    _lastWarn = 99;
    if (myTurn) Fx.play(Sfx.turn);
    if (!alive) return;
    final start = DateTime.now();
    _timeLeft.value = 1;
    setState(() => _ringActive = true);
    _ring = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final f =
          1 -
          DateTime.now().difference(start).inMilliseconds /
              (turnSeconds * 1000);
      if (f <= 0) {
        _timeLeft.value = 0;
        _ring?.cancel();
      } else {
        _timeLeft.value = f;
        final left = (f * turnSeconds).ceil();
        if (myTurn && left <= 3 && left != _lastWarn) {
          _lastWarn = left;
          Fx.play(Sfx.warn);
          Fx.tick();
        }
      }
    });
  }

  void stopRing() => _stopRing();

  void _stopRing() {
    _ring?.cancel();
    _ring = null;
    if (_ringActive && alive) setState(() => _ringActive = false);
  }

  // --- host: process requests and publish states -----------------------------------

  void _onActions(List<RoomAction> list) {
    for (final a in list) {
      if (!_handledActions.add(a.id)) continue;
      hostApply(a.uid, a.type, a.token);
      svc.deleteAction(widget.code, a.id).catchError((_) {});
    }
  }

  void hostApply(String uid, String type, int token) {
    final h = _host!;
    if (h.finished) {
      // After the game: players can ask for a rematch (or leave).
      if (type == 'rematch') {
        _wantRematch.add(uid);
        _maybeRematch();
      } else if (type == 'leave') {
        _wantRematch.remove(uid);
      }
      return;
    }
    final m = h.onAction(uid, type, token);
    if (m != null) _publish(m);
  }

  void _hostTimeout() {
    final m = _host!.onTimeout();
    if (m != null) _publish(m);
  }

  void _publish(Map<String, dynamic> m, {String? status}) {
    final finished = (m['winner'] as int) >= 0;
    svc
        .writeState(widget.code, m, finished: finished, status: status)
        .catchError((_) {});
    _armHostTimer(m);
  }

  /// Seats for a rematch: the computer always plays again, people only if they
  /// asked for it.
  List<String> _rematchSeats() => [
    for (final u in uids)
      if (isBotUid(u) || _wantRematch.contains(u)) u,
  ];

  /// Start the rematch once the host and every person still in the room asked.
  void _maybeRematch() {
    final h = _host;
    if (h == null || !h.finished || !_wantRematch.contains(widget.myUid)) {
      return;
    }
    final people = uids.where((u) => !isBotUid(u));
    if (people.every(_wantRematch.contains)) _startRematch();
  }

  void _startRematch() {
    final old = _host;
    if (old == null || !old.finished) return;
    final seats = _rematchSeats();
    if (seats.length < 2) return;
    _rematchTimer?.cancel();
    final fresh = newOnlineHost(gameId, seats)..seq = old.seq;
    _host = fresh;
    _wantRematch.clear();
    _publish(fresh.start()..['ev'] = {'k': 'new'}, status: 'playing');
  }

  /// If the current player does nothing, the host plays for them.
  void _armHostTimer(Map<String, dynamic> m) {
    _hostTimer?.cancel();
    if ((m['winner'] as int) >= 0) return;
    final ev = (m['ev'] as Map?)?.cast<String, dynamic>();
    final cur = (m['uids'] as List)[m['turnIdx'] as int] as String;
    // The computer answers quickly; people get the full turn timer.
    final ms = isBotUid(cur)
        ? 1400 + animationMs(ev)
        : turnSeconds * 1000 + _hostGraceMs + animationMs(ev);
    _hostTimer = Timer(Duration(milliseconds: ms), _hostTimeout);
  }

  // --- player input --------------------------------------------------------------------

  Future<void> submit(String type, {int token = -1}) async {
    if (isHost) {
      hostApply(widget.myUid, type, token);
    } else {
      try {
        await svc.sendAction(widget.code, type, token: token);
      } catch (_) {
        if (alive) {
          setState(() {
            rolling = false;
            sent = false;
            status = 'Connection problem: try again';
          });
        }
      }
    }
  }

  bool get canRoll =>
      myTurn &&
      awaitingRoll &&
      !busy &&
      !rolling &&
      !sent &&
      !offline &&
      _queue.isEmpty;

  void _diceDown() {
    if (!canRoll) return;
    _pressing = true;
    _downAt = DateTime.now();
    _stopRing();
    setState(() => rolling = true);
    Fx.play(Sfx.roll);
    Fx.tick();
  }

  Future<void> _diceUp() async {
    if (!_pressing) return;
    _pressing = false;
    final held = DateTime.now().difference(_downAt!).inMilliseconds;
    if (held < minTumbleMs) await wait(minTumbleMs - held);
    if (!alive) return;
    setState(() => sent = true);
    await submit('roll');
  }

  // --- ending ----------------------------------------------------------------------------

  Future<void> _finish(int w, {bool forfeit = false}) async {
    if (_finishing) return;
    _finishing = true;
    _stopRing();
    Fx.play(Sfx.win);
    final rank = appState.recordResult(kind, won: w == myColor, online: true);
    await wait(500);
    if (!mounted || _disposed) return;
    final p = playerFor(w);
    final choice = await Navigator.of(context).push<ResultChoice>(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          colorId: w,
          name: p?.name ?? 'Player',
          avatar: p?.avatar ?? '🙂',
          rank: rank,
          detail: forfeit ? 'wins: everyone else left' : finishDetail,
        ),
      ),
    );
    if (choice == ResultChoice.playAgain && alive) {
      await _askRematch();
    } else {
      await _exit(roomOver: true);
    }
  }

  /// "Play again" was tapped: ask for a rematch and wait for the others.
  Future<void> _askRematch() async {
    setState(() => rematchWait = true);
    if (isHost) {
      _wantRematch.add(widget.myUid);
      _maybeRematch();
      // Do not wait forever for people who are still deciding.
      _rematchTimer = Timer(const Duration(seconds: 8), () {
        if (alive && rematchWait && (_host?.finished ?? false)) {
          if (_rematchSeats().length >= 2) {
            _startRematch();
          } else {
            _notice('No rematch', 'The other players did not want a rematch.');
          }
        }
      });
    } else {
      try {
        await svc.sendAction(widget.code, 'rematch');
      } catch (_) {}
      _rematchTimer = Timer(const Duration(seconds: 25), () {
        if (alive && rematchWait) {
          _notice('No rematch', 'The rematch did not start.');
        }
      });
    }
  }

  // --- reactions -----------------------------------------------------------------

  void _onReaction(({String uid, int emoji}) r) {
    if (!alive || r.uid == widget.myUid) return;
    final who = players.where((p) => p.uid == r.uid);
    _showReaction(
      reactionEmojis[r.emoji % reactionEmojis.length],
      who.isEmpty ? 'Player' : who.first.name,
    );
  }

  void _showReaction(String emoji, String name) {
    _reactionTimer?.cancel();
    setState(() => _reaction = (emoji: emoji, name: name));
    _reactionTimer = Timer(const Duration(milliseconds: 2600), () {
      if (alive) setState(() => _reaction = null);
    });
  }

  void _sendReaction(int i) {
    final now = DateTime.now();
    if (now.difference(_lastReaction).inMilliseconds < 1500) return; // no spam
    _lastReaction = now;
    _showReaction(reactionEmojis[i], 'You');
    svc.sendReaction(widget.code, i).catchError((_) {});
  }

  void _openReactions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1B1636),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < reactionEmojis.length; i++)
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.pop(c);
                    _sendReaction(i);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      reactionEmojis[i],
                      style: const TextStyle(fontSize: 34),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _notice(String title, String text) async {
    if (_leaving || !alive) return;
    _leaving = true;
    ActiveRoom.clear();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _removed() => _notice(
    'You were removed',
    'You were inactive for too long, so you were taken out of the game.',
  );

  /// The game started a moment before this player's join went through.
  Future<void> _notInGame() => _notice(
    'Game already started',
    'That match started without you. Try quick match again.',
  );

  Future<void> _hostGone() => _notice('Game ended', 'The host left the game.');

  Future<void> _exit({bool roomOver = false}) async {
    if (_leaving && !roomOver) return;
    _leaving = true;
    ActiveRoom.clear();
    if (!isHost && winner < 0) {
      // Let the host know, so the game carries on without this player.
      try {
        await svc
            .sendAction(widget.code, 'leave')
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
    }
    if (isHost) {
      // Tell the others, or clean the room up if the game was played out.
      if (roomOver) {
        await svc.deleteRoom(widget.code);
      } else {
        await svc.closeRoom(widget.code);
      }
    }
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<bool> _confirmExit() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Leave the game?'),
        content: Text(
          isHost
              ? 'You are the host: leaving ends the game for everyone.'
              : 'You will leave the match. The others carry on without you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _tryLeave() async {
    if (winner >= 0 || await _confirmExit()) await _exit();
  }

  // --- UI ---------------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final curColor = playerColors[current];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _tryLeave();
      },
      child: Scaffold(
        body: Stack(
          children: [
            TableBackground(
              child: SafeArea(
                child: Column(
                  children: [
                    GameTopBar(
                      title: '$title · ${widget.code}',
                      onBack: _tryLeave,
                      actions: [
                        // In the top bar: a floating button in the corner sat
                        // on top of the bottom-right player's name and avatar.
                        IconButton(
                          tooltip: 'Send a reaction',
                          onPressed: _openReactions,
                          icon: const Text('😊', style: TextStyle(fontSize: 22)),
                        ),
                      ],
                    ),
                    Expanded(
                      child: GameTable(
                        status: offline
                            ? 'No connection: reconnecting…'
                            : myTurn && canRoll
                            ? 'Your turn: tap or hold the dice'
                            : status,
                        panels: {
                          for (final id in ids)
                            id: PlayerPanel(
                              colorId: id,
                              name: nameOf(id),
                              avatar: playerFor(id)?.avatar ?? '🙂',
                              isBot: false,
                              isCurrent: ready && id == current && winner < 0,
                              mirrored: id == 1 || id == 2,
                              subtitle: subtitleFor(id),
                              timer: (id == current && _ringActive)
                                  ? _timeLeft
                                  : null,
                              dice: DiceView(
                                value: dice,
                                rolling: rolling,
                                enabled: canRoll,
                                color: curColor,
                                onPressDown: _diceDown,
                                onPressUp: _diceUp,
                              ),
                            ),
                        },
                        boardBuilder: boardFor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Incoming reaction: over the middle of the board, not over the
            // players' avatars and names in the corners.
            if (_reaction != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .7),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _reaction!.emoji,
                            style: const TextStyle(fontSize: 38),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _reaction!.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            // Waiting for a rematch.
            if (rematchWait)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: .7),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 18),
                        const Text(
                          'Waiting for the others to accept the rematch…',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 18),
                        OutlinedButton(
                          onPressed: () => _exit(roomOver: true),
                          child: const Text('Leave'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
