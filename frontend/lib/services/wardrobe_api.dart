import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import 'package:http_parser/http_parser.dart';
import '../config/config.dart' as config;

class WardrobeApi {
  static const String baseUrl = config.baseUrl;

  /// CLOTHING ITEMS ///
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

  static Future<Map<String, dynamic>> addClothingItemMobile({
    required String userId,
    required File imageFile,
  }) async {
    final uri = Uri.parse("$baseUrl/clothes/add");

    final request = http.MultipartRequest('POST', uri);

    request.fields['user_id'] = userId;

    request.files.add(
      await http.MultipartFile.fromPath(
        'image', // must match FastAPI param name
        imageFile.path,
        contentType: MediaType('image', 'png'),
      ),
    );

    final response = await request.send();

    if (response.statusCode != 200) {
      throw Exception("Failed to add clothing item");
    }

    final body = await response.stream.bytesToString();
    return Map<String, dynamic>.from(jsonDecode(body));
  }

  static Future<Map<String, dynamic>> addClothingItemWeb({
    required String userId,
    required Uint8List bytes,
  }) async {
    final uri = Uri.parse("$baseUrl/clothes/add");

    final request = http.MultipartRequest('POST', uri);

    request.fields['user_id'] = userId;

    request.files.add(
      await http.MultipartFile.fromBytes(
        'image', // must match FastAPI param name
        bytes,
        filename: 'clothes.png',
        contentType: MediaType('image', 'png'),
      ),
    );

    final response = await request.send();

    if (response.statusCode != 200) {
      throw Exception("Failed to add clothing item");
    }

    final body = await response.stream.bytesToString();
    return Map<String, dynamic>.from(jsonDecode(body));
  }

  static Future<void> deleteClothingItem({
    required String userId,
    required String clothingItemId,
  }) async {
    final response = await http.delete(
      Uri.parse("$baseUrl/clothes/delete/$userId/$clothingItemId"),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to delete clothing item");
    }
  }

  static Future<Map<String, dynamic>> updateClothingItem({
    required String userId,
    required String clothingItemId,
    required String type,
    required String color,
    required String season,
    required String material,
  }) async {
    final uri = Uri.parse("$baseUrl/clothes/update/$userId/$clothingItemId");

    final response = await http.put(
      uri,
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "type": type,
        "color": color,
        "season": season,
        "material": material,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to update clothing item");
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }


  /// OUTFITS ///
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
    required List<String> selectedItemIds,
    String? title,
    String? folderId,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/outfit/generate"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "user_id": userId,
        "selected_items": selectedItems,
        "selected_item_ids": selectedItemIds,
        if (title != null) "title": title,
        if (folderId != null) "folder_id": folderId,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to generate outfit");
    }

    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  static Future<Map<String, dynamic>> updateOutfit({
    required String userId,
    required String outfitId,
    String? title,
    String? folderId,
    bool? isFavorite,
  }) async {
    final response = await http.put(
      Uri.parse("$baseUrl/outfit/update/$userId/$outfitId"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        if (title != null) "title": title,
        if (folderId != null) "folder_id": folderId,
        if (isFavorite != null) "is_favorite": isFavorite,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to update outfit");
    }

    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  // --- OUTFIT FOLDERS ---

  static Future<List<Map<String, dynamic>>> fetchFolders(String userId) async {
    final response = await http.get(Uri.parse("$baseUrl/outfit/folders/$userId"));

    if (response.statusCode != 200) {
      throw Exception("Failed to load folders");
    }

    final data = jsonDecode(response.body);

    if (data is List) {
      return data
          .map<Map<String, dynamic>>((item) => Map<String, dynamic>.from(item))
          .toList();
    } else {
      throw Exception("Unexpected data format: ${data.runtimeType}");
    }
  }

  static Future<Map<String, dynamic>> createFolder({
    required String userId,
    required String name,
    bool isFavorites = false,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/outfit/folders/create"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "user_id": userId,
        "name": name,
        "is_favorites": isFavorites,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to create folder");
    }

    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  static Future<void> deleteFolder({
    required String userId,
    required String folderId,
  }) async {
    final response = await http.delete(
      Uri.parse("$baseUrl/outfit/folders/delete/$userId/$folderId"),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to delete folder");
    }
  }

  /// AVATARS ///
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

  static Future<String> uploadAvatarMobile({
    required String userId,
    required File imageFile,
  }) async {
    final uri = Uri.parse("$baseUrl/avatars/add");

    final request = http.MultipartRequest('POST', uri);

    // Add userId as a normal form field
    request.fields['user_id'] = userId;

    // Add image file
    request.files.add(
      await http.MultipartFile.fromPath(
        'image', // must match backend
        imageFile.path,
        contentType: MediaType('image', 'png'),
      ),
    );

    final response = await request.send();
    debugPrint("Upload Avatar Response Status: $response");

    if (response.statusCode != 200) {
      throw Exception("Failed to upload avatar");
    }

    final body = await response.stream.bytesToString();
    return jsonDecode(body) as String;
  }

  static Future<String> uploadAvatarWeb({
    required String userId,
    required Uint8List bytes,
  }) async {
    final uri = Uri.parse("$baseUrl/avatars/add");

    final request = http.MultipartRequest('POST', uri);

    // Add userId as a normal form field
    request.fields['user_id'] = userId;

    // Add image file
    request.files.add(
      await http.MultipartFile.fromBytes(
        'image', // must match backend
        bytes,
        filename: 'avatar.png',
        contentType: MediaType('image', 'png'),
      ),
    );

    final response = await request.send();
    debugPrint("Upload Avatar Response Status: $response");

    if (response.statusCode != 200) {
      throw Exception("Failed to upload avatar");
    }

    final body = await response.stream.bytesToString();
    return jsonDecode(body) as String;
  }
  static Future<Map<String, dynamic>> recommendOutfits({
    required String userId,
    String occasion = "daily inspiration",
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/outfit/recommend"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "user_id": userId,
        "occasion": occasion,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to get outfit recommendations");
    }

    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  /// TRIP OUTFITS ///
  static Future<Map<String, dynamic>> generateTripOutfits({
    required String userId,
    required String city,
    required String occasion,
    required List<Map<String, dynamic>> days,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/outfit/trip"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "user_id": userId,
        "city": city,
        "occasion": occasion,
        "days": days,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to generate trip outfits: ${response.body}");
    }

    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  static Future<Map<String, dynamic>> fetchDailyOutfits(String userId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/outfit/daily/generate/$userId'),
      headers: {
        'Content-Type': 'application/json'
      },
    );

    debugPrint(response.body);

    return jsonDecode(response.body);
  }
}
