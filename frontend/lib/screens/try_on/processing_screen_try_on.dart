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

class _ProcessingScreenState extends State<ProcessingScreen> with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;
  
  bool _loading = true;
  bool _hasError = false;
  String _errorMessage = 'Failed to generate outfit. Please try again.';
  Map<String, dynamic>? _outfit;
  final TextEditingController _titleController = TextEditingController();
  List<Map<String, dynamic>> _folders = [];
  String? _selectedFolderId;

  @override
  void initState() {
    super.initState();
    
    // Spinning animation for loading
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    // Fade in animation for result
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );

    // Scale animation for result
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeOutBack,
    );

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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to load folder'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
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
        _hasError = false;
      });
      
      // Trigger animations
      _fadeController.forward();
      _scaleController.forward();
      
    } catch (e) {
      debugPrint("❌ Outfit generation failed: $e");
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasError = true; // Set error state
        // Customize error message based on exception
        if (e.toString().contains('Failed to fetch')) {
          _errorMessage = 'Unable to connect to server. Please check your connection.';
        } else if (e.toString().contains('500')) {
          _errorMessage = 'Server error. Please try again later.';
        } else {
          _errorMessage = 'Failed to generate outfit. Please try again.';
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _fadeController.dispose();
    _scaleController.dispose();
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
                    Navigator.of(dialogContext).pop();
                    try{                    
                      final userId = await LocalAuthStorage.getUserId() as String;
                      final title = _titleController.text.trim();
                      
                      if (title.isNotEmpty) {
                        _outfit!['title'] = title;
                      }
                      if (tempFolderId != null) {
                        _outfit!['folder_id'] = tempFolderId;
                      }

                      Navigator.of(dialogContext).pop();
                      
                      if (title.isNotEmpty || tempFolderId != null) {
                        await WardrobeApi.updateOutfit(
                          userId: userId,
                          outfitId: _outfit!['id'].toString(),
                          title: title.isNotEmpty ? title : null,
                          folderId: tempFolderId,
                        );
                      }

                      if (!mounted) return;

                      Navigator.of(context).pop({
                        ..._outfit!,
                        'accepted': true,
                      });
                    } catch (e) {
                      debugPrint("❌ Failed to update outfit: $e");
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Failed to save outfit'),
                            duration: Duration(seconds: 2),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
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
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            // Outer rotating ring
            SizedBox(
              width: 200,
              height: 200,
              child: RotationTransition(
                turns: _controller,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      colors: [
                        Colors.transparent,
                        Config.AppColors.primaryLime.withOpacity(0.3),
                        Config.AppColors.primaryLime.withOpacity(0.6),
                        Config.AppColors.primaryLime,
                        Config.AppColors.primaryLime.withOpacity(0.6),
                        Config.AppColors.primaryLime.withOpacity(0.3),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Middle static ring
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                  width: 2,
                ),
              ),
            ),
            // Inner content
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Config.AppColors.primaryLime.withOpacity(0.15),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Config.AppColors.primaryLime,
                size: 50,
              ),
            ),
          ],
        ),
        const SizedBox(height: 40),
        const Text(
          "Creating your perfect look",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          "AI is mixing and matching...",
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 14,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildOutfitResult() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 40),
              
              // Success indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Config.AppColors.primaryLime.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Config.AppColors.primaryLime.withOpacity(0.5),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.check_circle,
                      color: Config.AppColors.primaryLime,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Text(
                      "OUTFIT READY",
                      style: TextStyle(
                        color: Config.AppColors.primaryLime,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Main outfit image
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.85,
                    maxHeight: MediaQuery.of(context).size.height * 0.50,
                  ),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Config.AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Config.AppColors.primaryLime,
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Config.AppColors.primaryLime.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: CachedNetworkImage(
                      imageUrl: _outfit!['image_url'],
                      fit: BoxFit.contain,
                      fadeInDuration: Duration.zero,
                      fadeOutDuration: Duration.zero,
                      placeholder: (context, url) => Container(
                        color: Colors.black.withOpacity(0.1),
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Config.AppColors.primaryLime,
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.black.withOpacity(0.2),
                        child: const Icon(
                          Icons.broken_image,
                          color: Colors.white54,
                          size: 64,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Outfit details
              Container(
                width: MediaQuery.of(context).size.width * 0.85,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Config.AppColors.surfaceDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: Column(
                  children: [
                    _buildDetailRow(
                      Icons.event,
                      "Occasion",
                      _outfit!['occasion'] ?? 'Casual',
                    ),
                    const SizedBox(height: 12),
                    _buildDetailRow(
                      Icons.wb_sunny,
                      "Weather",
                      _outfit!['weather_context'] ?? 'Any',
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Decline button
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, {
                          ..._outfit!,
                          'accepted': false,
                        }),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.white.withOpacity(0.3), width: 1.5),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.close, size: 20),
                            SizedBox(width: 8),
                            Text(
                              "Decline",
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Save button
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _showSaveDialog,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Config.AppColors.primaryLime,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.favorite, size: 20),
                            SizedBox(width: 8),
                            Text(
                              "Save Outfit",
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // AI attribution
              Text(
                "✨ Generated with AI Stylist",
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                  letterSpacing: 0.5,
                ),
              ),
              
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Config.AppColors.primaryLime.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: Config.AppColors.primaryLime,
            size: 18,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Config.AppColors.backgroundDark,
      body: SafeArea(
        child: _loading
            ? Center(child: _buildProcessingAnimation())
            : _hasError
              ? _buildErrorState()
              : _buildOutfitResult(),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Error icon
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                size: 80,
                color: Colors.red[300],
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Error title
            const Text(
              "Generation Failed",
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Error message
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 16,
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Go back button
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text("Go Back"),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withOpacity(0.3)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(width: 16),
                
                // Retry button
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _loading = true;
                        _hasError = false;
                      });
                      _generateOutfit();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text("Retry"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Config.AppColors.primaryLime,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

