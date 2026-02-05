import 'package:flutter/material.dart';
import 'package:frontend/services/local_storage_wardrobe.dart';

import '../../services/wardrobe_api.dart';
import '../../config/config.dart';
import '../../services/local_auth_storage.dart';
import '../try_on/processing_screen_try_on.dart';
import 'plan_trip_tab.dart';

enum DailyOutfitStatus {
  loading,
  computing,
  ready,
  failed,
}

class OutfitRecommenderScreen extends StatefulWidget {
  const OutfitRecommenderScreen({super.key});

  @override
  State<OutfitRecommenderScreen> createState() => _OutfitRecommenderScreenState();
}

class _OutfitRecommenderScreenState extends State<OutfitRecommenderScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _occasionController = TextEditingController();
  
  // State variables for recommendations
  List<dynamic> _recommendations = [];
  bool _isLoading = true;
  String _currentOccasion = "daily inspiration";
  
  // Weather data for Outfit of the Day
  Map<String, dynamic>? _weather;

  DailyOutfitStatus _status = DailyOutfitStatus.loading;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadDailyFromLocal();
  }

    /// Loads daily outfits from local storage
  Future<void> _loadDailyFromLocal() async {
    setState(() => _status = DailyOutfitStatus.loading);

    final outfits = await LocalWardrobeStorage.loadDailyOutfits();

    if (outfits != null && outfits.isNotEmpty) {
      setState(() {
        _recommendations = outfits;
        _status = DailyOutfitStatus.ready;
        _currentOccasion = "daily inspiration";
      });
    } else {
      setState(() {
        _status = DailyOutfitStatus.computing;
      });
      _fetchDailyOutfits();
    }
  }
  
  /// Polls backend for Outfit of the Day until ready or failed
  Future<void> _fetchDailyOutfits() async {
    final userId = await LocalAuthStorage.getUserId();
    if (userId == null) return;

    try {
      final result = await WardrobeApi.fetchDailyOutfits(userId);

      if (!mounted) return;

      switch (result['status']) {
        case 'computing':
          setState(() => _status = DailyOutfitStatus.computing);
          Future.delayed(const Duration(seconds: 3), _fetchDailyOutfits);
          break;

        case 'failed':
          setState(() => _status = DailyOutfitStatus.failed);
          break;

        case 'completed':
          final outfits = (result['recommendations'] as List<dynamic>)
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          
          // Get weather data if available
          final weather = result['weather'] as Map<String, dynamic>?;

          await LocalWardrobeStorage.saveDailyOutfits(outfits);

          setState(() {
            _recommendations = outfits;
            _weather = weather;
            _status = DailyOutfitStatus.ready;
          });
          break;
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = DailyOutfitStatus.failed);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to load daily outfits'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }


  Future<void> _fetchRecommendations([String occasion = "daily inspiration"]) async {
    setState(() {
      _isLoading = true;
      _currentOccasion = occasion;
    });

    try {
      // Check cache first
      final cachedOutfits = await LocalWardrobeStorage.loadOccasionOutfits(occasion);
      if (cachedOutfits != null && cachedOutfits.isNotEmpty) {
        if (mounted) {
          setState(() {
            _recommendations = cachedOutfits;
            _isLoading = false;
          });
        }
        return; // Use cached data, no API call needed
      }

      // No cache, fetch from API
      final userId = await LocalAuthStorage.getUserId();
      if (userId == null) {
        throw Exception("User not logged in");
      }
      final result = await WardrobeApi.recommendOutfits(userId: userId, occasion: occasion);
      
      if (mounted) {
        final recommendations = (result['recommendations'] as List<dynamic>)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        
        // Save to cache for future use
        await LocalWardrobeStorage.saveOccasionOutfits(occasion, recommendations);
        
        setState(() {
          _recommendations = recommendations;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          // Show error
           ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to load recommendations'),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        });
      }
    }
  }

  void _onTryOn(List<dynamic> items) {
     // Navigate to processing screen with internal image URLs for AI processing
     // and clothing item IDs for saving the outfit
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
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildTabToggle(),
              const SizedBox(height: 24),
              Expanded(
                child: _tabController.index == 0
                    ? _buildInspirationTab()
                    : const PlanTripTab(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          "AI Stylist",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryLime,
          ),
        ),
        Text(
          "Personalized looks, styled by AI",
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildTabToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tabController.index = 0),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _tabController.index == 0
                      ? AppColors.primaryLime
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  "INSPIRATION",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _tabController.index == 0
                        ? Colors.black
                        : Colors.grey[400],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tabController.index = 1),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _tabController.index == 1
                      ? AppColors.primaryLime
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  "PLAN TRIP",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _tabController.index == 1
                        ? Colors.black
                        : Colors.grey[400],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInspirationTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSearchAndChips(),
        const SizedBox(height: 8),
        Expanded(
          child: _currentOccasion == "daily inspiration"
              ? _buildDailyOutfits()
              : _buildOtherRecommendations(),
        ),
      ],
    );
  }

  Widget _buildSearchAndChips() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: AppColors.surfaceDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("What's the occasion?",
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _occasionController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "e.g., Dinner date, Job interview...",
                    hintStyle: TextStyle(color: Colors.grey[500]),
                    filled: true,
                    fillColor: AppColors.inputDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onSubmitted: (value) {
                    if (value.isNotEmpty) _fetchRecommendations(value);
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () {
                  if (_occasionController.text.isNotEmpty) {
                    _fetchRecommendations(_occasionController.text);
                  }
                },
                icon: const Icon(Icons.auto_awesome),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryLime,
                  foregroundColor: Colors.black,
                ),
              )
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildChip("OOTD",
                    isSelected: _currentOccasion == "daily inspiration",
                    icon: Icons.wb_sunny_outlined),
                _buildChip("Work",
                    isSelected: _currentOccasion.toLowerCase() == "work"),
                _buildChip("Party",
                    isSelected: _currentOccasion.toLowerCase() == "party"),
                _buildChip("Date Night",
                    isSelected: _currentOccasion.toLowerCase() == "date night"),
                _buildChip("Gym",
                    isSelected: _currentOccasion.toLowerCase() == "gym"),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildChip(String label, {bool isSelected = false, IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ActionChip(
        avatar: icon != null 
            ? Icon(icon, size: 16, color: isSelected ? Colors.black : Colors.white)
            : null,
        label: Text(label),
        backgroundColor:
            isSelected ? AppColors.primaryLime : AppColors.inputDark,
        labelStyle: TextStyle(color: isSelected ? Colors.black : Colors.white),
        side: BorderSide(
            color: isSelected ? AppColors.primaryLime : Colors.transparent),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onPressed: () {
          if (label == "OOTD") {
            setState(() {
              _currentOccasion = "daily inspiration";
            });
            _loadDailyFromLocal();
          } else {
            _occasionController.text = label;
            _fetchRecommendations(label);
          }
        },
      ),
    );
  }

  Widget _buildDailyOutfits() {
    switch (_status) {
      case DailyOutfitStatus.loading:
      case DailyOutfitStatus.computing:
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              CircularProgressIndicator(color: AppColors.primaryLime),
              SizedBox(height: 16),
              Text(
                "Creating your Outfit of the Day ☀️",
                style: TextStyle(color: Colors.white70),
              ),
              SizedBox(height: 8),
              Text(
                "Checking the weather in Barcelona...",
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
        );
      case DailyOutfitStatus.failed:
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off, color: Colors.grey[600], size: 48),
              const SizedBox(height: 16),
              Text(
                "Couldn't create your OOTD",
                style: TextStyle(color: Colors.grey[400]),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _fetchDailyOutfits,
                icon: const Icon(Icons.refresh),
                label: const Text("Retry"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLime,
                  foregroundColor: Colors.black,
                ),
              ),
            ],
          ),
        );
      case DailyOutfitStatus.ready:
        return _recommendations.isEmpty
            ? Center(
                child: Text(
                  "No outfit available",
                  style: TextStyle(color: Colors.grey[400]),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Weather header
                  if (_weather != null) _buildWeatherHeader(),
                  // Single Outfit of the Day card
                  if (_recommendations.isNotEmpty)
                    _buildOutfitOfTheDayCard(_recommendations.first),
                ],
              );
    }
  }

  Widget _buildWeatherHeader() {
    final temp = _weather!['temp'];
    final condition = _weather!['condition'] as String;
    final description = _weather!['description'] as String;
    final city = _weather!['city'] as String;
    
    IconData weatherIcon;
    switch (condition) {
      case 'sunny':
        weatherIcon = Icons.wb_sunny;
        break;
      case 'partly_cloudy':
        weatherIcon = Icons.cloud;
        break;
      case 'cloudy':
        weatherIcon = Icons.cloud_queue;
        break;
      case 'rainy':
        weatherIcon = Icons.umbrella;
        break;
      default:
        weatherIcon = Icons.wb_sunny_outlined;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryLime.withOpacity(0.15),
            AppColors.surfaceDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryLime.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryLime.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(weatherIcon, color: AppColors.primaryLime, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      "$temp°C",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      city,
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                Text(
                  description,
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutfitOfTheDayCard(Map<String, dynamic> outfit) {
    final items = outfit['items'] as List;
    final title = outfit['title'] ?? "Outfit of the Day";
    final description = outfit['description'] ?? "";

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primaryLime.withOpacity(0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryLime.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // OOTD Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryLime,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome, size: 14, color: Colors.black),
                SizedBox(width: 4),
                Text(
                  "OUTFIT OF THE DAY",
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Title
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(color: Colors.grey[400], fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 20),
          // Items
          SizedBox(
            height: 130,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return Container(
                  width: 110,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.white,
                    border: Border.all(color: AppColors.primaryLime, width: 2),
                    image: item['image_url'] != null
                        ? DecorationImage(
                            image: NetworkImage(item['image_url']),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          // Try On Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _onTryOn(items),
              icon: const Icon(Icons.checkroom),
              label: const Text("Try On This Look"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryLime,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtherRecommendations() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryLime),
      );
    }

    if (_recommendations.isEmpty) {
      return Center(
        child: Text(
          "No recommendations found. Try adding more clothes!",
          style: TextStyle(color: Colors.grey[400]),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _recommendations.length,
      itemBuilder: (context, index) {
        return _buildOutfitCard(_recommendations[index], index: index);
      },
    );
  }

  Widget _buildOutfitCard(Map<String, dynamic> outfit, {int index = 0}) {
    final items = outfit['items'] as List;
    final title = outfit['title'] ?? "Outfit Idea";
    final description = outfit['description'] ?? "";

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primaryLime.withOpacity(0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryLime.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Occasion Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryLime,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome, size: 14, color: Colors.black),
                const SizedBox(width: 4),
                Text(
                  "${_currentOccasion.toUpperCase()} #${index + 1}",
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Title
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(color: Colors.grey[400], fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 20),
          // Items - same size as OOTD
          SizedBox(
            height: 130,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              itemBuilder: (context, idx) {
                final item = items[idx];
                return Container(
                  width: 110,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.white,
                    border: Border.all(color: AppColors.primaryLime, width: 2),
                    image: item['image_url'] != null
                        ? DecorationImage(
                            image: NetworkImage(item['image_url']),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          // Try On Button - same style as OOTD
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _onTryOn(items),
              icon: const Icon(Icons.checkroom),
              label: const Text("Try On This Look"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryLime,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
