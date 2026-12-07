import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/core/bot_profiles.dart';

void main() {
  test('random bots are distinct people with portrait photos', () {
    for (var n = 0; n < 50; n++) {
      final bots = randomBotProfiles(3);
      expect(bots.map((b) => b.name).toSet().length, 3);
      expect(bots.map((b) => b.avatar).toSet().length, 3);
      for (final b in bots) {
        expect(b.name.length, lessThanOrEqualTo(12));
        final url = photoUrl(b.avatar)!;
        expect(url, matches(r'^https://randomuser\.me/api/portraits/(men|women)/\d{1,2}\.jpg$'));
      }
    }
  });

  test('emoji avatars have no photo url', () {
    expect(photoUrl('🦁'), isNull);
  });
}
