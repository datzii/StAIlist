import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalWardrobeStorage {
  static const _wardrobeKey = "wardrobe_data";
  static const _avatarKey = "user_avatar";
  static const _outfitsKey = "outfits_data";
  static const _dailyOutfitsKey = "daily_outfits_key";

  /// Saves a list of wardrobe items to local storage.
  static Future<void> saveWardrobe(List<Map<String, dynamic>> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_wardrobeKey, jsonEncode(data));
  }

  /// Loads the wardrobe items from local storage.
  static Future<List<Map<String, dynamic>>?> loadWardrobe() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_wardrobeKey);

    if (raw == null) return null;

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map<Map<String, dynamic>>((item) => Map<String, dynamic>.from(item)).toList();
  }

  /// Saves daily outfits returned by backend
  static Future<void> saveDailyOutfits(
    List<Map<String, dynamic>> daily,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dailyOutfitsKey, jsonEncode(daily));
  }

  /// Loads daily outfits from local storage
  static Future<List<Map<String, dynamic>>?> loadDailyOutfits() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_dailyOutfitsKey);

    if (raw == null) return null;

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map<Map<String, dynamic>>(
            (item) => Map<String, dynamic>.from(item))
        .toList();
  }

  /// Saves outfits returned by backend
  static Future<void> saveOutfits(
    List<Map<String, dynamic>> outfits,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_outfitsKey, jsonEncode(outfits));
  }

  /// Loads outfits from local storage
  static Future<List<Map<String, dynamic>>?> loadOutfits() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_outfitsKey);

    if (raw == null) return null;

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map<Map<String, dynamic>>(
            (item) => Map<String, dynamic>.from(item))
        .toList();
  }

  /// Saves the avatar URL or identifier.
  static Future<void> saveAvatar(String avatar) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_avatarKey, avatar);
  }

  /// Loads the avatar URL or identifier.
  static Future<String?> loadAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_avatarKey);
  }

  /// Clears all stored data.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_wardrobeKey);
    await prefs.remove(_avatarKey);
    await prefs.remove(_outfitsKey);
    await prefs.remove(_dailyOutfitsKey);
  }
}

