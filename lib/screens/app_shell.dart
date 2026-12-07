import 'package:material_ui/material_ui.dart';

import '../core/fx.dart';
import '../core/invite.dart';
import '../core/reminder_service.dart';
import '../widgets/wood_frame.dart';
import '../core/app_state.dart';
import 'home_tab.dart';
import 'profile_tab.dart';
import 'rewards_screen.dart';
import 'settings_tab.dart';
import 'tutorial_screen.dart';

/// Main app frame: Home / Profile / Settings.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startup();
    });
  }

  Future<void> _startup() async {
    if (!mounted) return;
    await maybeShowWelcome(context);
    if (mounted) await showStartupPopups(context);
    if (mounted && appState.autoPopups) {
      await ReminderService.sync();
      await maybeAskForReview();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TableBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            children: [
              HomeTab(onOpenProfile: () => setState(() => _index = 1)),
              const ProfileTab(),
              const SettingsTab(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF130E2C),
        selectedIndex: _index,
        onDestinationSelected: (i) {
          if (i != _index) Fx.tap();
          setState(() => _index = i);
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.casino_outlined),
              selectedIcon: Icon(Icons.casino),
              label: 'Play'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings'),
        ],
      ),
    );
  }
}
