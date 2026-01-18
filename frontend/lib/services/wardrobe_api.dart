import 'dart:convert';
import 'package:http/http.dart' as http;

class WardrobeApi {
  static const String baseUrl = "http://10.0.2.2:8000";

  static Future<List<Map<String, dynamic>>> fetchWardrobe(String userId) async {
    final response = await http.get(Uri.parse("$baseUrl/clothes/all/$userId"));

    if (response.statusCode != 200) {
      throw Exception("Failed to load wardrobe");
    }

    final data = jsonDecode(response.body);

    // Ensure each item is Map<String, dynamic>
    if (data is List) {
      return data
          .map<Map<String, dynamic>>((item) => Map<String, dynamic>.from(item))
          .toList();
    } else {
      throw Exception("Unexpected data format: ${data.runtimeType}");
    }
  }

  static Future<List<Map<String, dynamic>>> fetchOutfits(String userId) async {
    final response = await http.get(Uri.parse("$baseUrl/outfit/all/$userId"));

    if (response.statusCode != 200) {
      throw Exception("Failed to load outfits");
    }

    final data = jsonDecode(response.body);

    // Ensure each item is Map<String, dynamic>
    if (data is List) {
      return data
          .map<Map<String, dynamic>>((item) => Map<String, dynamic>.from(item))
          .toList();
    } else {
      throw Exception("Unexpected data format: ${data.runtimeType}");
    }
  }

  static Future<void> deleteOutfit({
    required String userId,
    required String outfitId,
  }) async {
    final response = await http.delete(
      Uri.parse("$baseUrl/outfit/delete/$userId/$outfitId"),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to delete outfit");
    }
  }

  static Future<Map<String, dynamic>> generateOutfit({
    required String userId,
    required List<String> selectedItems,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/outfit/generate"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "user_id": userId,
        "selected_items": selectedItems,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to generate outfit");
    }

    return Map<String, dynamic>.from(jsonDecode(response.body));
  }


  static Future<String> fetchAvatar(String userId) async {
    final response = await http.get(
      Uri.parse("$baseUrl/avatars/get/$userId"),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to load avatar");
    }

    final data = jsonDecode(response.body);

    return data;
  }
}
