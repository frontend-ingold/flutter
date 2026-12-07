enum GameKind { ludo, snakes }

class PlayerSetup {
  PlayerSetup(this.name, {this.isBot = false, this.avatar = '🙂'});

  String name;
  final bool isBot;

  /// Emoji shown as the player's picture.
  final String avatar;
}
