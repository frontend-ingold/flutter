import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';

/// In-game header: back, title, sound and vibration toggles.
class GameTopBar extends StatelessWidget {
  const GameTopBar({
    super.key,
    required this.title,
    required this.onBack,
    this.actions = const [],
  });

  final String title;
  final VoidCallback onBack;

  /// Extra buttons (e.g. emoji reactions online), shown before sound/vibration.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) => Row(
          children: [
            IconButton(
                icon: const Icon(Icons.arrow_back_ios_new), onPressed: onBack),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(title,
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
              ),
            ),
            ...actions,
            IconButton(
              icon: Icon(appState.sound ? Icons.volume_up : Icons.volume_off),
              onPressed: () => appState.setSound(!appState.sound),
            ),
            IconButton(
              icon: Icon(appState.vibration ? Icons.vibration : Icons.mobile_off),
              onPressed: () => appState.setVibration(!appState.vibration),
            ),
          ],
        ),
      ),
    );
  }
}
