import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/config.dart' as config;
import 'package:google_sign_in/google_sign_in.dart';

class AuthApi {
  static final String baseUrl = config.baseUrl;

  // Configure Google Sign-In
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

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

    /// Sign in with Google
  static Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      // Trigger Google Sign-In flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        throw Exception("Google sign-in cancelled");
      }

      // Get authentication tokens
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      // On web, idToken might be null, so we use accessToken or email as fallback
      String? token = googleAuth.idToken ?? googleAuth.accessToken;
      
      if (token == null) {
        throw Exception("Failed to get Google authentication token");
      }

      // Send token and user info to backend
      final response = await http.post(
        Uri.parse("$baseUrl/auth/google/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "id_token": googleAuth.idToken,
          "access_token": googleAuth.accessToken,
          "email": googleUser.email,
          "display_name": googleUser.displayName ?? "",
        }),
      );

      if (response.statusCode != 200) {
        final body = jsonDecode(response.body);
        throw Exception(body["detail"] ?? "Google authentication failed");
      }

      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      await _googleSignIn.signOut(); // Clean up on error
      rethrow;
    }
  }

  /// Register with Google (for new users who need to set preferences)
  static Future<Map<String, dynamic>> registerWithGoogle({
    required String? idToken,
    required String? accessToken,
    required String email,
    required String displayName,
    List<String>? styles,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/google/register"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "id_token": idToken,
        "access_token": accessToken,
        "email": email,
        "display_name": displayName,
        "styles": styles ?? [],
      }),
    );

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      throw Exception(body["detail"] ?? "Google registration failed");
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Sign out from Google
  static Future<void> signOutGoogle() async {
    await _googleSignIn.signOut();
  }
}
