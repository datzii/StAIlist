import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherDay {
  final String date;
  final double tempMax;
  final double tempMin;
  final double feelsLike;
  final double humidity;
  final double precipProb;
  final List<String>? precipType;
  final double windSpeed;
  final double cloudCover;
  final String conditions;
  final String description;
  final String icon;

  WeatherDay({
    required this.date,
    required this.tempMax,
    required this.tempMin,
    required this.feelsLike,
    required this.humidity,
    required this.precipProb,
    this.precipType,
    required this.windSpeed,
    required this.cloudCover,
    required this.conditions,
    required this.description,
    required this.icon,
  });

  factory WeatherDay.fromJson(Map<String, dynamic> json) {
    return WeatherDay(
      date: json['datetime'] ?? '',
      tempMax: (json['tempmax'] ?? 0).toDouble(),
      tempMin: (json['tempmin'] ?? 0).toDouble(),
      feelsLike: (json['feelslike'] ?? 0).toDouble(),
      humidity: (json['humidity'] ?? 0).toDouble(),
      precipProb: (json['precipprob'] ?? 0).toDouble(),
      precipType: json['preciptype'] != null 
          ? List<String>.from(json['preciptype']) 
          : null,
      windSpeed: (json['windspeed'] ?? 0).toDouble(),
      cloudCover: (json['cloudcover'] ?? 0).toDouble(),
      conditions: json['conditions'] ?? '',
      description: json['description'] ?? '',
      icon: json['icon'] ?? '',
    );
  }

  /// Returns an emoji representing the weather condition
  String get weatherEmoji {
    switch (icon) {
      case 'snow':
        return '❄️';
      case 'rain':
        return '🌧️';
      case 'fog':
        return '🌫️';
      case 'wind':
        return '💨';
      case 'cloudy':
        return '☁️';
      case 'partly-cloudy-day':
        return '⛅';
      case 'partly-cloudy-night':
        return '🌙';
      case 'clear-day':
        return '☀️';
      case 'clear-night':
        return '🌙';
      default:
        return '🌤️';
    }
  }

  /// Returns day of week from date string (YYYY-MM-DD)
  String get dayOfWeek {
    final parts = date.split('-');
    if (parts.length != 3) return '';
    final dt = DateTime(
      int.parse(parts[0]), 
      int.parse(parts[1]), 
      int.parse(parts[2])
    );
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[dt.weekday - 1];
  }

  String get fullDayOfWeek {
    final parts = date.split('-');
    if (parts.length != 3) return '';
    final dt = DateTime(
      int.parse(parts[0]), 
      int.parse(parts[1]), 
      int.parse(parts[2])
    );
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[dt.weekday - 1];
  }

  /// Short date format (Jan 28)
  String get shortDate {
    final parts = date.split('-');
    if (parts.length != 3) return date;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final month = int.parse(parts[1]);
    final day = int.parse(parts[2]);
    return '${months[month - 1]} $day';
  }
}

class WeatherResponse {
  final String city;
  final String timezone;
  final List<WeatherDay> days;

  WeatherResponse({
    required this.city,
    required this.timezone,
    required this.days,
  });

  factory WeatherResponse.fromJson(Map<String, dynamic> json) {
    final daysList = (json['days'] as List<dynamic>?)
        ?.map((d) => WeatherDay.fromJson(d))
        .toList() ?? [];
    
    return WeatherResponse(
      city: json['resolvedAddress'] ?? json['address'] ?? '',
      timezone: json['timezone'] ?? '',
      days: daysList,
    );
  }
}

class WeatherService {
  static const String _apiKey = '5HNQE2Z5M5LZDEXTLNLT8GJCR';
  static const String _baseUrl = 'https://weather.visualcrossing.com/VisualCrossingWebServices/rest/services/timeline/';

  /// Fetches weather data for a city and date range
  static Future<WeatherResponse> fetchWeather({
    required String city,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final start = _formatDate(startDate);
    final end = _formatDate(endDate);
    
    final url = '$_baseUrl$city/$start/$end'
        '?unitGroup=metric'
        '&key=$_apiKey'
        '&contentType=json'
        '&include=days';

    final response = await http.get(Uri.parse(url));

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch weather data: ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    return WeatherResponse.fromJson(data);
  }

  static String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

