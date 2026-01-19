import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../widgets/glass_button.dart';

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
  late TextEditingController _typeController;
  late TextEditingController _colorController;
  late TextEditingController _seasonController;

  @override
  void initState() {
    super.initState();
    _typeController = TextEditingController(text: widget.clothingItem['type']);
    _colorController = TextEditingController(text: widget.clothingItem['color']);
    _seasonController = TextEditingController(text: widget.clothingItem['season']);
  }

  @override
  Widget build(BuildContext context) {
    // The backend returns an 'image_url' (which is a Supabase path).
    // If we have local bytes, show those (pre-processed status), or use the URL.
    // Note: The backend processed image (transparent bg) is at 'image_url'.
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
                   IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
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
                  child: imageUrl != null 
                    ? Image.network(imageUrl, fit: BoxFit.contain)
                    : (widget.localImageBytes != null 
                        ? Image.memory(widget.localImageBytes!, fit: BoxFit.contain) 
                        : const Icon(Icons.image_not_supported)),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.brown)),
                    const SizedBox(height: 20),
                    
                    _buildTextField("Category", _typeController),
                    const SizedBox(height: 16),
                    _buildTextField("Color", _colorController),
                    const SizedBox(height: 16),
                    _buildTextField("Season", _seasonController),
                    
                    const Spacer(),
                    
                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () {
                          // TODO: If fields changed, call update API (not implemented yet).
                          // For now, simply close and go to Wardrobe since it's already "saved" by the initial call.
                          Navigator.pop(context); // Close Review
                          Navigator.pop(context); // Close Add Screen (returns to Wardrobe)
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFA67B5B),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: const Text("Run Update & Save", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }
}
