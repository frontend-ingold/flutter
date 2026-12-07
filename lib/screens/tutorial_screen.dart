import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../games/ludo/ludo_board_view.dart';
import '../widgets/wood_frame.dart';

class _Step {
  const _Step(this.text, this.tokens, {this.die, this.hint});
  final String text;

  /// Progress for red (player 0) and green (player 1) tokens in this step.
  final List<List<int>> tokens;
  final int? die;
  final String? hint;
}

// Players: 0 red, 1 green, 2 yellow, 3 blue. Progress: -1 base, 0 start,
// 51-55 home column, 56 home.
const _steps = [
  _Step('The objective is to take all your tokens home.', [
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
  ]),
  _Step('Tap the dice on your turn to roll it.', [
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
  ], die: 4, hint: 'No 6 yet, so no token can leave the base.'),
  _Step('Roll a 6 to bring a token out onto your start square.', [
    [0, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
  ], die: 6, hint: 'A 6 also gives you another turn.'),
  _Step('Move the token forward by the number you roll.', [
    [5, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
  ], die: 5),
  _Step('Land on an opponent to send it back to its base.', [
    [15, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
  ], hint: 'Capturing gives you another turn.'),
  _Step('Stars and start squares are safe: tokens there cannot be captured.', [
    [8, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
  ]),
  _Step('Reach the center with an exact roll. Bring every token home to win!', [
    [56, 56, 56, 56],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
    [-1, -1, -1, -1],
  ]),
];

/// Step-by-step "how to play Ludo" walkthrough.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  int _i = 0;

  void _done() {
    appState.markTutorialSeen();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_i];
    final last = _i == _steps.length - 1;
    return Scaffold(
      body: TableBackground(
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 10),
              _GoldButton(
                  label: 'Skip tutorial', icon: Icons.play_arrow, onTap: _done),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final side = c.biggest.shortestSide;
                        return SizedBox(
                          width: side,
                          height: side,
                          child: WoodFrame(
                            padding: 6,
                            child: LayoutBuilder(
                              builder: (context, c2) => LudoBoardView(
                                side: c2.biggest.shortestSide,
                                ids: const [0, 1, 2, 3],
                                tokens: step.tokens,
                                current: 0,
                                movable: const [],
                                busy: false,
                                onTokenTap: (_, _) {},
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              _Coach(step: step),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var k = 0; k < _steps.length; k++)
                    Container(
                      width: k == _i ? 18 : 7,
                      height: 7,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: k == _i ? Colors.amber : Colors.white24,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_i > 0) ...[
                    _GoldButton(
                        label: 'Back',
                        onTap: () => setState(() => _i--)),
                    const SizedBox(width: 14),
                  ],
                  _GoldButton(
                    label: last ? 'Done' : 'Next',
                    big: true,
                    onTap: last ? _done : () => setState(() => _i++),
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _Coach extends StatelessWidget {
  const _Coach({required this.step});
  final _Step step;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
            colors: [Color(0xFF0D47A1), Color(0xFF0B1F4D)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter),
        border: Border.all(color: Colors.amber, width: 2),
      ),
      child: Row(
        children: [
          const Text('👑', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 2),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(10)),
            alignment: Alignment.center,
            child: step.die == null
                ? const Text('🎲', style: TextStyle(fontSize: 26))
                : Text('${step.die}',
                    style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 26,
                        fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.text,
                    style: const TextStyle(
                        fontSize: 16.5,
                        height: 1.25,
                        fontWeight: FontWeight.w800)),
                if (step.hint != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(step.hint!,
                        style: const TextStyle(
                            fontSize: 12.5, color: Colors.white70)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoldButton extends StatelessWidget {
  const _GoldButton(
      {required this.label, required this.onTap, this.icon, this.big = false});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool big;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: big ? 44 : 22, vertical: big ? 12 : 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
              colors: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter),
          border: Border.all(color: Colors.amber, width: 3),
          boxShadow: [
            BoxShadow(
                color: Colors.amber.withValues(alpha: .35), blurRadius: 10),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: big ? 22 : 16, fontWeight: FontWeight.w900)),
            if (icon != null) Icon(icon, size: 20),
          ],
        ),
      ),
    );
  }
}

/// First-run prompt that offers the tutorial.
Future<void> maybeShowWelcome(BuildContext context) async {
  if (appState.tutorialSeen) return;
  final learn = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (c) => Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
              colors: [Color(0xFF1565C0), Color(0xFF0B1F4D)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter),
          border: Border.all(color: Colors.amber, width: 3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('👑🎲', style: TextStyle(fontSize: 46)),
            const SizedBox(height: 6),
            const Text('Welcome',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF39FF14))),
            Text(appState.name,
                style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.amber)),
            const SizedBox(height: 8),
            const Text("Let's learn how to play Ludo!",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            const SizedBox(height: 18),
            _GoldButton(
                label: 'Play', big: true, onTap: () => Navigator.pop(c, true)),
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Skip')),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted) return;
  if (learn == true) {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const TutorialScreen()));
  } else {
    appState.markTutorialSeen();
  }
}
