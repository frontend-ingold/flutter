import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'app_state.dart';

/// A gentle daily reminder, 24 hours after the player last opened the app
/// (each launch pushes it back, so active players are not nagged).
class ReminderService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<bool> _init() async {
    if (_ready) return true;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _ready = true;
    } catch (_) {
      _ready = false; // unsupported platform
    }
    return _ready;
  }

  /// Makes the schedule match the setting. Safe to call often.
  static Future<void> sync() async {
    if (!await _init()) return;
    try {
      await _plugin.cancel(id: 1);
      if (!appState.reminders) return;
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin.periodicallyShow(
        id: 1,
        title: 'Your daily reward is waiting 🎁',
        body: 'Spin the wheel, keep your streak and climb the ranks!',
        repeatInterval: RepeatInterval.daily,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminder',
            'Daily reminder',
            channelDescription: 'Reminds you about daily rewards',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }
}
