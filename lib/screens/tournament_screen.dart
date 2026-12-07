import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/fx.dart';
import '../games/ludo/ludo_screen.dart';
import '../models/player_setup.dart';
import '../widgets/wood_frame.dart';
import 'rewards.dart';

/// Offline knockout: you + 3 bots, semifinal then final. The other semifinal
/// is simulated.
class TournamentScreen extends StatefulWidget {
  const TournamentScreen({super.key});

  @override
  State<TournamentScreen> createState() => _TournamentScreenState();
}

enum _Stage { lobby, semi, finalRound, champion, out }

class _TournamentScreenState extends State<TournamentScreen> {
  static const fee = 100;
  static const prize = 600;

  final _random = Random();
  _Stage _stage = _Stage.lobby;
  late PlayerSetup _me;
  late List<PlayerSetup> _bots;
  int _otherSemiWinner = 0; // index into _bots (1 or 2)

  void _enter() {
    if (!appState.spendCoins(fee)) {
      Fx.error();
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not enough coins (entry is 100)')));
      return;
    }
    _me = PlayerSetup(appState.name, avatar: appState.avatarEmoji);
    _bots = [
      PlayerSetup('Bot Ace', isBot: true, avatar: botAvatars[0]),
      PlayerSetup('Bot Blaze', isBot: true, avatar: botAvatars[1]),
      PlayerSetup('Bot Nova', isBot: true, avatar: botAvatars[2]),
    ];
    // Simulate Blaze vs Nova up front.
    _otherSemiWinner = 1 + _random.nextInt(2);
    setState(() => _stage = _Stage.semi);
  }

  PlayerSetup get _opponent =>
      _stage == _Stage.semi ? _bots[0] : _bots[_otherSemiWinner];

  Future<void> _play() async {
    int? winner;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LudoScreen(
        players: [
          PlayerSetup(_me.name, avatar: _me.avatar),
          PlayerSetup(_opponent.name, isBot: true, avatar: _opponent.avatar),
        ],
        onWinner: (i) => winner = i,
      ),
    ));
    if (!mounted || winner == null) return; // left early: match not decided
    setState(() {
      if (winner != 0) {
        _stage = _Stage.out;
      } else if (_stage == _Stage.semi) {
        _stage = _Stage.finalRound;
      } else {
        _stage = _Stage.champion;
        Fx.celebrate();
        appState.addCoins(prize);
        appState.addGems(10);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tournament'), actions: const [
        Padding(padding: EdgeInsets.only(right: 12), child: CurrencyBar()),
      ]),
      body: TableBackground(
        child: Padding(
          padding: const EdgeInsets.all(20),
          // Scrolls on small screens / big fonts instead of overflowing.
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(child: _body()),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    switch (_stage) {
      case _Stage.lobby:
        return _panel(
          '🏆',
          'Knockout Tournament',
          'Beat two bots in a row to be champion.\nEntry: $fee coins   •   Prize: $prize coins + 10 gems',
          'Enter ($fee)',
          _enter,
        );
      case _Stage.semi:
      case _Stage.finalRound:
        final semi = _stage == _Stage.semi;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(semi ? 'SEMIFINAL' : 'FINAL',
                style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.amber)),
            const SizedBox(height: 16),
            _vs(_me, _opponent),
            if (semi)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                    'Other semifinal: ${_bots[1].name} vs ${_bots[2].name}\nWinner: ${_bots[_otherSemiWinner].name}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70)),
              ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.amber, foregroundColor: Colors.black87),
              onPressed: _play,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Play match',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        );
      case _Stage.champion:
        return _panel('👑', 'Champion!', 'You won $prize coins and 10 gems.',
            'Play again', () => setState(() => _stage = _Stage.lobby));
      case _Stage.out:
        return _panel('😢', 'Knocked out', 'Better luck next time.',
            'Try again', () => setState(() => _stage = _Stage.lobby));
    }
  }

  Widget _vs(PlayerSetup a, PlayerSetup b) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _who(a),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18),
            child: Text('VS',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          ),
          _who(b),
        ],
      );

  Widget _who(PlayerSetup p) => Column(
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1E1A33),
              border: Border.all(color: Colors.amber, width: 3),
            ),
            child: Text(p.avatar, style: const TextStyle(fontSize: 36)),
          ),
          const SizedBox(height: 6),
          Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      );

  Widget _panel(String emoji, String title, String text, String btn,
      VoidCallback onTap) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 80)),
        Text(title,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, height: 1.4)),
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: Colors.amber, foregroundColor: Colors.black87),
          onPressed: onTap,
          child: Text(btn, style: const TextStyle(fontWeight: FontWeight.w900)),
        ),
      ],
    );
  }
}
