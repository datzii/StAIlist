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
  
  /// Polls backend for daily outfits until ready or failed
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

          await LocalWardrobeStorage.saveDailyOutfits(outfits);

          setState(() {
            _recommendations = outfits;
            _status = DailyOutfitStatus.ready;
          });
          break;
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = DailyOutfitStatus.failed);
      }
    }
  }


  Future<void> _fetchRecommendations([String occasion = "daily inspiration"]) async {
    setState(() {
      _isLoading = true;
      _currentOccasion = occasion;
    });

    try {
      // Replace with actual user ID from auth context
      final userId = await LocalAuthStorage.getUserId();
      if (userId == null) {
        throw Exception("User not logged in");
      }
      final result = await WardrobeApi.recommendOutfits(userId: userId, occasion: occasion);
      
      if (mounted) {
        setState(() {
          _recommendations = result['recommendations'];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          // Show error
           ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error fetching recommendations: $e")),
          );
        });
      }
    }
  }

  void _onTryOn(List<dynamic> items) {
     // Navigate to processing screen directly for now
     // In a real flow, checking items would happen here
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProcessingScreen(
            selectedItems: items.map((e) => e['image_url'] as String).toList(),
            selectedItemIds: items.map((e) => e['clothing_item_id'] as String).toList(),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: const Text("Outfits", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.surfaceDark,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryLime,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primaryLime,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: "Inspiration"),
            Tab(text: "Plan Trip"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildInspirationTab(),
          const PlanTripTab(),
        ],
      ),
    );
  }

    Widget _buildInspirationTab() {
    return Column(
      children: [
        _buildSearchAndChips(),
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
                _buildChip("Daily",
                    isSelected: _currentOccasion == "daily inspiration"),
                _buildChip("Work"),
                _buildChip("Party"),
                _buildChip("Date Night"),
                _buildChip("Gym"),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildChip(String label, {bool isSelected = false}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ActionChip(
        label: Text(label),
        backgroundColor:
            isSelected ? AppColors.primaryLime : AppColors.inputDark,
        labelStyle: TextStyle(color: isSelected ? Colors.black : Colors.white),
        side: BorderSide(
            color: isSelected ? AppColors.primaryLime : Colors.transparent),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onPressed: () {
          if (label == "Daily") {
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
                "Your daily outfits are being styled ✨",
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        );
      case DailyOutfitStatus.failed:
        return Center(
          child: ElevatedButton(
            onPressed: _fetchDailyOutfits,
            child: const Text("Retry"),
          ),
        );
      case DailyOutfitStatus.ready:
        return _recommendations.isEmpty
            ? Center(
                child: Text(
                  "No outfits available",
                  style: TextStyle(color: Colors.grey[400]),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _recommendations.length,
                itemBuilder: (context, index) {
                  return _buildOutfitCard(_recommendations[index]);
                },
              );
    }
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
        return _buildOutfitCard(_recommendations[index]);
      },
    );
  }

  Widget _buildOutfitCard(Map<String, dynamic> outfit) {
    final items = outfit['items'] as List;
    final title = outfit['title'] ?? "Outfit Idea";
    final description = outfit['description'] ?? "";

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                    const SizedBox(height: 4),
                    Text(description,
                        style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                  ],
                ),
              ),
              IconButton(
                  icon: Icon(Icons.bookmark_border, color: Colors.grey[400]),
                  onPressed: () {}),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return Container(
                  width: 100,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: AppColors.inputDark,
                    border: Border.all(
                        color: AppColors.primaryLime.withOpacity(0.3)),
                    image: item['image_url'] != null
                        ? DecorationImage(
                            image: NetworkImage(item['image_url']),
                            fit: BoxFit.cover)
                        : null,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _onTryOn(items),
              icon: const Icon(Icons.checkroom),
              label: const Text("Try On"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryLime,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          )
        ],
      ),
    );
  }
}
