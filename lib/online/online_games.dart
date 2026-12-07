import 'package:material_ui/material_ui.dart';

import 'ludo_host.dart';
import 'online_host.dart';
import 'online_ludo_screen.dart';
import 'online_snake_screen.dart';
import 'snake_host.dart';

/// Games that can be played online. The name is stored in the room.
const onlineGames = ['ludo', 'snakes'];

String onlineGameTitle(String game) =>
    game == 'snakes' ? 'Snakes & Ladders' : 'Ludo';

/// The referee for [game], for the room host.
OnlineHost newOnlineHost(String game, List<String> uids) =>
    game == 'snakes' ? SnakeHost(uids) : LudoHost(uids);

/// Rebuilds the referee from a saved state, for a host who came back.
OnlineHost restoreOnlineHost(String game, Map<String, dynamic> state) =>
    game == 'snakes' ? SnakeHost.restore(state) : LudoHost.restore(state);

/// The screen that shows [game]. [host] is set on the room host's phone.
Widget onlineGameScreen(
  String game, {
  required String code,
  required String myUid,
  OnlineHost? host,
}) => game == 'snakes'
    ? OnlineSnakeScreen(code: code, myUid: myUid, host: host)
    : OnlineLudoScreen(code: code, myUid: myUid, host: host);
