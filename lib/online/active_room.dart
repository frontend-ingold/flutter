import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the online game this phone is in, so it can be rejoined after the
/// app was closed or crashed.
class ActiveRoom {
  static const _key = 'activeRoom';

  static Future<void> save(String code) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, code);
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }

  static Future<String?> load() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_key);
  }
}
