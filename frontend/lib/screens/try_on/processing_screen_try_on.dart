import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../config/config.dart' as Config;
import '../../services/wardrobe_api.dart';
import '../../services/local_auth_storage.dart';

class ProcessingScreen extends StatefulWidget {
  final List<String> selectedItems;
  final List<String> selectedItemIds;

  const ProcessingScreen({super.key, required this.selectedItems, required this.selectedItemIds});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _loading = true;
  Map<String, dynamic>? _outfit;
  final TextEditingController _titleController = TextEditingController();
  List<Map<String, dynamic>> _folders = [];
  String? _selectedFolderId;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

    _generateOutfit();
    _loadFolders();
  }

  Future<void> _loadFolders() async {
    try {
      final userId = await LocalAuthStorage.getUserId() as String;
      final folders = await WardrobeApi.fetchFolders(userId);
      if (mounted) {
        setState(() {
          _folders = folders;
        });
      }
    } catch (e) {
      debugPrint("❌ Failed to load folders: $e");
    }
  }

  Future<void> _generateOutfit() async {
    try {
      final outfit = await WardrobeApi.generateOutfit(
        userId: await LocalAuthStorage.getUserId() as String,
        selectedItems: widget.selectedItems,
        selectedItemIds: widget.selectedItemIds
      );
      if (!mounted) return;
      setState(() {
        _outfit = outfit;
        _loading = false;
      });
      
    } catch (e) {
      debugPrint("❌ Outfit generation failed: $e");
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _titleController.dispose();
    super.dispose();
  }

  void _showSaveDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        String? tempFolderId = _selectedFolderId;
        
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Config.AppColors.surfaceDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                "Save Outfit",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title input
                    const Text(
                      "Outfit Name",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _titleController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "e.g., Summer casual look",
                        hintStyle: TextStyle(color: Colors.grey[600]),
                        filled: true,
                        fillColor: Colors.black.withOpacity(0.3),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Config.AppColors.primaryLime,
                            width: 1.5,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Folder selection
                    const Text(
                      "Save to Folder (optional)",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String?>(
                          value: tempFolderId,
                          isExpanded: true,
                          dropdownColor: Config.AppColors.surfaceDark,
                          icon: const Icon(Icons.arrow_drop_down, color: Colors.white54),
                          hint: Text(
                            "No folder",
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          items: [
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text(
                                "No folder",
                                style: TextStyle(color: Colors.grey[400]),
                              ),
                            ),
                            ..._folders.map((folder) {
                              return DropdownMenuItem<String?>(
                                value: folder['id'],
                                child: Row(
                                  children: [
                                    Icon(
                                      folder['is_favorites'] == true
                                          ? Icons.star
                                          : Icons.folder,
                                      color: Config.AppColors.primaryLime,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      folder['name'],
                                      style: const TextStyle(color: Colors.white),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ],
                          onChanged: (value) {
                            setDialogState(() {
                              tempFolderId = value;
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    "Cancel",
                    style: TextStyle(color: Colors.grey[400]),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.of(dialogContext).pop(); // Close dialog first
                    
                    // Update outfit with title and folder if provided
                    final userId = await LocalAuthStorage.getUserId() as String;
                    final title = _titleController.text.trim();
                    
                    // Update the local outfit object immediately
                    if (title.isNotEmpty) {
                      _outfit!['title'] = title;
                    }
                    if (tempFolderId != null) {
                      _outfit!['folder_id'] = tempFolderId;
                    }
                    
                    // Then try to sync with backend (don't wait for it)
                    if (title.isNotEmpty || tempFolderId != null) {
                      WardrobeApi.updateOutfit(
                        userId: userId,
                        outfitId: _outfit!['id'].toString(),
                        title: title.isNotEmpty ? title : null,
                        folderId: tempFolderId,
                      ).catchError((e) {
                        debugPrint("❌ Failed to update outfit: $e");
                      });
                    }

                    if (!mounted) return;

                    // Navigate back immediately with the updated outfit
                    Navigator.of(context).pop({
                      ..._outfit!,
                      'accepted': true,
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Config.AppColors.primaryLime,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildProcessingAnimation() {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 150,
          height: 150,
          child: CircularProgressIndicator(
            valueColor: const AlwaysStoppedAnimation<Color>(Config.AppColors.primaryLime),
            strokeWidth: 2,
          ),
        ),
        RotationTransition(
          turns: _controller,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
              gradient: SweepGradient(
                colors: [Colors.transparent, Config.AppColors.primaryLime.withOpacity(0.5), Colors.transparent],
              ),
            ),
          ),
        ),
        const Icon(Icons.auto_awesome, color: Colors.white, size: 40),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.3,
              child: CachedNetworkImage(
                imageUrl:
                    "https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?q=80&w=1000",
                fit: BoxFit.cover,
                fadeInDuration: Duration.zero,
                fadeOutDuration: Duration.zero,
              ),
            ),
          ),
          Center(
            child: _loading
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildProcessingAnimation(),
                      const SizedBox(height: 40),
                      const Text(
                        "Processing your outfit...",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CachedNetworkImage(
                        imageUrl: _outfit!['image_url'],
                        height: 400,
                        fit: BoxFit.contain,
                        placeholder: (context, url) => const SizedBox(
                          height: 400,
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Config.AppColors.primaryLime,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => const Icon(
                          Icons.broken_image,
                          color: Colors.white54,
                          size: 64,
                        ),
                        fadeInDuration: Duration.zero,
                        fadeOutDuration: Duration.zero,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        "Occasion: ${_outfit!['occasion']}",
                        style: const TextStyle(color: Colors.white),
                      ),
                      Text(
                        "Weather: ${_outfit!['weather_context']}",
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.pop(context, {
                              ..._outfit!,
                              'accepted': false,
                            }),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white54),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text("Decline"),
                          ),
                          const SizedBox(width: 16),
                          ElevatedButton(
                            onPressed: () => _showSaveDialog(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Config.AppColors.primaryLime,
                              foregroundColor: Colors.black,
                            ),
                            child: const Text("Save Outfit"),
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
}