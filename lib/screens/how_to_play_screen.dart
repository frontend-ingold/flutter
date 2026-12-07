import 'package:material_ui/material_ui.dart';

import '../widgets/wood_frame.dart';
import 'tutorial_screen.dart';

class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('How to play')),
      body: TableBackground(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TutorialScreen())),
              icon: const Icon(Icons.school),
              label: const Text('Play the Ludo tutorial'),
            ),
            const SizedBox(height: 18),
            const _Block(
              title: '🎲 Ludo',
              lines: [
                'Roll the dice on your turn. You need a 6 to bring a token out of your base.',
                'Move a token forward by the number rolled. Tap a glowing token to choose which one.',
                'Land on an opponent\'s token to send it back to its base, unless it is on a star or a start square (safe).',
                'Rolling a 6, capturing a token, or getting a token home gives you another turn.',
                'Three 6s in a row cancel your turn.',
                'Get all four tokens to the center, using an exact roll for the last step, to win.',
              ],
            ),
            SizedBox(height: 18),
            _Block(
              title: '🐍 Snakes & Ladders',
              lines: [
                'Roll the dice and move forward that many squares, starting from 1.',
                'Land at the bottom of a ladder to climb up to its top.',
                'Land on a snake\'s head and you slide down to its tail.',
                'A 6 gives you another turn.',
                'You need the exact number to land on square 100. If you roll too high, you stay put.',
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: .06),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6, right: 10),
                    child: Icon(Icons.circle, size: 7, color: Colors.amber),
                  ),
                  Expanded(
                    child: Text(l,
                        style: const TextStyle(fontSize: 15, height: 1.35)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
