import 'dart:math';

/// Avatar strings that start with this show a portrait photo instead of an emoji.
const photoPrefix = 'photo:';

/// Public portrait photos (randomuser.me), e.g. `photo:women/44`.
String? photoUrl(String avatar) => avatar.startsWith(photoPrefix)
    ? 'https://randomuser.me/api/portraits/${avatar.substring(photoPrefix.length)}.jpg'
    : null;

class BotProfile {
  const BotProfile(this.name, this.avatar);
  final String name;
  final String avatar;
}

const _men = [
  'Aarav', 'Kabir', 'Rohan', 'Arjun', 'Vikram', 'Ishaan', 'Aditya', 'Karan',
  'Rahul', 'Siddharth', 'Nikhil', 'Amit', 'Sourav', 'Rishi', 'Yash', 'Dev',
  'Manish', 'Harsh', 'Varun', 'Tarun',
];
const _women = [
  'Diya', 'Meera', 'Ananya', 'Priya', 'Kavya', 'Riya', 'Sneha', 'Pooja',
  'Isha', 'Tanvi', 'Neha', 'Aditi', 'Shreya', 'Anjali', 'Simran', 'Nisha',
  'Tanya', 'Sana', 'Pallavi', 'Ritika',
];

/// [count] different, random computer players, each with a name and a
/// matching portrait, so they look like real people.
List<BotProfile> randomBotProfiles(int count, {Random? random}) {
  final r = random ?? Random();
  final men = [..._men]..shuffle(r);
  final women = [..._women]..shuffle(r);
  final menPics = (List.generate(90, (i) => i + 1)..shuffle(r)).iterator;
  final womenPics = (List.generate(90, (i) => i + 1)..shuffle(r)).iterator;
  return [
    for (var i = 0; i < count; i++)
      if (r.nextBool() && men.isNotEmpty || women.isEmpty)
        BotProfile(men.removeLast(),
            '${photoPrefix}men/${(menPics..moveNext()).current}')
      else
        BotProfile(women.removeLast(),
            '${photoPrefix}women/${(womenPics..moveNext()).current}'),
  ];
}
