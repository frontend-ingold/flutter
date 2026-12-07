import 'package:in_app_review/in_app_review.dart';
import 'package:share_plus/share_plus.dart';

import 'app_state.dart';

const storeUrl =
    'https://play.google.com/store/apps/details?id=com.avijit.ludosnakes';

/// Opens the share sheet (WhatsApp, Telegram, SMS...) with a room invite.
Future<void> shareRoomInvite(String code, String game) async {
  try {
    await SharePlus.instance.share(ShareParams(
      text: '🎲 Play $game with me on Ludo & Snakes!\n'
          'Room code: $code\n'
          'Get the app: $storeUrl',
      subject: 'Join my Ludo & Snakes game',
    ));
  } catch (_) {}
}

/// Invite friends to install the app (no room).
Future<void> shareApp() async {
  try {
    await SharePlus.instance.share(ShareParams(
      text: '🎲 I play Ludo & Snakes! Free Ludo and Snakes & Ladders with '
          'friends online. Get it: $storeUrl',
    ));
  } catch (_) {}
}

/// Asks for a Play Store rating once, after the player has won a few games
/// and their last game was a win (a happy moment).
Future<void> maybeAskForReview() async {
  if (appState.counter('wins') < 3 ||
      appState.counter('winStreak') < 1 ||
      appState.counter('reviewAsked') > 0) {
    return;
  }
  try {
    final r = InAppReview.instance;
    if (await r.isAvailable()) {
      appState.counters['reviewAsked'] = 1;
      await r.requestReview();
    }
  } catch (_) {}
}
