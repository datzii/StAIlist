import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';
import '../../services/wardrobe_api.dart';
import '../../config/config.dart';
import '../../config/constants.dart';
import '../../services/local_storage_wardrobe.dart';
import '../../services/local_auth_storage.dart';

class ReviewItemScreen extends StatefulWidget {
  final Map<String, dynamic> clothingItem;
  final Uint8List? localImageBytes; // To show the image immediately without network lag

  const ReviewItemScreen({
    super.key, 
    required this.clothingItem,
    this.localImageBytes,
  });

  @override
  State<ReviewItemScreen> createState() => _ReviewItemScreenState();
}

class _ReviewItemScreenState extends State<ReviewItemScreen> {
  late String _selectedCategory;
  late String _selectedColor;
  late String _selectedSeason;
  late String _selectedMaterial;


  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.clothingItem['type'] ?? clothingCategories.first;
    _selectedColor = widget.clothingItem['color'] ?? clothingColors.first;
    _selectedSeason = widget.clothingItem['season'] ?? clothingSeasons.first;
    _selectedMaterial = widget.clothingItem['material'] ?? clothingMaterials.first;
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _onSavePressed() async {
    setState(() => _isSaving = true);

    try {
      final updatedItem = await WardrobeApi.updateClothingItem(
        userId: await LocalAuthStorage.getUserId() as String,
        clothingItemId: widget.clothingItem['id'],
        type: _selectedCategory,
        color: _selectedColor,
        season: _selectedSeason,
        material: _selectedMaterial,
      );

      final wardrobe = await LocalWardrobeStorage.loadWardrobe() ?? [];

      final index = wardrobe.indexWhere(
        (item) => item['id'] == updatedItem['id'],
      );

      if (index != -1) {
        wardrobe[index] = updatedItem;
        await LocalWardrobeStorage.saveWardrobe(wardrobe);
      }

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      debugPrint("Update item error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Failed to update clothing item"),
            duration: const Duration(seconds: 2),
            backgroundColor: Colors.red[900],
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The backend returns an 'image_url' (which is a Supabase path).
    final String? imageUrl = widget.clothingItem['image_url'];

    return Scaffold(
      backgroundColor: const Color(0xFFFDFBF9),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context), color: Colors.brown,),
                   const Text("Review Item", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                   const SizedBox(width: 48), // Balance
                ],
              ),
            ),
            
            // Image Preview (The Processed One)
            Expanded(
              flex: 4,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: _buildPreviewImage(imageUrl),
                ),
              ),
            ),

            // Metadata Form
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))]
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.brown)),
                      const SizedBox(height: 20),
                      
                      _buildDropdown(
                        label: "Category",
                        value: _selectedCategory,
                        options: clothingCategories,
                        onChanged: (v) => setState(() => _selectedCategory = v),
                      ),
                      const SizedBox(height: 16),

                      _buildDropdown(
                        label: "Color",
                        value: _selectedColor,
                        options: clothingColors,
                        onChanged: (v) => setState(() => _selectedColor = v),
                      ),
                      const SizedBox(height: 16),

                      _buildDropdown(
                        label: "Season",
                        value: _selectedSeason,
                        options: clothingSeasons,
                        onChanged: (v) => setState(() => _selectedSeason = v),
                      ),
                      const SizedBox(height: 16),

                      _buildDropdown(
                        label: "Material",
                        value: _selectedMaterial,
                        options: clothingMaterials,
                        onChanged: (v) => setState(() => _selectedMaterial = v),
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _onSavePressed,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFA67B5B),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          child: _isSaving
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text(
                                  "Run Update & Save",
                                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewImage(String? imageUrl) {
    // 1️⃣ Show local image immediately (best UX)
    if (widget.localImageBytes != null) {
      return Image.memory(
        widget.localImageBytes!,
        fit: BoxFit.contain,
      );
    }

    // 2️⃣ Cached network image
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.contain,
        placeholder: (context, url) => const Center(
          child: CircularProgressIndicator(),
        ),
        errorWidget: (context, url, error) => const Icon(
          Icons.broken_image,
          size: 48,
          color: Colors.grey,
        ),
      );
    }

    // 3️⃣ Absolute fallback
    return const Icon(
      Icons.image_not_supported,
      size: 48,
      color: Colors.grey,
    );
  }


  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      icon: const Icon(
        Icons.keyboard_arrow_down,
        color: Colors.brown,
      ),
      dropdownColor: const Color(0xFFF5EFE9),
      items: options.map((option) {
        return DropdownMenuItem(
          value: option,
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: colorForCategory(option),
                  shape: BoxShape.circle,
                ),
              ),
              Text(
                option,
                style: const TextStyle(color: Colors.brown),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: (val) {
        if (val != null) onChanged(val);
      },
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }
}
