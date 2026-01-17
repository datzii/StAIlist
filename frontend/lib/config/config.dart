import 'package:flutter/material.dart';

// --- CONFIGURACIÓ DEL TEMA I COLORS ---
class AppColors {
  static const primary = Color(0xFF7317cf);
  static const primaryLime = Color(0xFFD4F416);
  static const backgroundDark = Color(0xFF191121);
  static const surfaceDark = Color(0xFF251b30);
  static const inputDark = Color(0xFF2d2238);
  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFF734e97);
}

const userId = "e25d8d53-6bd6-433e-8d1a-65634f9ce4b1";

Color colorForCategory(String value) {
  const Map<String, Color> palette = {
    // -------- CLOTHING TYPES --------
    "shirt": Color(0xFF4CAF50),     // Green
    "pants": Color(0xFF3F51B5),     // Indigo
    "jacket": Color(0xFF607D8B),    // Blue Grey
    "dress": Color(0xFFE91E63),     // Pink
    "shoes": Color(0xFF795548),     // Brown
    "accessory": Color(0xFFFFC107), // Amber
    "hoodie": Color(0xFF009688),    // Teal
    "skirt": Color(0xFF9C27B0),     // Purple
    "shorts": Color(0xFF03A9F4),    // Light Blue

    // -------- SEASONS --------
    "summer": Color(0xFFFF9800),    // Orange (warm)
    "winter": Color(0xFF90A4AE),    // Cool Blue Grey
    "spring": Color(0xFF8BC34A),    // Fresh Green
    "autumn": Color(0xFF8D6E63),    // Earth Brown
    "all_season": Color(0xFF9E9E9E),// Neutral Grey

    // -------- COLORS --------
    "black": Color(0xFF212121),
    "white": Color(0xFFBDBDBD),     // Soft grey (visible)
    "blue": Color(0xFF2196F3),
    "green": Color(0xFF4CAF50),
    "red": Color(0xFFF44336),
    "tan": Color(0xFFD2B48C),

    // -------- MATERIALS --------
    "cotton": Color(0xFF81C784),    // Soft green
    "denim": Color(0xFF1E88E5),     // Denim blue
    "leather": Color(0xFF6D4C41),   // Dark brown
  };

  return palette[value.toLowerCase()] ?? AppColors.primary;
}
