import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/fx.dart';
import '../core/invite.dart';
import '../core/reminder_service.dart';
import 'how_to_play_screen.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text('Settings',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 16),
          _Section(children: [
            SwitchListTile(
              secondary: const Icon(Icons.volume_up),
              title: const Text('Sound effects'),
              value: appState.sound,
              onChanged: (v) {
                appState.setSound(v);
                if (v) Fx.play(Sfx.coin); // preview
              },
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.timer_outlined),
              title: const Text('Turn timer'),
              subtitle: const Text('15 seconds per move, then auto-play'),
              value: appState.turnTimer,
              onChanged: appState.setTurnTimer,
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('Daily reminder'),
              subtitle: const Text('A reminder about your daily reward'),
              value: appState.reminders,
              onChanged: (v) {
                appState.setReminders(v);
                ReminderService.sync();
              },
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.vibration),
              title: const Text('Vibration'),
              value: appState.vibration,
              onChanged: (v) {
                appState.setVibration(v);
                if (v) Fx.thud(); // preview
              },
            ),
          ]),
          const SizedBox(height: 14),
          _Section(children: [
            ListTile(
              leading: const Icon(Icons.group_add_outlined),
              title: const Text('Invite friends'),
              subtitle: const Text('Share the game on WhatsApp and more'),
              trailing: const Icon(Icons.chevron_right),
              onTap: shareApp,
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('How to play'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HowToPlayScreen())),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'Ludo & Snakes',
                applicationVersion: '1.0.0',
                applicationIcon: const Text('🎲', style: TextStyle(fontSize: 36)),
                children: const [
                  Text('Classic board games for you and your friends.'),
                ],
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Material (not a colored Container) so ListTiles can paint ink properly.
    return Material(
      color: Colors.white.withValues(alpha: .06),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Colors.white10),
      ),
      child: Column(children: children),
    );
  }
}
