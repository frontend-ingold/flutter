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
import 'snake_board_view.dart';
import 'snake_engine.dart';

class SnakeScreen extends StatefulWidget {
  const SnakeScreen({super.key, required this.players});

  final List<PlayerSetup> players;

  @override
  State<SnakeScreen> createState() => _SnakeScreenState();
}

class _SnakeScreenState extends State<SnakeScreen> {
  final _rng = Random();
  late final SnakeGame _game;
  late final List<int> _ids; // color id per player index

  /// Positions currently drawn (lags behind the engine during animation).
  late List<int> _shown;
  int? _dice;
  bool _rolling = false;
  bool _busy = false;
  bool _awaitingRoll = false;
  bool _jumping = false; // slower animation for snake/ladder moves
  bool _disposed = false;
  String _status = '';

  static const _turnSeconds = 15;
  static const _minTumbleMs = 700;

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
    _game = SnakeGame(n);
    _shown = List.of(_game.pos);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startTurn());
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timeLeft.dispose();
    super.dispose();
  }

  bool get _alive => mounted && !_disposed;
  PlayerSetup get _me => widget.players[_game.turn];
  bool get _botTurn => _me.isBot;

  Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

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

  Future<void> _startTurn() async {
    if (!_alive || _game.winner != null) return;
    setState(() {
      _status = "${_me.name}'s turn";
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
    final r = _game.applyRoll(d);
    setState(() {
      _rolling = false;
      _dice = d;
      _busy = true;
    });

    if (!r.moved) {
      setState(() => _status = '$who rolled $d: needs an exact roll to reach 100');
      await _wait(1000);
    } else {
      for (var s = r.from + 1; s <= r.to; s++) {
        _shown[r.player] = s;
        Fx.play(Sfx.move);
        Fx.tick();
        setState(() => _status = '$who rolled $d');
        await _wait(170);
        if (!_alive) return;
      }
      if (r.kind != JumpKind.none) {
        final up = r.kind == JumpKind.ladder;
        if (up && !widget.players[r.player].isBot) appState.track(Ev.ladder);
        setState(() => _status = up ? '$who climbs a ladder!' : '$who got bitten by a snake!');
        Fx.play(up ? Sfx.ladder : Sfx.snake);
        up ? Fx.bump() : Fx.thud();
        await _wait(450);
        if (!_alive) return;
        setState(() {
          _jumping = true;
          _shown[r.player] = r.landed;
        });
        await _wait(700);
        if (!_alive) return;
        setState(() => _jumping = false);
      }
    }

    setState(() => _busy = false);
    if (r.won) {
      _finish(r.player);
      return;
    }
    if (r.extraTurn) {
      setState(() => _status = '$who rolled a 6: roll again!');
      await _wait(600);
    }
    _startTurn();
  }

  Future<void> _finish(int w) async {
    _stopTimer();
    Fx.play(Sfx.win);
    final rank = appState.recordResult(GameKind.snakes,
        won: w == 0 && !widget.players[0].isBot);
    await _wait(500);
    if (!mounted) return;
    final p = widget.players[w];
    final choice = await Navigator.of(context).push<ResultChoice>(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          colorId: _ids[w],
          name: p.name,
          avatar: p.avatar,
          rank: rank,
          detail: 'reached square 100',
        ),
      ),
    );
    if (!mounted) return;
    if (choice == ResultChoice.playAgain) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => SnakeScreen(players: widget.players)),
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
    final curColor = playerColors[_ids[_game.turn]];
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
                  title: 'Snakes & Ladders',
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
                      for (var i = 0; i < widget.players.length; i++)
                        _ids[i]: PlayerPanel(
                          colorId: _ids[i],
                          name: widget.players[i].name,
                          avatar: widget.players[i].avatar,
                          isBot: widget.players[i].isBot,
                          isCurrent: i == _game.turn && _game.winner == null,
                          mirrored: _ids[i] == 1 || _ids[i] == 2,
                          subtitle: Text(
                            _shown[i] == 0 ? 'Start' : 'Square ${_shown[i]}',
                            style: const TextStyle(fontSize: 11, color: Colors.white60),
                          ),
                          timer: (i == _game.turn && _timerActive)
                              ? _timeLeft
                              : null,
                          dice: DiceView(
                            value: _dice,
                            rolling: _rolling,
                            enabled:
                                _awaitingRoll && !_botTurn && !_rolling && !_busy,
                            color: curColor,
                            onPressDown: _diceDown,
                            onPressUp: _diceUp,
                          ),
                        ),
                    },
                    boardBuilder: (side) => SnakeBoardView(
                      side: side,
                      ids: _ids,
                      shown: {for (var i = 0; i < _ids.length; i++) _ids[i]: _shown[i]},
                      turnColor: _ids[_game.turn],
                      jumping: _jumping,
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
