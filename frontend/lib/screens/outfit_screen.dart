import 'package:flutter/material.dart';

import '../services/wardrobe_api.dart';
import '../config/config.dart';
import '../services/local_auth_storage.dart';
import 'try_on/processing_screen_try_on.dart';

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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchRecommendations(); // Load daily inspiration by default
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
            selectedItemIds: items.map((e) => e['id'] as String).toList(),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50], // Light background
      appBar: AppBar(
        title: const Text("Outfits", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.black,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primaryLime,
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
          const Center(child: Text("Coming Soon: Trip Planner")),
        ],
      ),
    );
  }

  Widget _buildInspirationTab() {
    return Column(
      children: [
        // Occasion Search Bar
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("What's the occasion?", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _occasionController,
                      decoration: InputDecoration(
                        hintText: "e.g., Dinner date, Job interview...",
                        filled: true,
                        fillColor: Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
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
                      backgroundColor: Colors.black,
                      foregroundColor: AppColors.primaryLime,
                    ),
                  )
                ],
              ),
              const SizedBox(height: 12),
              // Chips for quick selection
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildChip("Daily", isSelected: _currentOccasion == "daily inspiration"),
                    _buildChip("Work"),
                    _buildChip("Party"),
                    _buildChip("Date Night"),
                    _buildChip("Gym"),
                  ],
                ),
              )
            ],
          ),
        ),
        
        // Recommendations List
        Expanded(
          child: _isLoading 
              ? const Center(child: CircularProgressIndicator()) 
              : _recommendations.isEmpty 
                  ? const Center(child: Text("No recommendations found. Try adding more clothes!"))
                  : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _recommendations.length,
            itemBuilder: (context, index) {
              final outfit = _recommendations[index];
              return _buildOutfitCard(outfit);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildChip(String label, {bool isSelected = false}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ActionChip(
        label: Text(label),
        backgroundColor: isSelected ? Colors.black : Colors.white,
        labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
        side: BorderSide(color: Colors.grey[300]!),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onPressed: () {
          if (label == "Daily") {
            _fetchRecommendations("daily inspiration");
          } else {
            _fetchRecommendations(label);
            _occasionController.text = label;
          }
        },
      ),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(description, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                  ],
                ),
              ),
              IconButton(icon: const Icon(Icons.bookmark_border), onPressed: () {}),
            ],
          ),
          const SizedBox(height: 16),
          
          // Items Grid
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
                    color: Colors.grey[100],
                    image: item['image_url'] != null ? DecorationImage(
                      image: NetworkImage(item['image_url']),
                      fit: BoxFit.cover
                    ) : null,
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
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          )
        ],
      ),
    );
  }
}
