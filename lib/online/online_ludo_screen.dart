import 'package:material_ui/material_ui.dart';

import '../core/fx.dart';
import '../games/ludo/ludo_board_view.dart';
import '../games/ludo/ludo_engine.dart' show homeProgress;
import '../models/player_setup.dart';
import '../widgets/player_panel.dart';
import 'ludo_host.dart';
import 'online_shell.dart';

class OnlineLudoScreen extends OnlineGameScreen {
  const OnlineLudoScreen({
    super.key,
    required super.code,
    required super.myUid,
    super.host,
  });

  @override
  State<OnlineLudoScreen> createState() => _OnlineLudoState();
}

class _OnlineLudoState extends OnlineGameState<OnlineLudoScreen> {
  List<List<int>> _tokens = List.generate(4, (_) => List.filled(4, -1));
  List<int> _movable = [];
  String _phase = 'roll';

  @override
  GameKind get kind => GameKind.ludo;

  @override
  String get title => 'Ludo';

  @override
  String get gameId => 'ludo';

  @override
  void resetDisplay() {
    _tokens = List.generate(4, (_) => List.filled(4, -1));
    _movable = [];
    _phase = 'roll';
  }

  @override
  String get finishDetail => 'got all four tokens home';

  @override
  bool get awaitingRoll => _phase == 'roll';

  @override
  int animationMs(Map<String, dynamic>? ev) {
    if (ev == null || !ev.containsKey('t')) return 0;
    final steps = ((ev['to'] as int) - (ev['from'] as int)).clamp(1, 6);
    return steps * 170;
  }

  @override
  void onApplyStart() => _movable = [];

  @override
  Future<void> playEvent(NetFrame f) async {
    final ev = f.ev!;
    final who = ev['p'] as int;
    final d = ev['d'] as int;
    final name = nameOf(who);

    if (ev['k'] == 'roll') {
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
      await wait(450);
      if (!alive) return;
      if (ev['note'] == 'triple') {
        setState(() => status = 'Three sixes in a row! $name loses the turn');
        await wait(1300);
      } else if (ev['note'] == 'nomove') {
        setState(() => status = '$name rolled $d: no move');
        await wait(900);
      }
    } else {
      setState(() => dice = d);
    }
    if (!alive) return;

    if (ev.containsKey('t')) {
      final t = ev['t'] as int;
      final from = ev['from'] as int;
      final to = ev['to'] as int;
      final path = from == -1 ? [0] : [for (var p = from + 1; p <= to; p++) p];
      for (final p in path) {
        setState(() => _tokens[who][t] = p);
        Fx.play(Sfx.move);
        Fx.tick();
        await wait(170);
        if (!alive) return;
      }
      var pause = 250;
      if (ev['cap'] == true) {
        Fx.play(Sfx.capture);
        Fx.thud();
        setState(() => status = 'Captured!');
        pause = 800;
      } else if (ev['home'] == true) {
        Fx.play(Sfx.home);
        Fx.bump();
        setState(() => status = 'Token home!');
        pause = 800;
      }
      // Apply the real positions (this also sends captured tokens back).
      setState(
        () => _tokens = [
          for (final r in LudoNetState.fromMap(f.raw).tokens) [...r],
        ],
      );
      await wait(pause);
    }
  }

  @override
  void settle(NetFrame f) {
    final s = LudoNetState.fromMap(f.raw);
    _tokens = [
      for (final r in s.tokens) [...r],
    ];
    dice = s.dice == 0 ? null : s.dice;
    _phase = s.phase;
    _movable = (s.phase == 'move' && s.currentUid == widget.myUid)
        ? s.movable
        : [];
  }

  @override
  String statusAfter(NetFrame f) {
    final s = LudoNetState.fromMap(f.raw);
    final n = nameOf(s.current);
    if (s.phase == 'move') {
      return s.currentUid == widget.myUid
          ? 'You rolled ${s.dice}: tap a token'
          : '$n rolled ${s.dice}…';
    }
    return s.currentUid == widget.myUid ? '' : "$n's turn";
  }

  void _onTokenTap(int player, int idx) {
    if (busy ||
        sent ||
        !myTurn ||
        player != current ||
        !_movable.contains(idx)) {
      return;
    }
    setState(() {
      sent = true;
      _movable = [];
    });
    stopRing();
    submit('move', token: idx);
  }

  @override
  Widget subtitleFor(int colorId) => HomeDots(
    colorId: colorId,
    count: _tokens[colorId].where((p) => p == homeProgress).length,
  );

  @override
  Widget boardFor(double side) => LudoBoardView(
    side: side,
    ids: ids,
    tokens: _tokens,
    current: current,
    movable: _movable,
    busy: busy,
    onTokenTap: _onTokenTap,
  );
}
