/// The referee of an online game. It runs on the room host's phone: it owns the
/// real game state, rolls the dice and validates each player's requests.
///
/// Every state map it produces has these keys (games add their own):
/// `seq`, `ids` (color id per seat), `uids` (player id per seat), `turnIdx`
/// (whose turn, as a seat index), `winner` (color id, or -1) and `ev` (what
/// just happened, for the animation).
abstract class OnlineHost {
  /// Number of the latest state. A rematch continues counting from the old
  /// game so every phone accepts the new state.
  int get seq;
  set seq(int value);

  String get currentUid;
  bool get finished;

  Map<String, dynamic> toMap();

  /// The first state, before anyone has played.
  Map<String, dynamic> start();

  /// A player asked to do something. Returns the new state, or null if it is
  /// not allowed right now. `leave` is always allowed for players in the game.
  Map<String, dynamic>? onAction(String uid, String type, [int token = -1]);

  /// The current player ran out of time: play for them.
  Map<String, dynamic>? onTimeout();
}

/// Computer players added to an empty quick-match room have ids like `bot-1`.
/// The host plays for them, and they are never removed for being idle.
bool isBotUid(String uid) => uid.startsWith('bot-');

/// How many turns in a row a player may let time out before being removed.
const int maxIdleTurns = 3;
