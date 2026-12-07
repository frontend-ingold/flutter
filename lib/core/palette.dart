import 'package:material_ui/material_ui.dart';

/// Player colors by player id: 0 red, 1 green, 2 yellow, 3 blue.
const playerColors = [
  Color(0xFFE53935),
  Color(0xFF43A047),
  Color(0xFFFDD835),
  Color(0xFF1E88E5),
];

const playerColorNames = ['Red', 'Green', 'Yellow', 'Blue'];

Color darken(Color c, [double amount = 0.22]) {
  final hsl = HSLColor.fromColor(c);
  return hsl
      .withLightness((hsl.lightness - amount).clamp(0.0, 1.0).toDouble())
      .toColor();
}

Color lighten(Color c, [double amount = 0.18]) {
  final hsl = HSLColor.fromColor(c);
  return hsl
      .withLightness((hsl.lightness + amount).clamp(0.0, 1.0).toDouble())
      .toColor();
}
