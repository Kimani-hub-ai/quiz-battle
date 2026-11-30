import 'package:shared_preferences/shared_preferences.dart';

class PlayerProfile {
  static const _key = 'player_name';

  static Future<String?> getName() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_key);
    return (name == null || name.trim().isEmpty) ? null : name;
  }

  static Future<void> setName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, name.trim());
  }
}