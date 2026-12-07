import 'package:material_ui/material_ui.dart';

import '../core/bot_profiles.dart';

/// A player's picture: a portrait photo (`photo:...`) or an emoji, filling a
/// circle of [size]. Falls back to a person emoji while loading or offline.
class AvatarView extends StatelessWidget {
  const AvatarView(this.avatar, {super.key, required this.size});

  final String avatar;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl(avatar);
    Widget emoji(String e) =>
        Text(e, style: TextStyle(fontSize: size * .52));
    if (url == null) return emoji(avatar);
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          loadingBuilder: (_, child, progress) => progress == null
              ? child
              : Center(child: emoji('🙂')),
          errorBuilder: (_, _, _) => Center(child: emoji('🙂')),
        ),
      ),
    );
  }
}
