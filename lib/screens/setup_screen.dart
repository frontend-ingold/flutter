import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/fx.dart';
import '../core/palette.dart';
import '../games/ludo/ludo_engine.dart';
import '../games/ludo/ludo_screen.dart';
import '../games/snakes/snake_screen.dart';
import '../models/player_setup.dart';
import '../widgets/pawn.dart';
import '../widgets/wood_frame.dart';

enum PlayMode { vsComputer, local }

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.kind, required this.mode});

  final GameKind kind;
  final PlayMode mode;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  static const _friendAvatars = ['🐯', '🐼', '🦊', '🐸'];

  int _count = 2;
  LudoMode _mode = LudoMode.classic;
  final _controllers = List.generate(4, (_) => TextEditingController());

  bool get _vsComputer => widget.mode == PlayMode.vsComputer;
  bool _isBot(int i) => _vsComputer && i > 0;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < 4; i++) {
      _controllers[i].text = i == 0
          ? appState.name
          : (_vsComputer ? 'Bot $i' : 'Player ${i + 1}');
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  String _avatar(int i) {
    if (i == 0) return appState.avatarEmoji;
    if (_isBot(i)) return botAvatars[(i - 1) % botAvatars.length];
    return _friendAvatars[i % _friendAvatars.length];
  }

  void _start() {
    final players = <PlayerSetup>[
      for (var i = 0; i < _count; i++)
        PlayerSetup(
          _controllers[i].text.trim().isEmpty
              ? (_isBot(i) ? 'Bot $i' : 'Player ${i + 1}')
              : _controllers[i].text.trim(),
          isBot: _isBot(i),
          avatar: _avatar(i),
        ),
    ];
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => widget.kind == GameKind.ludo
          ? LudoScreen(players: players, mode: _mode)
          : SnakeScreen(players: players),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.kind == GameKind.ludo ? 'Ludo' : 'Snakes & Ladders';
    // Same corner/color mapping the game screens use.
    final colorIds = switch (_count) {
      2 => [0, 2],
      3 => [0, 1, 2],
      _ => [0, 1, 2, 3],
    };

    return Scaffold(
      appBar: AppBar(
        title: Text('$title · ${_vsComputer ? 'vs Computer' : 'with Friends'}'),
      ),
      body: TableBackground(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.kind == GameKind.ludo) ...[
              const _SectionTitle('Select game'),
              const SizedBox(height: 10),
              _ModePicker(
                selected: _mode,
                onChanged: (m) => setState(() => _mode = m),
              ),
              const SizedBox(height: 26),
            ],
            Text(_vsComputer ? 'How many opponents?' : 'How many players?',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: [
                for (final n in const [2, 3, 4])
                  ButtonSegment(
                    value: n,
                    label: Text(_vsComputer
                        ? '${n - 1} bot${n > 2 ? 's' : ''}'
                        : '$n players'),
                  ),
              ],
              selected: {_count},
              onSelectionChanged: (s) => setState(() => _count = s.first),
            ),
            if (_vsComputer && widget.kind == GameKind.ludo) ...[
              const SizedBox(height: 22),
              const Text('Bot difficulty',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: appState,
                builder: (context, _) => SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Easy')),
                    ButtonSegment(value: 1, label: Text('Normal')),
                    ButtonSegment(value: 2, label: Text('Hard')),
                  ],
                  selected: {appState.botLevel},
                  onSelectionChanged: (s) => appState.setBotLevel(s.first),
                ),
              ),
            ],
            const SizedBox(height: 26),
            const Text('Players',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            for (var i = 0; i < _count; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 48,
                      child: Pawn(colorId: colorIds[i], width: 40, height: 48),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF1E1A33),
                        border: Border.all(color: playerColors[colorIds[i]], width: 3),
                      ),
                      alignment: Alignment.center,
                      child: Text(_avatar(i), style: const TextStyle(fontSize: 22)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _controllers[i],
                        enabled: !_isBot(i),
                        maxLength: 12,
                        decoration: InputDecoration(
                          counterText: '',
                          isDense: true,
                          labelText: _isBot(i)
                              ? 'Computer'
                              : playerColorNames[colorIds[i]],
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            SizedBox(
              height: 58,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFFB300),
                  foregroundColor: Colors.black87,
                ),
                onPressed: () {
                  Fx.tap();
                  _start();
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 30),
                label: const Text('Start game',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800));
}

const _modeColors = {
  LudoMode.classic: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
  LudoMode.oneKill: [Color(0xFFE53935), Color(0xFF7F0000)],
  LudoMode.quick: [Color(0xFF43A047), Color(0xFF1B5E20)],
  LudoMode.popular: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  LudoMode.risky: [Color(0xFF00ACC1), Color(0xFF006064)],
};

const _modeIcons = {
  LudoMode.classic: Icons.emoji_events,
  LudoMode.oneKill: Icons.shield,
  LudoMode.quick: Icons.bolt,
  LudoMode.popular: Icons.local_fire_department,
  LudoMode.risky: Icons.warning_amber_rounded,
};

/// Pill-style game-mode list (Classic / 1 Kill Win / Quick).
class _ModePicker extends StatelessWidget {
  const _ModePicker({required this.selected, required this.onChanged});

  final LudoMode selected;
  final ValueChanged<LudoMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFF0E2A66),
        border: Border.all(color: Colors.amber, width: 2),
      ),
      child: Column(
        children: [
          for (final m in LudoMode.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: () => onChanged(m),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 54),
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: LinearGradient(colors: _modeColors[m]!),
                    border: Border.all(
                        color: m == selected ? Colors.amber : Colors.white24,
                        width: m == selected ? 3 : 1.5),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 19,
                        backgroundColor: const Color(0xFF0E2A66),
                        child: Icon(
                            m == selected ? Icons.check : _modeIcons[m],
                            color: Colors.amber),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.label.toUpperCase(),
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w900)),
                            Text(m.blurb,
                                style: const TextStyle(
                                    fontSize: 11.5, color: Colors.white70)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
