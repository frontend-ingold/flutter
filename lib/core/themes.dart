import 'package:material_ui/material_ui.dart';

/// A purchasable look for the Ludo board and the table behind it.
class LudoTheme {
  const LudoTheme({
    required this.id,
    required this.name,
    required this.emoji,
    required this.price,
    required this.boardA,
    required this.boardB,
    required this.trackA,
    required this.trackB,
    required this.table,
  });

  final String id;
  final String name;
  final String emoji;
  final int price;

  /// Board background / base panels gradient.
  final Color boardA, boardB;

  /// Track cell gradient.
  final Color trackA, trackB;

  /// Table background (center, middle, edge).
  final List<Color> table;
}

const ludoThemes = [
  LudoTheme(
    id: 'classic',
    name: 'Classic',
    emoji: '🎲',
    price: 0,
    boardA: Color(0xFFFFFFFF),
    boardB: Color(0xFFF1ECDD),
    trackA: Color(0xFFFFFFFF),
    trackB: Color(0xFFEFEADB),
    table: [Color(0xFF2D2260), Color(0xFF130E2C), Color(0xFF0A0719)],
  ),
  LudoTheme(
    id: 'desert',
    name: 'Desert',
    emoji: '🏜️',
    price: 500,
    boardA: Color(0xFFFFF1D0),
    boardB: Color(0xFFE9C98C),
    trackA: Color(0xFFFFF4DC),
    trackB: Color(0xFFEBCF98),
    table: [Color(0xFF6B3E1B), Color(0xFF3A2010), Color(0xFF1E0F07)],
  ),
  LudoTheme(
    id: 'ocean',
    name: 'Ocean',
    emoji: '🌊',
    price: 800,
    boardA: Color(0xFFE3F6FF),
    boardB: Color(0xFFB4DCF0),
    trackA: Color(0xFFEAF9FF),
    trackB: Color(0xFFBFE2F2),
    table: [Color(0xFF0D5C8C), Color(0xFF08304F), Color(0xFF041828)],
  ),
  LudoTheme(
    id: 'forest',
    name: 'Forest',
    emoji: '🌲',
    price: 800,
    boardA: Color(0xFFEAF6DD),
    boardB: Color(0xFFBBD9A0),
    trackA: Color(0xFFF1FAE6),
    trackB: Color(0xFFC6E0AE),
    table: [Color(0xFF1F5E2E), Color(0xFF0F3318), Color(0xFF07190C)],
  ),
  LudoTheme(
    id: 'midnight',
    name: 'Midnight',
    emoji: '🌙',
    price: 1200,
    boardA: Color(0xFF5A5F7A),
    boardB: Color(0xFF3A3E56),
    trackA: Color(0xFF6B7090),
    trackB: Color(0xFF474B66),
    table: [Color(0xFF15152B), Color(0xFF0A0A16), Color(0xFF000000)],
  ),
];

LudoTheme themeById(String id) =>
    ludoThemes.firstWhere((t) => t.id == id, orElse: () => ludoThemes.first);
