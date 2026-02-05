import 'package:flutter/material.dart';
import '../../config/config.dart';
import '../../services/weather_service.dart';
import '../../services/wardrobe_api.dart';
import '../../services/local_auth_storage.dart';
import '../try_on/processing_screen_try_on.dart';

class PlanTripTab extends StatefulWidget {
  const PlanTripTab({super.key});

  @override
  State<PlanTripTab> createState() => _PlanTripTabState();
}

class _PlanTripTabState extends State<PlanTripTab> {
  // Form state
  String? _selectedCity;
  DateTimeRange? _selectedDateRange;
  String? _selectedOccasion;
  final TextEditingController _customOccasionController = TextEditingController();

  // Loading states
  bool _isLoadingWeather = false;
  bool _isLoadingOutfits = false;
  
  // Data
  WeatherResponse? _weatherData;
  Map<String, dynamic>? _tripOutfits;
  String? _errorMessage;

  // Available cities
  static const List<String> _cities = [
    'Barcelona',
    'Madrid',
    'Paris',
    'London',
    'New York',
    'Tokyo',
    'Rome',
    'Berlin',
    'Amsterdam',
    'Vienna',
    'Lisbon',
    'Prague',
    'Milan',
    'Dubai',
    'Singapore',
  ];

  // Occasion options
  static const List<String> _occasions = [
    'Business Travel',
    'Tourism',
    'With Friends',
    'With Family',
    'Romantic Getaway',
    'Adventure Trip',
    'Conference/Event',
  ];

  @override
  void dispose() {
    _customOccasionController.dispose();
    super.dispose();
  }

  String get _effectiveOccasion {
    if (_customOccasionController.text.isNotEmpty) {
      return _customOccasionController.text;
    }
    return _selectedOccasion ?? 'Tourism';
  }

  bool get _canFetchWeather =>
      _selectedCity != null && _selectedDateRange != null;

  bool get _canGenerateOutfits =>
      _weatherData != null && !_isLoadingOutfits;

  Future<void> _fetchWeather() async {
    if (!_canFetchWeather) return;

    setState(() {
      _isLoadingWeather = true;
      _errorMessage = null;
      _weatherData = null;
      _tripOutfits = null;
    });

    try {
      final weather = await WeatherService.fetchWeather(
        city: _selectedCity!,
        startDate: _selectedDateRange!.start,
        endDate: _selectedDateRange!.end,
      );
      
      if (mounted) {
        setState(() {
          _weatherData = weather;
          _isLoadingWeather = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to fetch weather: $e';
          _isLoadingWeather = false;
        });
      }
    }
  }

  Future<void> _generateOutfits() async {
    if (_weatherData == null) return;

    setState(() {
      _isLoadingOutfits = true;
      _errorMessage = null;
    });

    try {
      final userId = await LocalAuthStorage.getUserId();
      if (userId == null) {
        throw Exception("User not logged in");
      }

      // Prepare days data for the API
      final daysData = _weatherData!.days.map((day) => {
        'date': day.date,
        'day_of_week': day.fullDayOfWeek,
        'temp_max': day.tempMax,
        'temp_min': day.tempMin,
        'feels_like': day.feelsLike,
        'conditions': day.conditions,
        'icon': day.icon,
      }).toList();

      final result = await WardrobeApi.generateTripOutfits(
        userId: userId,
        city: _selectedCity!,
        occasion: _effectiveOccasion,
        days: daysData,
      );

      if (mounted) {
        setState(() {
          _tripOutfits = result;
          _isLoadingOutfits = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to generate outfits: $e';
          _isLoadingOutfits = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to generate trip outfits'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _selectDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDateRange: _selectedDateRange,
      saveText: 'SELECT',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppColors.primaryLime,
              onPrimary: Colors.black,
              surface: AppColors.surfaceDark,
              onSurface: Colors.white,
              secondary: AppColors.primaryLime,
              onSecondary: Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryLime,
              ),
            ),
            appBarTheme: AppBarTheme(
              backgroundColor: AppColors.surfaceDark,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            dialogBackgroundColor: AppColors.backgroundDark,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
        // Reset weather and outfits when dates change
        _weatherData = null;
        _tripOutfits = null;
      });
    }
  }

  void _onTryOn(List<dynamic> items) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProcessingScreen(
          selectedItems: items.map((e) => e['internal_image_url'] as String).toList(),
          selectedItemIds: items.map((e) => e['id'] as String).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Trip Planning Form
          _buildPlanningForm(),
          
          // Error message
          if (_errorMessage != null)
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade900.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade700.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red.shade400),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: Colors.red.shade300),
                    ),
                  ),
                ],
              ),
            ),

          // Weather Preview
          if (_isLoadingWeather)
            _buildLoadingWeather()
          else if (_weatherData != null)
            _buildWeatherPreview(),

          // Generate Button
          if (_weatherData != null && _tripOutfits == null)
            _buildGenerateButton(),

          // Outfit Results
          if (_isLoadingOutfits)
            _buildLoadingOutfits()
          else if (_tripOutfits != null)
            _buildTripOutfits(),

          const SizedBox(height: 100), // Bottom padding
        ],
      ),
    );
  }

  Widget _buildPlanningForm() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLime.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.flight_takeoff, color: AppColors.primaryLime),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Plan Your Trip',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'We\'ll pack your wardrobe for you',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),

          // City Dropdown
          const Text(
            'Destination',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.inputDark,
              borderRadius: BorderRadius.circular(14),
            ),
            child: DropdownButtonFormField<String>(
              value: _selectedCity,
              hint: Text('Select a city', style: TextStyle(color: Colors.grey[500])),
              dropdownColor: AppColors.surfaceDark,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                prefixIcon: Icon(Icons.location_city, color: Colors.grey[500]),
              ),
              borderRadius: BorderRadius.circular(14),
              items: _cities.map((city) => DropdownMenuItem(
                value: city,
                child: Text(city),
              )).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCity = value;
                  _weatherData = null;
                  _tripOutfits = null;
                });
              },
            ),
          ),

          const SizedBox(height: 20),

          // Date Range
          const Text(
            'Travel Dates',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.white),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _selectDateRange,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.inputDark,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_month, color: Colors.grey[500]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _selectedDateRange != null
                          ? '${_formatDate(_selectedDateRange!.start)} - ${_formatDate(_selectedDateRange!.end)}'
                          : 'Select dates',
                      style: TextStyle(
                        color: _selectedDateRange != null 
                            ? Colors.white 
                            : Colors.grey[500],
                      ),
                    ),
                  ),
                  if (_selectedDateRange != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLime,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_selectedDateRange!.duration.inDays + 1} days',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Occasion
          const Text(
            'Occasion',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _occasions.map((occasion) {
              final isSelected = _selectedOccasion == occasion;
              return ChoiceChip(
                label: Text(occasion),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _selectedOccasion = selected ? occasion : null;
                    if (selected) _customOccasionController.clear();
                  });
                },
                backgroundColor: AppColors.inputDark,
                selectedColor: AppColors.primaryLime,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.black : Colors.white,
                  fontSize: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              );
            }).toList(),
          ),
          
          const SizedBox(height: 12),
          
          TextField(
            controller: _customOccasionController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Or describe your occasion...',
              hintStyle: TextStyle(color: Colors.grey[500]),
              filled: true,
              fillColor: AppColors.inputDark,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              prefixIcon: Icon(Icons.edit, color: Colors.grey[500]),
            ),
            onChanged: (value) {
              if (value.isNotEmpty) {
                setState(() => _selectedOccasion = null);
              }
            },
          ),

          const SizedBox(height: 24),

          // Fetch Weather Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _canFetchWeather && !_isLoadingWeather
                  ? _fetchWeather
                  : null,
              icon: _isLoadingWeather
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : const Icon(Icons.cloud_outlined),
              label: Text(_isLoadingWeather 
                  ? 'Checking Weather...' 
                  : 'Check Weather'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryLime,
                foregroundColor: Colors.black,
                disabledBackgroundColor: AppColors.primaryLime.withOpacity(0.3),
                disabledForegroundColor: Colors.black45,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingWeather() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const CircularProgressIndicator(color: AppColors.primaryLime),
          const SizedBox(height: 16),
          Text(
            'Fetching weather for $_selectedCity...',
            style: TextStyle(color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherPreview() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Icon(Icons.wb_sunny, size: 20, color: AppColors.primaryLime),
                const SizedBox(width: 8),
                Text(
                  'Weather in ${_weatherData!.city}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 160,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _weatherData!.days.length,
              itemBuilder: (context, index) {
                final day = _weatherData!.days[index];
                return _buildWeatherDayCard(day, index == 0);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherDayCard(WeatherDay day, bool isFirst) {
    return Container(
      width: 120,
      margin: EdgeInsets.only(right: 12, left: isFirst ? 0 : 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _getWeatherGradient(day.icon),
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _getWeatherGradient(day.icon)[0].withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        // mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            day.dayOfWeek,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          Text(
            day.shortDate,
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              day.weatherEmoji,
              style: const TextStyle(fontSize: 28),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                '${day.tempMax.round()}°',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                ' / ${day.tempMin.round()}°',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(
                Icons.thermostat,
                size: 11,
                color: Colors.white.withOpacity(0.8),
              ),
              Text(
                ' ${day.feelsLike.round()}°',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 10,
                ),
              ),
            ],
          ),
          if (day.precipProb > 20)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                children: [
                  Icon(
                    Icons.water_drop,
                    size: 11,
                    color: Colors.white.withOpacity(0.8),
                  ),
                  Text(
                    ' ${day.precipProb.round()}%',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Color> _getWeatherGradient(String icon) {
    switch (icon) {
      case 'rain':
        return [const Color(0xFF4A6FA5), const Color(0xFF2E4057)];
      case 'snow':
        return [const Color(0xFF8EADC1), const Color(0xFF5D7C93)];
      case 'cloudy':
        return [const Color(0xFF6B7C93), const Color(0xFF4A5568)];
      case 'partly-cloudy-day':
        return [const Color(0xFF64B5F6), const Color(0xFF1976D2)];
      case 'clear-day':
        return [const Color(0xFFFFB74D), const Color(0xFFFF9800)];
      case 'fog':
        return [const Color(0xFF90A4AE), const Color(0xFF607D8B)];
      default:
        return [const Color(0xFF42A5F5), const Color(0xFF1565C0)];
    }
  }

  Widget _buildGenerateButton() {
    return Container(
      margin: const EdgeInsets.all(16),
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _canGenerateOutfits ? _generateOutfits : null,
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Generate Outfit for Each Day'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryLime,
          foregroundColor: Colors.black,
          disabledBackgroundColor: AppColors.primaryLime.withOpacity(0.3),
          disabledForegroundColor: Colors.black45,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  Widget _buildLoadingOutfits() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primaryLime.withOpacity(0.3),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(seconds: 2),
                builder: (context, value, child) {
                  return Transform.rotate(
                    angle: value * 6.28,
                    child: child,
                  );
                },
                child: Icon(
                  Icons.auto_awesome,
                  color: AppColors.primaryLime,
                  size: 40,
                ),
                onEnd: () {},
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Styling your trip...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Our AI stylist is picking the perfect outfits\nfor each day of your adventure',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripOutfits() {
    final outfits = _tripOutfits!['daily_outfits'] as List<dynamic>? ?? [];
    final summary = _tripOutfits!['trip_summary'] as String? ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Trip Summary
        if (summary.isNotEmpty)
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryLime.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primaryLime.withOpacity(0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, size: 20, color: AppColors.primaryLime),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Packing Tips',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        summary,
                        style: TextStyle(fontSize: 13, color: Colors.grey[300]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        // Daily Outfits
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.checkroom, size: 20, color: AppColors.primaryLime),
              const SizedBox(width: 8),
              const Text(
                'Your Trip Outfits',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Text(
                '${outfits.length} days',
                style: TextStyle(color: Colors.grey[500], fontSize: 13),
              ),
            ],
          ),
        ),

        ...outfits.asMap().entries.map((entry) {
          final index = entry.key;
          final outfit = entry.value as Map<String, dynamic>;
          final weatherDay = _weatherData!.days.length > index 
              ? _weatherData!.days[index] 
              : null;
          return _buildDayOutfitCard(outfit, weatherDay);
        }),
      ],
    );
  }

  Widget _buildDayOutfitCard(Map<String, dynamic> outfit, WeatherDay? weather) {
    final items = outfit['items'] as List<dynamic>? ?? [];
    final title = outfit['title'] ?? 'Day Outfit';
    final description = outfit['description'] ?? '';
    final dayOfWeek = outfit['day_of_week'] ?? '';
    final date = outfit['date'] ?? '';
    final stylingTips = outfit['styling_tips'] ?? '';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day Header with Weather
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.inputDark,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLime.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    weather?.weatherEmoji ?? '🌤️',
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dayOfWeek,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        date,
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (weather != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${weather.tempMax.round()}°',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        Text(
                          ' / ${weather.tempMin.round()}°',
                          style: TextStyle(color: Colors.grey[400]),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 13,
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Items Grid
                SizedBox(
                  height: 110,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Container(
                        width: 100,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: AppColors.inputDark,
                          border: Border.all(color: AppColors.primaryLime.withOpacity(0.3)),
                          image: item['image_url'] != null
                              ? DecorationImage(
                                  image: NetworkImage(item['image_url']),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: item['image_url'] == null
                            ? Center(
                                child: Icon(
                                  Icons.checkroom,
                                  color: Colors.grey[600],
                                ),
                              )
                            : null,
                      );
                    },
                  ),
                ),

                if (stylingTips.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLime.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryLime.withOpacity(0.2)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('💡', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            stylingTips,
                            style: TextStyle(fontSize: 12, color: Colors.grey[300]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          // TODO: Allow editing outfit
                        },
                        icon: const Icon(Icons.edit, size: 18),
                        label: const Text('Edit'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.white.withOpacity(0.2)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: items.isNotEmpty 
                            ? () => _onTryOn(items) 
                            : null,
                        icon: const Icon(Icons.checkroom, size: 18),
                        label: const Text('Try On'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryLime,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}';
  }
}
