import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/progress.dart';
import '../../core/fx.dart';
import '../../core/palette.dart';
import '../../models/player_setup.dart';
import '../../screens/result_screen.dart';
import '../../widgets/dice_view.dart';
import '../../widgets/game_table.dart';
import '../../widgets/game_top_bar.dart';
import '../../widgets/player_panel.dart';
import '../../widgets/wood_frame.dart';
import 'ludo_board_view.dart';
import 'ludo_engine.dart';

class LudoScreen extends StatefulWidget {
  const LudoScreen(
      {super.key,
      required this.players,
      this.mode = LudoMode.classic,
      this.onWinner});

  /// Called with the winner's index in [players]. When set, "play again" is
  /// disabled (used by tournaments).
  final void Function(int winnerIndex)? onWinner;

  final LudoMode mode;

  /// 2-4 players. Colors: 2 players = red + yellow (opposite corners).
  final List<PlayerSetup> players;

  @override
  State<LudoScreen> createState() => _LudoScreenState();
}

class _LudoScreenState extends State<LudoScreen> {
  static const _turnSeconds = 15;
  static const _minTumbleMs = 700;

  final _rng = Random();
  late final List<int> _ids;
  late final Map<int, PlayerSetup> _setup;
  late final LudoGame _game;

  bool _rolling = false;
  bool _busy = false; // a token is moving
  bool _awaitingRoll = false;
  bool _disposed = false;
  List<int> _movable = [];
  String _status = '';

  // Hold-to-roll.
  bool _pressing = false;
  DateTime? _downAt;

  // Turn timer.
  final _timeLeft = ValueNotifier<double>(1);
  Timer? _timer;
  bool _timerActive = false;

  @override
  void initState() {
    super.initState();
    final n = widget.players.length;
    _ids = switch (n) {
      2 => [0, 2],
      3 => [0, 1, 2],
      _ => [0, 1, 2, 3],
    };
    _setup = {for (var i = 0; i < n; i++) _ids[i]: widget.players[i]};
    _game = LudoGame(_ids, mode: widget.mode);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startTurn());
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timeLeft.dispose();
    super.dispose();
  }

  PlayerSetup get _me => _setup[_game.current]!;
  bool get _botTurn => _me.isBot;
  bool get _alive => mounted && !_disposed;

  Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  // --- turn timer ------------------------------------------------------------

  int _lastWarn = 99;

  void _startTimer(VoidCallback onExpire) {
    _stopTimer();
    _lastWarn = 99;
    if (!appState.turnTimer || _botTurn || !_alive) return;
    final start = DateTime.now();
    _timeLeft.value = 1;
    setState(() => _timerActive = true);
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      final spent = DateTime.now().difference(start).inMilliseconds;
      final f = 1 - spent / (_turnSeconds * 1000);
      if (f <= 0) {
        _stopTimer();
        onExpire();
      } else {
        _timeLeft.value = f;
        final left = (f * _turnSeconds).ceil();
        if (left <= 3 && left != _lastWarn) {
          _lastWarn = left;
          Fx.play(Sfx.warn);
          Fx.tick();
        }
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    if (_timerActive && _alive) setState(() => _timerActive = false);
  }

  // --- turn flow -------------------------------------------------------------

  Future<void> _startTurn() async {
    if (!_alive || _game.winner != null) return;
    setState(() {
      _status = "${_me.name}'s turn";
      _movable = [];
      _awaitingRoll = !_botTurn;
    });
    if (_botTurn) {
      await _wait(700);
      await _autoRoll();
    } else {
      Fx.play(Sfx.turn);
      _startTimer(_autoRoll);
    }
  }

  void _beginRoll() {
    _stopTimer();
    setState(() {
      _rolling = true;
      _awaitingRoll = false;
    });
    Fx.play(Sfx.roll);
    Fx.tick();
  }

  /// Bot turns and timeouts: tumble for a moment, then resolve.
  Future<void> _autoRoll() async {
    if (_rolling || _busy || _game.winner != null || !_alive) return;
    _beginRoll();
    await _wait(800);
    await _resolveRoll();
  }

  void _diceDown() {
    if (!_awaitingRoll || _botTurn || _rolling || _busy || _game.winner != null) {
      return;
    }
    _pressing = true;
    _downAt = DateTime.now();
    _beginRoll();
  }

  Future<void> _diceUp() async {
    if (!_pressing) return;
    _pressing = false;
    final held = DateTime.now().difference(_downAt!).inMilliseconds;
    if (held < _minTumbleMs) await _wait(_minTumbleMs - held);
    await _resolveRoll();
  }

  Future<void> _resolveRoll() async {
    if (!_alive || _game.winner != null) return;
    final d = _rng.nextInt(6) + 1;
    final who = _me.name;
    final forfeited = _game.registerRoll(d);
    setState(() => _rolling = false);

    if (forfeited) {
      setState(() => _status = 'Three sixes in a row! $who loses the turn');
      await _wait(1300);
      _startTurn();
      return;
    }

    final moves = _game.legalMoves(d);
    if (moves.isEmpty) {
      setState(() => _status = '$who rolled $d: no move');
      await _wait(1000);
      if (!_alive) return;
      _game.nextTurn();
      _startTurn();
      return;
    }

    final cur = _game.tokens[_game.current];
    final allSame = moves.map((i) => cur[i]).toSet().length == 1;
    if (_botTurn) {
      await _wait(450);
      if (!_alive) return;
      await _doMove(
          chooseBotMove(_game, moves, d, level: appState.botLevel), d);
    } else if (moves.length == 1 || allSame) {
      await _wait(250);
      if (!_alive) return;
      await _doMove(moves.first, d);
    } else {
      setState(() {
        _status = '$who rolled $d: tap a token';
        _movable = moves;
      });
      // If time runs out, play the best move for them.
      _startTimer(() {
        if (_movable.isEmpty || _busy) return;
        _doMove(chooseBotMove(_game, _movable, d), d);
      });
    }
  }

  Future<void> _doMove(int tokenIdx, int d) async {
    final humanMove = !_botTurn; // only people's moves count for missions
    _stopTimer();
    setState(() {
      _busy = true;
      _movable = [];
    });
    final path = _game.pathFor(tokenIdx, d);
    for (final p in path) {
      _game.setProgress(tokenIdx, p);
      Fx.play(Sfx.move);
      Fx.tick();
      setState(() {});
      await _wait(170);
      if (!_alive) return;
    }
    final out = _game.finishMove(tokenIdx, d);
    var pause = 250;
    if (humanMove && out.captured) appState.track(Ev.capture);
    if (humanMove && out.reachedHome) appState.track(Ev.home);
    if (out.captured) {
      Fx.play(Sfx.capture);
      Fx.thud();
      _status = 'Captured!';
      pause = 800;
    } else if (out.reachedHome) {
      Fx.play(Sfx.home);
      Fx.bump();
      _status = 'Token home!';
      pause = 800;
    }
    setState(() => _busy = false);

    if (_game.winner != null) {
      _finish();
      return;
    }
    await _wait(pause);
    _startTurn();
  }

  void _onTokenTap(int player, int idx) {
    if (_busy || player != _game.current || !_movable.contains(idx)) return;
    _doMove(idx, _game.dice!);
  }

  Future<void> _finish() async {
    _stopTimer();
    final w = _game.winner!;
    Fx.play(Sfx.win);
    final rank = appState.recordResult(GameKind.ludo,
        won: w == _ids[0] && !widget.players[0].isBot);
    await _wait(500);
    if (!mounted) return;
    final p = _setup[w]!;
    widget.onWinner?.call(_ids.indexOf(w));
    final choice = await Navigator.of(context).push<ResultChoice>(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          colorId: w,
          name: p.name,
          avatar: p.avatar,
          rank: rank,
          detail: switch (widget.mode) {
            LudoMode.oneKill => 'scored the first kill',
            LudoMode.quick => 'got both tokens home',
            _ => 'got all four tokens home',
          },
        ),
      ),
    );
    if (!mounted) return;
    if (choice == ResultChoice.playAgain && widget.onWinner == null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LudoScreen(players: widget.players, mode: widget.mode)),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<bool> _confirmExit() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Leave the game?'),
        content: const Text('Your progress will be lost.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false), child: const Text('Stay')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true), child: const Text('Leave')),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final curColor = playerColors[_game.current];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_game.winner != null || await _confirmExit()) {
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        body: TableBackground(
          child: SafeArea(
            child: Column(
              children: [
                GameTopBar(
                  title: widget.mode == LudoMode.classic
                      ? 'Ludo'
                      : 'Ludo · ${widget.mode.label}',
                  onBack: () async {
                    if (await _confirmExit() && mounted) {
                      // ignore: use_build_context_synchronously
                      Navigator.pop(context);
                    }
                  },
                ),
                Expanded(
                  child: GameTable(
                    status: _awaitingRoll && !_botTurn
                        ? "${_me.name}'s turn: tap or hold the dice"
                        : _status,
                    panels: {
                      for (final id in _ids)
                        id: PlayerPanel(
                          colorId: id,
                          name: _setup[id]!.name,
                          avatar: _setup[id]!.avatar,
                          isBot: _setup[id]!.isBot,
                          isCurrent: id == _game.current && _game.winner == null,
                          mirrored: id == 1 || id == 2,
                          subtitle:
                              HomeDots(colorId: id, count: _game.tokensHome(id)),
                          timer: (id == _game.current && _timerActive)
                              ? _timeLeft
                              : null,
                          dice: DiceView(
                            value: _game.dice,
                            rolling: _rolling,
                            enabled:
                                _awaitingRoll && !_botTurn && !_rolling && !_busy,
                            color: curColor,
                            onPressDown: _diceDown,
                            onPressUp: _diceUp,
                          ),
                        ),
                    },
                    boardBuilder: (side) => LudoBoardView(
                      side: side,
                      ids: _ids,
                      tokenCount: _game.tokenCount,
                      tokens: _game.tokens,
                      current: _game.current,
                      movable: _movable,
                      busy: _busy,
                      onTokenTap: _onTokenTap,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
