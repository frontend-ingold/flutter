import 'package:material_ui/material_ui.dart';

import '../core/fx.dart';
import '../games/snakes/snake_board_view.dart';
import '../models/player_setup.dart';
import 'online_shell.dart';
import 'snake_host.dart';

class OnlineSnakeScreen extends OnlineGameScreen {
  const OnlineSnakeScreen({
    super.key,
    required super.code,
    required super.myUid,
    super.host,
  });

  @override
  State<OnlineSnakeScreen> createState() => _OnlineSnakeState();
}

class _OnlineSnakeState extends OnlineGameState<OnlineSnakeScreen> {
  /// Square per color id as drawn (lags behind the real state while animating).
  Map<int, int> _shown = {};
  bool _jumping = false;

  @override
  GameKind get kind => GameKind.snakes;

  @override
  String get title => 'Snakes & Ladders';

  @override
  String get gameId => 'snakes';

  @override
  void resetDisplay() {
    _shown = {};
    _jumping = false;
  }

  @override
  String get finishDetail => 'reached square 100';

  @override
  int animationMs(Map<String, dynamic>? ev) {
    if (ev == null || ev['k'] != 'roll') return 0;
    final steps = (ev['to'] as int) - (ev['from'] as int);
    return steps * 170 + (ev['kind'] == 0 ? 0 : 1200);
  }

  @override
  Future<void> playEvent(NetFrame f) async {
    final ev = f.ev!;
    final who = ev['p'] as int;
    final d = ev['d'] as int;
    final from = ev['from'] as int;
    final to = ev['to'] as int;
    final landed = ev['landed'] as int;
    final jump = ev['kind'] as int; // 0 none, 1 ladder, 2 snake
    final name = nameOf(who);

    // The roller already tumbled the die themselves.
    if (!rolling) {
      setState(() => rolling = true);
      Fx.play(Sfx.roll);
      await wait(650);
    }
    if (!alive) return;
    setState(() {
      rolling = false;
      dice = d;
      status = '$name rolled $d';
    });
    await wait(400);
    if (!alive) return;

    if (to == from) {
      setState(
        () => status = '$name rolled $d: needs an exact roll to reach 100',
      );
      await wait(1000);
      return;
    }
    for (var s = from + 1; s <= to; s++) {
      setState(() => _shown[who] = s);
      Fx.play(Sfx.move);
      Fx.tick();
      await wait(170);
      if (!alive) return;
    }
    if (jump != 0) {
      final up = jump == 1;
      setState(
        () => status = up
            ? '$name climbs a ladder!'
            : '$name got bitten by a snake!',
      );
      Fx.play(up ? Sfx.home : Sfx.capture);
      up ? Fx.bump() : Fx.thud();
      await wait(450);
      if (!alive) return;
      setState(() {
        _jumping = true;
        _shown[who] = landed;
      });
      await wait(700);
      if (!alive) return;
      setState(() => _jumping = false);
    }
    if (ev['won'] != true && d == 6) {
      setState(() => status = '$name rolled a 6: roll again!');
      await wait(600);
    }
  }

  @override
  void settle(NetFrame f) {
    final s = SnakeNetState.fromMap(f.raw);
    _shown = Map.of(s.byColor);
    dice = s.dice == 0 ? null : s.dice;
  }

  @override
  String statusAfter(NetFrame f) {
    final s = SnakeNetState.fromMap(f.raw);
    return s.currentUid == widget.myUid ? '' : "${nameOf(s.current)}'s turn";
  }

  @override
  Widget subtitleFor(int colorId) {
    final sq = _shown[colorId] ?? 0;
    return Text(
      sq == 0 ? 'Start' : 'Square $sq',
      style: const TextStyle(fontSize: 11, color: Colors.white60),
    );
  }

  @override
  Widget boardFor(double side) => SnakeBoardView(
    side: side,
    ids: ids,
    shown: _shown,
    turnColor: current,
    jumping: _jumping,
  );
}
