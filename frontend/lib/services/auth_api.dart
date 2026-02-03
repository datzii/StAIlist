import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/config.dart' as config;

class AuthApi {
  static const String baseUrl = config.baseUrl;

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/login"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": email,
        "password": password,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Invalid email or password");
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String displayName,
    List<String>? styles,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/register"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": email,
        "password": password,
        "display_name": displayName,
        "styles": styles ?? [],
      }),
    );

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      throw Exception(body["detail"] ?? "Registration failed");
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
