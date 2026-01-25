import 'package:shared_preferences/shared_preferences.dart';

class LocalAuthStorage {
  static const _userIdKey = "user_id";
  static const _accessTokenKey = "access_token";

  static Future<void> saveSession({
    required String userId,
    required String accessToken,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userIdKey, userId);
    await prefs.setString(_accessTokenKey, accessToken);
  }

  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_accessTokenKey);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
    await prefs.remove(_accessTokenKey);
  }
}
