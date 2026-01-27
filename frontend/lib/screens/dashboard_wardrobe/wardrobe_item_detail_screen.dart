import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';

class WardrobeItemDetailScreen extends StatelessWidget {
  final Map<String, dynamic> item;
  final Future<void> Function() onDelete;

  const WardrobeItemDetailScreen({super.key, required this.item, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withOpacity(0.9),
      body: Stack(
        children: [
          Center(
            child: Hero(
              tag: item['id'] ?? item['image_url'],
              child: Image.network(
                item['image_url'],
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            top: 40,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Positioned(
            top: 40,
            right: 20,
            child: IconButton(
              icon: const Icon(Icons.delete, color: Colors.redAccent, size: 30),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text("Delete Clothing Item"),
                    content: const Text("Are you sure you want to delete this clothing item?"),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false), // Cancel
                        child: const Text("Cancel"),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true), // Confirm
                        child: const Text(
                          "Delete",
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  // User confirmed deletion
                  await onDelete();
                  Navigator.pop(context, true); // Close detail screen
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
