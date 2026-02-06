import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

final String baseUrl = dotenv.env['BASE_URL']!;

// --- CONFIGURATION OF THEME & COLORS ---
class AppColors {
  static const primary = Color(0xFF7317cf);
  static const primaryLime = Color(0xFFD4F416);
  static const backgroundDark = Color(0xFF191121);
  static const surfaceDark = Color(0xFF251b30);
  static const inputDark = Color(0xFF2d2238);
  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFF734e97);
}

// Map colors for clothing types, seasons, colors, and materials
Color colorForCategory(String value) {
  const Map<String, Color> palette = {
    // -------- CLOTHING TYPES --------
    "shirt": Color(0xFF4CAF50),     
    "t-shirt": Color(0xFF8BC34A),
    "pants": Color(0xFF3F51B5),     
    "jeans": Color(0xFF2196F3),
    "jacket": Color(0xFF607D8B),    
    "coat": Color(0xFF455A64),
    "dress": Color(0xFFE91E63),     
    "skirt": Color(0xFF9C27B0),     
    "shorts": Color(0xFF03A9F4),    
    "hoodie": Color(0xFF009688),    
    "sweater": Color(0xFF795548),
    "shoes": Color(0xFF6D4C41),     
    "boots": Color(0xFF3E2723),
    "sandals": Color(0xFFFFC107),
    "accessory": Color(0xFFFFEB3B), 
    "hat": Color(0xFF8D6E63),
    "scarf": Color(0xFFB39DDB),
    "gloves": Color(0xFF90A4AE),
    "socks": Color(0xFFCDDC39),
    "belt": Color(0xFF795548),
    "bag": Color(0xFFEF6C00),

    // -------- SEASONS --------
    "summer": Color(0xFFFF9800),    
    "winter": Color(0xFF90A4AE),    
    "spring": Color(0xFF8BC34A),    
    "autumn": Color(0xFF8D6E63),    
    "all_season": Color(0xFF9E9E9E),

    // -------- COLORS --------
    "white": Color(0xFFFFFFFF),
    "black": Color(0xFF212121),
    "gray": Color(0xFF9E9E9E),
    "red": Color(0xFFF44336),
    "blue": Color(0xFF2196F3),
    "green": Color(0xFF4CAF50),
    "yellow": Color(0xFFFFEB3B),
    "orange": Color(0xFFFF9800),
    "purple": Color(0xFF9C27B0),
    "pink": Color(0xFFE91E63),
    "brown": Color(0xFF6D4C41),
    "beige": Color(0xFFF5F5DC),
    "navy": Color(0xFF001F54),
    "olive": Color(0xFF808000),
    "maroon": Color(0xFF800000),
    "teal": Color(0xFF009688),

    // -------- MATERIALS --------
    "cotton": Color(0xFF81C784),    
    "wool": Color(0xFFB39DDB),
    "polyester": Color(0xFF90CAF9),
    "leather": Color(0xFF6D4C41),   
    "denim": Color(0xFF1E88E5),     
    "silk": Color(0xFFFFCDD2),
    "linen": Color(0xFFFFF9C4),
    "nylon": Color(0xFFB0BEC5),
    "rayon": Color(0xFFCE93D8),
    "spandex": Color(0xFFFFAB91),
    "fleece": Color(0xFFBCAAA4),
    "velvet": Color(0xFF7E57C2),
  };

  return palette[value.toLowerCase()] ?? AppColors.primary;
}
