import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../config/config.dart';
import '../../services/wardrobe_api.dart';
import 'processing_screen_try_on.dart';
import '../../services/local_storage_wardrobe.dart';
import '../../services/local_auth_storage.dart';

class TryOnScreen extends StatefulWidget {
  const TryOnScreen({super.key});

  @override
  State<TryOnScreen> createState() => _TryOnScreenState();
}

class _TryOnScreenState extends State<TryOnScreen> {
  bool _isOutfitMode = true;

  final PageController _jacketController = PageController();
  final PageController _topController = PageController();
  final PageController _bottomController = PageController();
  final PageController _dressController = PageController();
  final PageController _shoesController = PageController();
  final PageController _accessoriesController = PageController();

  int _selectedJacket = 0;
  int _selectedTop = 0;
  int _selectedBottom = 0;
  int _selectedDress = 0;
  int _selectedShoes = 0;
  int _selectedAccessory = 0;

  List<Map<String, dynamic>> _wardrobe = [];
  List<Map<String, dynamic>> _savedOutfits = [];
  List<Map<String, dynamic>> _folders = [];

  @override
  void initState() {
    super.initState();
    _loadWardrobe();
    _loadFolders();
  }

  Future<void> _loadWardrobe() async {
    final data = await LocalWardrobeStorage.loadWardrobe();
    if (data != null) {
      setState(() {
        _wardrobe = data;
      });
    }
    final data_outfits = await LocalWardrobeStorage.loadOutfits();
    if (data_outfits != null) {
      setState(() {
        _savedOutfits = data_outfits;
      });
    }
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to fetch folders'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _createFolder(String name) async {
    try {
      final userId = await LocalAuthStorage.getUserId() as String;
      final folder = await WardrobeApi.createFolder(userId: userId, name: name);
      setState(() {
        _folders.add(folder);
      });
    } catch (e) {
      debugPrint("❌ Failed to create folder: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to create folder'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _deleteFolder(String folderId) async {
    try {
      final userId = await LocalAuthStorage.getUserId() as String;
      await WardrobeApi.deleteFolder(userId: userId, folderId: folderId);
      setState(() {
        _folders.removeWhere((f) => f['id'] == folderId);
        // Clear folder_id from outfits in that folder
        for (var outfit in _savedOutfits) {
          if (outfit['folder_id'] == folderId) {
            outfit['folder_id'] = null;
          }
        }
      });
      await LocalWardrobeStorage.saveOutfits(_savedOutfits);
    } catch (e) {
      debugPrint("❌ Failed to delete folder: $e");
      if (mounted){
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete folder'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _moveOutfitToFolder(Map<String, dynamic> outfit, String? folderId) async {
    try {
      final userId = await LocalAuthStorage.getUserId() as String;
      await WardrobeApi.updateOutfit(
        userId: userId,
        outfitId: outfit['id'],
        folderId: folderId ?? "",
      );
      setState(() {
        outfit['folder_id'] = folderId;
      });
      await LocalWardrobeStorage.saveOutfits(_savedOutfits);
    } catch (e) {
      debugPrint("❌ Failed to move outfit: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to move outfit'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> _filterByTypes(List<String> types) {
    return _wardrobe
        .where((item) =>
            types.contains(item['type']) && 
            item['image_url'] != null && 
            item['image_url'].toString().isNotEmpty)
        .toList();
  }

  Future<void> _deleteOutfit(Map<String, dynamic> outfit) async {
    final String outfitId = outfit['id'];
    final String userId = await LocalAuthStorage.getUserId() as String;

    try {
      await WardrobeApi.deleteOutfit(
        userId: userId,
        outfitId: outfitId,
      );

      setState(() {
        _savedOutfits.removeWhere((o) => o['id'] == outfitId);
      });

      await LocalWardrobeStorage.saveOutfits(_savedOutfits);
    } catch (e) {
      debugPrint("❌ Error deleting outfit: $e");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete outfit'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _openOutfitPreview(
    Map<String, dynamic> outfit, {
    VoidCallback? onDeleted,
    }) {
    final List<String> images = [];

    if (outfit['images'] is List) {
      images.addAll(List<String>.from(outfit['images']));
    } else if (outfit['image_url'] is String) {
      images.add(outfit['image_url']);
    }

    if (images.isEmpty) return;

    final title = outfit['title'] ?? outfit['occasion'] ?? 'Outfit';
    final occasion = outfit['occasion'] ?? '';
    final weather = outfit['weather_context'] ?? '';
    
    // Get clothing items that compose this outfit
    final List<String> clothingItemIds = [];
    if (outfit['clothing_items'] is List) {
      clothingItemIds.addAll(List<String>.from(outfit['clothing_items']));
    }
    
    // Find the actual clothing items from wardrobe
    final List<Map<String, dynamic>> outfitGarments = _wardrobe
        .where((item) => clothingItemIds.contains(item['id']))
        .toList();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
        return Dialog.fullscreen(
          backgroundColor: AppColors.backgroundDark,
          child: Stack(
            children: [
              Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 60), // Space for top buttons
                          // Title
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceDark,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.primaryLime.withOpacity(0.5)),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (occasion.isNotEmpty || weather.isNotEmpty)
                                  Text(
                                    [occasion, weather].where((s) => s.isNotEmpty).join(' • '),
                                    style: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          // Outfit Image
                          Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.85,
                              maxHeight: MediaQuery.of(context).size.height * 0.50,
                  ),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.primaryLime,
                      width: 2.5,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: CachedNetworkImage(
                      imageUrl: images.first,
                      fit: BoxFit.contain,
                      fadeInDuration: Duration.zero,
                      fadeOutDuration: Duration.zero,
                      placeholder: (_, __) => const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryLime,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const Icon(
                        Icons.broken_image,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                ),
                          
                          // Garments section
                          if (outfitGarments.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Container(
                              width: MediaQuery.of(context).size.width * 0.85,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceDark,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withOpacity(0.1)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.checkroom, color: AppColors.primaryLime, size: 18),
                                      const SizedBox(width: 8),
                                      Text(
                                        "GARMENTS (${outfitGarments.length})",
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    height: 80,
                                    child: ListView.builder(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: outfitGarments.length,
                                      itemBuilder: (context, index) {
                                        final garment = outfitGarments[index];
                                        final garmentType = garment['type'] ?? '';
                                        
                                        return Container(
                                          width: 70,
                                          margin: const EdgeInsets.only(right: 10),
                                          child: Column(
                                            children: [
                                              Container(
                                                width: 56,
                                                height: 56,
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius: BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: AppColors.primaryLime.withOpacity(0.5),
                                                    width: 1.5,
                                                  ),
                                                ),
                                                child: ClipRRect(
                                                  borderRadius: BorderRadius.circular(10),
                                                  child: garment['image_url'] != null
                                                      ? CachedNetworkImage(
                                                          imageUrl: garment['image_url'],
                                                          fit: BoxFit.contain,
                                                          memCacheWidth: 128,
                                                          memCacheHeight: 128,
                                                          fadeInDuration: Duration.zero,
                                                          fadeOutDuration: Duration.zero,
                                                          placeholder: (_, __) => Container(
                                                            color: Colors.grey[200],
                                                            child: const Center(
                                                              child: SizedBox(
                                                                width: 16,
                                                                height: 16,
                                                                child: CircularProgressIndicator(strokeWidth: 1),
                                                              ),
                                                            ),
                                                          ),
                                                          errorWidget: (_, __, ___) => const Icon(
                                                            Icons.checkroom,
                                                            color: Colors.grey,
                                                            size: 24,
                                                          ),
                                                        )
                                                      : const Icon(
                                                          Icons.checkroom,
                                                          color: Colors.grey,
                                                          size: 24,
                                                        ),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                garmentType.isNotEmpty 
                                                    ? garmentType[0].toUpperCase() + garmentType.substring(1)
                                                    : '',
                                                style: TextStyle(
                                                  color: Colors.grey[400],
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                  // Close button
              Positioned(
                top: 40,
                left: 20,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 28),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
                  // Favorite button
                  Positioned(
                    top: 40,
                    right: 70,
                    child: IconButton(
                      icon: Icon(
                        outfit['is_favorite'] == true ? Icons.star : Icons.star_border,
                        color: outfit['is_favorite'] == true ? Colors.amber : Colors.white,
                        size: 26,
                      ),
                      onPressed: () {
                        _toggleFavorite(outfit);
                        setDialogState(() {});
                      },
                    ),
                  ),
                  // Delete button
              Positioned(
                top: 40,
                right: 20,
                child: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red, size: 26),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        backgroundColor: AppColors.surfaceDark,
                        title: const Text("Delete outfit", style: TextStyle(color: Colors.white)),
                        content: const Text("Are you sure you want to delete this outfit?", style: TextStyle(color: Colors.white70)),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text("Cancel", style: TextStyle(color: Colors.grey[400])),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                                child: const Text("Delete", style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await _deleteOutfit(outfit);
                      onDeleted?.call();
                      if (mounted) Navigator.pop(context);
                    }
                  },
                ),
              ),
            ],
          ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final jackets = [emptyItem('jacket'), ..._filterByTypes(["jacket", "coat"])];
    final tops = [emptyItem('top'), ..._filterByTypes(["shirt", "t-shirt", "hoodie", "sweater"])];
    final bottoms = [emptyItem('bottom'), ..._filterByTypes(["pants", "jeans", "shorts", "skirt"])];
    final dresses = [emptyItem('dress'), ..._filterByTypes(["dress"])];
    final shoes = [emptyItem('shoes'), ..._filterByTypes(["shoes", "boots", "sandals"])];
    final accessories = [emptyItem('accessory'), ..._filterByTypes(["accessory", "hat", "scarf", "gloves", "socks", "belt", "bag"])];

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              const SizedBox(height: 24),
              _buildToggle(),
              const SizedBox(height: 24),
              _buildMiniPreview(jackets, tops, bottoms, dresses, shoes, accessories),
              const SizedBox(height: 24),

              // Categories Section
              Text(
                "SELECT ITEMS",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 16),

              _buildCategoryRow("JACKETS", jackets, _jacketController, _selectedJacket, (i) => setState(() => _selectedJacket = i)),
              if (!_isOutfitMode) ...[
                _buildCategoryRow("DRESSES", dresses, _dressController, _selectedDress, (i) => setState(() => _selectedDress = i), height: 200),
              ] else ...[
                _buildCategoryRow("TOPS", tops, _topController, _selectedTop, (i) => setState(() => _selectedTop = i)),
                _buildCategoryRow("BOTTOMS", bottoms, _bottomController, _selectedBottom, (i) => setState(() => _selectedBottom = i)),
              ],
              _buildCategoryRow("SHOES", shoes, _shoesController, _selectedShoes, (i) => setState(() => _selectedShoes = i)),
              _buildCategoryRow("ACCESSORIES", accessories, _accessoriesController, _selectedAccessory, (i) => setState(() => _selectedAccessory = i)),

              const SizedBox(height: 30),
              _buildTryOnButton(jackets, tops, bottoms, dresses, shoes, accessories),
              const SizedBox(height: 10),
              Center(child: Text("✨ Generated with AI Stylist", style: TextStyle(fontSize: 10, color: Colors.grey[600]))),
              const SizedBox(height: 40),
              _buildSavedSection(),
              const SizedBox(height: 40),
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
          "Virtual Try-On",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primaryLime),
        ),
        Text(
          "Mix & Match Your Wardrobe",
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildToggle() {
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
              onTap: () => setState(() => _isOutfitMode = true),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _isOutfitMode ? AppColors.primaryLime : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  "OUTFIT",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _isOutfitMode ? Colors.black : Colors.grey[400],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _isOutfitMode = false),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: !_isOutfitMode ? AppColors.primaryLime : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  "DRESSES",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: !_isOutfitMode ? Colors.black : Colors.grey[400],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniPreview(
    List<Map<String, dynamic>> jackets,
    List<Map<String, dynamic>> tops,
    List<Map<String, dynamic>> bottoms,
    List<Map<String, dynamic>> dresses,
    List<Map<String, dynamic>> shoes,
    List<Map<String, dynamic>> accessories
  ) {
    List<String> selectedImages = [];
    if (jackets.isNotEmpty && jackets[_selectedJacket]['isEmpty'] != true) selectedImages.add(jackets[_selectedJacket]['image_url']);
    if (_isOutfitMode) {
      if (tops.isNotEmpty && tops[_selectedTop]['isEmpty'] != true) selectedImages.add(tops[_selectedTop]['image_url']);
      if (bottoms.isNotEmpty && bottoms[_selectedBottom]['isEmpty'] != true) selectedImages.add(bottoms[_selectedBottom]['image_url']);
    } else {
      if (dresses.isNotEmpty && dresses[_selectedDress]['isEmpty'] != true) selectedImages.add(dresses[_selectedDress]['image_url']);
    }
    if (shoes.isNotEmpty && shoes[_selectedShoes]['isEmpty'] != true) selectedImages.add(shoes[_selectedShoes]['image_url']);
    if (accessories.isNotEmpty && accessories[_selectedAccessory]['isEmpty'] != true) selectedImages.add(accessories[_selectedAccessory]['image_url']);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "CURRENT SELECTION",
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: selectedImages.length,
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  width: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primaryLime, width: 2),
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CachedNetworkImage(
                      imageUrl: selectedImages[index],
                      fit: BoxFit.contain,
                      memCacheWidth: 256,
                      memCacheHeight: 256,
                      placeholder: (_, __) => const Center(
                        child: CircularProgressIndicator(strokeWidth: 1),
                      ),
                      errorWidget: (_, __, ___) => const Icon(Icons.broken_image),
                    )
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryRow(
    String title,
    List<Map<String, dynamic>> items,
    PageController controller,
    int selectedIndex,
    Function(int) onPageChanged,
    {double height = 180}
  ) {
    final bool hasItems = items.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 0, bottom: 8.0, top: 16.0),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Colors.grey[500],
              letterSpacing: 1.5,
            ),
          ),
        ),
        SizedBox(
          height: height,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: hasItems ? items.length : 1,
            itemBuilder: (context, index) {
              if (!hasItems) {
                return Container(
                  width: 140,
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceDark,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.05),
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              'No items yet',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              final item = items[index];
              final bool isEmpty = item['isEmpty'] == true;
              bool isSelected = index == selectedIndex;

              return GestureDetector(
                onTap: () => onPageChanged(index),
                child: Container(
                  width: 140,
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? AppColors.primaryLime : Colors.white.withOpacity(0.05),
                              width: isSelected ? 6 : 2,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(Icons.block, color: Colors.grey, size: 32),
                                      SizedBox(height: 6),
                                      Text(
                                        'None',
                                        style: TextStyle(color: Colors.grey, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                )
                              : CachedNetworkImage(
                                imageUrl: item['image_url'],
                                fit: BoxFit.contain,
                                memCacheWidth: 256,
                                memCacheHeight: 256,
                                placeholder: (_, __) => const Center(
                                  child: CircularProgressIndicator(strokeWidth: 1),
                                ),
                                errorWidget: (_, __, ___) => const Icon(Icons.broken_image),
                              )
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTryOnButton(
    List<Map<String, dynamic>> jackets,
    List<Map<String, dynamic>> tops,
    List<Map<String, dynamic>> bottoms,
    List<Map<String, dynamic>> dresses,
    List<Map<String, dynamic>> shoes,
    List<Map<String, dynamic>> accessories,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: () async {
          final List<String> currentSelection = [];
          final List<String> currentSelectionIds = [];

          // Collect image URLs and IDs for jackets
          if (jackets.isNotEmpty && jackets[_selectedJacket]['isEmpty'] != true) {
            currentSelection.add(jackets[_selectedJacket]['internal_image_url']);
            currentSelectionIds.add(jackets[_selectedJacket]['id']);
          }

          // Collect for outfit mode (tops + bottoms)
          if (_isOutfitMode) {
            if (tops.isNotEmpty && tops[_selectedTop]['isEmpty'] != true) {
              currentSelection.add(tops[_selectedTop]['internal_image_url']);
              currentSelectionIds.add(tops[_selectedTop]['id']);
            }
            if (bottoms.isNotEmpty && bottoms[_selectedBottom]['isEmpty'] != true) {
              currentSelection.add(bottoms[_selectedBottom]['internal_image_url']);
              currentSelectionIds.add(bottoms[_selectedBottom]['id']);
            }
          } else {
            // Collect for dress mode
            if (dresses.isNotEmpty && dresses[_selectedDress]['isEmpty'] != true) {
              currentSelection.add(dresses[_selectedDress]['internal_image_url']);
              currentSelectionIds.add(dresses[_selectedDress]['id']);
            }
          }

          // Collect shoes
          if (shoes.isNotEmpty && shoes[_selectedShoes]['isEmpty'] != true) {
            currentSelection.add(shoes[_selectedShoes]['internal_image_url']);
            currentSelectionIds.add(shoes[_selectedShoes]['id']);
          }

          // Collect accessories
          if (accessories.isNotEmpty && accessories[_selectedAccessory]['isEmpty'] != true) {
            currentSelection.add(accessories[_selectedAccessory]['internal_image_url']);
            currentSelectionIds.add(accessories[_selectedAccessory]['id']);
          }

          // Navigate to processing screen with both lists
          final Map<String, dynamic>? outfitResult = await Navigator.push<Map<String, dynamic>>(
            context,
            MaterialPageRoute(
              builder: (_) => ProcessingScreen(
                selectedItems: currentSelection,
                selectedItemIds: currentSelectionIds,
              ),
            ),
          );

          if (outfitResult != null) {
            if (outfitResult['accepted'] == true) {
              setState(() {
                _savedOutfits.add(outfitResult);
              });
              await LocalWardrobeStorage.saveOutfits(_savedOutfits);
            } else {
              await _deleteOutfit(outfitResult);
            }
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryLime,
          foregroundColor: Colors.black,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.accessibility_new),
            SizedBox(width: 8),
            Text(
              "Try On with My Avatar",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            SizedBox(width: 4),
            Icon(Icons.arrow_forward, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedSection() {
    // Get favorites
    final favoriteOutfits = _savedOutfits.where((o) => o['is_favorite'] == true).toList();
    
    // Get outfits grouped by folder
    final Map<String, List<Map<String, dynamic>>> folderOutfits = {};
    final List<Map<String, dynamic>> unfolderedOutfits = [];
    
    for (final outfit in _savedOutfits) {
      final folderId = outfit['folder_id'];
      if (folderId != null && folderId.toString().isNotEmpty) {
        folderOutfits.putIfAbsent(folderId, () => []);
        folderOutfits[folderId]!.add(outfit);
      } else {
        unfolderedOutfits.add(outfit);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with add folder button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          "SAVED OUTFITS",
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
            ),
            IconButton(
              icon: const Icon(Icons.create_new_folder, color: AppColors.primaryLime),
              onPressed: _showCreateFolderDialog,
              tooltip: "Create folder",
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (_savedOutfits.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surfaceDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: Center(
              child: Text(
                'No saved outfits yet',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ),
          )
        else
          Column(
            children: [
              // Favorites folder (always shown if there are favorites)
              if (favoriteOutfits.isNotEmpty)
                _buildFolderTile(
                  icon: Icons.star,
                  name: "Favorites",
                  count: favoriteOutfits.length,
                  isFavorites: true,
                  isSystemFolder: true,
                  onTap: () => _openFolder(
                    folderId: null,
                    folderName: "Favorites",
                    outfits: favoriteOutfits,
                    isFavorites: true,
                  ),
                ),
              
              // User-created folders (swipeable to delete)
              ..._folders.map((folder) {
                final outfits = folderOutfits[folder['id']] ?? [];
                return _buildFolderTile(
                  icon: folder['is_favorites'] == true ? Icons.star : Icons.folder,
                  name: folder['name'],
                  count: outfits.length,
                  onTap: () => _openFolder(
                    folderId: folder['id'],
                    folderName: folder['name'],
                  outfits: outfits,
                ),
                  onDelete: () => _deleteFolder(folder['id']),
                );
              }).toList(),
              
              // All outfits folder
              _buildFolderTile(
                icon: Icons.grid_view,
                name: "All Outfits",
                count: _savedOutfits.length,
                isSystemFolder: true,
                onTap: () => _openFolder(
                  folderId: null,
                  folderName: "All Outfits",
                  outfits: _savedOutfits,
                  isAllOutfits: true,
                ),
              ),
              
              // Uncategorized outfits
              if (unfolderedOutfits.isNotEmpty)
                _buildFolderTile(
                  icon: Icons.folder_open,
                  name: "Uncategorized",
                  count: unfolderedOutfits.length,
                  isSystemFolder: true,
                  onTap: () => _openFolder(
                    folderId: null,
                    folderName: "Uncategorized",
                    outfits: unfolderedOutfits,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildFolderTile({
    required IconData icon,
    required String name,
    required int count,
    required VoidCallback onTap,
    VoidCallback? onDelete,
    bool isFavorites = false,
    bool isSystemFolder = false,
  }) {
    final tile = Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFavorites 
              ? AppColors.primaryLime.withOpacity(0.3) 
              : Colors.white.withOpacity(0.05),
        ),
                  ),
                  child: Row(
                    children: [
          Icon(
            icon,
            color: isFavorites ? Colors.amber : AppColors.primaryLime,
          ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                  name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                  "$count outfits",
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
          // Delete button for user folders
          if (onDelete != null && !isSystemFolder)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
              onPressed: () => _confirmDeleteFolder(name, onDelete),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          const SizedBox(width: 8),
                      const Icon(Icons.chevron_right, color: Colors.white54),
                    ],
      ),
    );

    // Add swipe to delete for user folders
    if (onDelete != null && !isSystemFolder) {
      return Dismissible(
        key: Key('folder_$name'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) => _confirmDeleteFolderDialog(name),
        onDismissed: (_) => onDelete(),
        background: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.8),
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.centerRight,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                "Delete",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              SizedBox(width: 8),
              Icon(Icons.delete, color: Colors.white),
            ],
          ),
        ),
        child: GestureDetector(onTap: onTap, child: tile),
      );
    }

    return GestureDetector(onTap: onTap, child: tile);
  }

  void _confirmDeleteFolder(String folderName, VoidCallback onConfirm) async {
    final confirmed = await _confirmDeleteFolderDialog(folderName);
    if (confirmed == true) {
      onConfirm();
    }
  }

  Future<bool?> _confirmDeleteFolderDialog(String folderName) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Delete Folder",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delete "$folderName"?',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              "Outfits will be moved to Uncategorized",
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text("Cancel", style: TextStyle(color: Colors.grey[400])),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  void _showCreateFolderDialog() {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            "Create Folder",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Folder name",
              hintStyle: TextStyle(color: Colors.grey[600]),
              filled: true,
              fillColor: Colors.black.withOpacity(0.3),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primaryLime, width: 1.5),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text("Cancel", style: TextStyle(color: Colors.grey[400])),
            ),
            ElevatedButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isNotEmpty) {
                  _createFolder(name);
                  Navigator.pop(dialogContext);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryLime,
                foregroundColor: Colors.black,
              ),
              child: const Text("Create"),
            ),
          ],
        );
      },
    );
  }

  void _openFolder({
    required String? folderId,
    required String folderName,
    required List<Map<String, dynamic>> outfits,
    bool isFavorites = false,
    bool isAllOutfits = false,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.backgroundDark,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Get current outfits list (may have changed)
            List<Map<String, dynamic>> currentOutfits;
            if (isFavorites) {
              currentOutfits = _savedOutfits.where((o) => o['is_favorite'] == true).toList();
            } else if (isAllOutfits) {
              currentOutfits = _savedOutfits;
            } else if (folderId != null) {
              currentOutfits = _savedOutfits.where((o) => o['folder_id'] == folderId).toList();
            } else {
              // For uncategorized folder
              currentOutfits = _savedOutfits.where((o) => 
                o['folder_id'] == null || o['folder_id'].toString().isEmpty
              ).toList();
            }

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HEADER
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isFavorites ? Colors.amber : AppColors.primaryLime,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isFavorites)
                                const Padding(
                                  padding: EdgeInsets.only(right: 6),
                                  child: Icon(Icons.star, color: Colors.amber, size: 16),
                                ),
                              Text(
                                folderName.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                            ],
                        ),
                      ),
                      ),
                      Positioned(
                        left: 0,
                        child: IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  if (currentOutfits.isEmpty)
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isFavorites ? Icons.star_border : Icons.folder_open,
                              color: Colors.grey[600],
                              size: 48,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isFavorites 
                                  ? "No favorite outfits yet"
                                  : "No outfits in this folder",
                              style: TextStyle(color: Colors.grey[600], fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                  Expanded(
                    child: GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                          childAspectRatio: 0.65,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                        itemCount: currentOutfits.length,
                      itemBuilder: (context, index) {
                          final outfit = currentOutfits[index];
                        final List<String> images = [];
                        if (outfit['images'] is List) {
                          images.addAll(List<String>.from(outfit['images']));
                        } else if (outfit['image_url'] is String &&
                            (outfit['image_url'] as String).isNotEmpty) {
                          images.add(outfit['image_url']);
                        }
                          final title = outfit['title'] ?? outfit['occasion'] ?? 'Outfit';
                        final weather = outfit['weather_context'] ?? 'Any';

                        return GestureDetector(
                          onTap: () => _openOutfitPreview(
                            outfit,
                            onDeleted: () {
                                setModalState(() {});
                                setState(() {});
                            },
                          ),
                          onLongPress: () => _showOutfitActions(
                            outfit,
                            onDelete: () {
                                setModalState(() {});
                                setState(() {});
                              },
                              onMoved: () {
                                setModalState(() {});
                                setState(() {});
                            },
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceDark,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white.withOpacity(0.05)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Stack(
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: AppColors.primaryLime,
                                            width: 2,
                                          ),
                                          color: Colors.black.withOpacity(0.1),
                                        ),
                                        padding: const EdgeInsets.all(6),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: CachedNetworkImage(
                                            imageUrl: images.isEmpty ? '' : images.first,
                                            fit: BoxFit.contain,
                                            width: double.infinity,
                                            memCacheWidth: 512,
                                            memCacheHeight: 512,
                                            fadeInDuration: Duration.zero,
                                            fadeOutDuration: Duration.zero,
                                            placeholder: (_, __) => Container(
                                              color: Colors.black.withOpacity(0.15),
                                              child: const Center(
                                                child: CircularProgressIndicator(strokeWidth: 1),
                                              ),
                                            ),
                                            errorWidget: (_, __, ___) => Container(
                                              color: Colors.black.withOpacity(0.2),
                                              child: const Center(
                                                child: Icon(Icons.broken_image, color: Colors.grey),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),

                                        // Move to folder button
                                        Positioned(
                                          top: 6,
                                          left: 6,
                                          child: GestureDetector(
                                            onTap: () {
                                              _showMoveToFolderDialog(outfit, () {
                                                setModalState(() {});
                                                setState(() {});
                                              });
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withOpacity(0.6),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.drive_file_move_outline,
                                                size: 16,
                                                color: AppColors.primaryLime,
                                              ),
                                            ),
                                          ),
                                        ),

                                        // Favorite button
                                      Positioned(
                                        top: 6,
                                        right: 6,
                                        child: GestureDetector(
                                            onTap: () {
                                              _toggleFavorite(outfit);
                                              setModalState(() {});
                                            },
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                                color: Colors.black.withOpacity(0.6),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              outfit['is_favorite'] == true
                                                  ? Icons.star
                                                  : Icons.star_border,
                                              size: 18,
                                                color: outfit['is_favorite'] == true 
                                                    ? Colors.amber 
                                                    : AppColors.primaryLime,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                    title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                Text(
                                    weather,
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                      fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showOutfitActions(
    Map<String, dynamic> outfit, {
      required VoidCallback onDelete,
      VoidCallback? onMoved,
    }) {
    final title = outfit['title'] ?? outfit['occasion'] ?? 'Outfit';
    
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(bottomSheetContext),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Edit title
              ListTile(
                leading: const Icon(Icons.edit, color: AppColors.primaryLime),
                title: const Text(
                  "Rename outfit",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(bottomSheetContext);
                  _showRenameOutfitDialog(outfit, onMoved);
                },
              ),

              // Move to folder
              ListTile(
                leading: const Icon(Icons.drive_file_move, color: AppColors.primaryLime),
                title: const Text(
                  "Move to folder",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(bottomSheetContext);
                  _showMoveToFolderDialog(outfit, onMoved);
                },
              ),

              // Toggle favorite
              ListTile(
                leading: Icon(
                  outfit['is_favorite'] == true ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                ),
                title: Text(
                  outfit['is_favorite'] == true ? "Remove from favorites" : "Add to favorites",
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(bottomSheetContext);
                  _toggleFavorite(outfit);
                  onMoved?.call();
                },
              ),

              const Divider(color: Colors.white12),

              // Delete
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  "Delete outfit",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () async {
                  Navigator.pop(bottomSheetContext);
                  await _deleteOutfit(outfit);
                  onDelete();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRenameOutfitDialog(Map<String, dynamic> outfit, VoidCallback? onRenamed) {
    final controller = TextEditingController(text: outfit['title'] ?? '');
    
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            "Rename Outfit",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Outfit name",
              hintStyle: TextStyle(color: Colors.grey[600]),
              filled: true,
              fillColor: Colors.black.withOpacity(0.3),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primaryLime, width: 1.5),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text("Cancel", style: TextStyle(color: Colors.grey[400])),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = controller.text.trim();
                Navigator.pop(dialogContext);
                
                if (name.isNotEmpty) {
                  try {
                    final userId = await LocalAuthStorage.getUserId() as String;
                    await WardrobeApi.updateOutfit(
                      userId: userId,
                      outfitId: outfit['id'],
                      title: name,
                    );
                    setState(() {
                      outfit['title'] = name;
                    });
                    await LocalWardrobeStorage.saveOutfits(_savedOutfits);
                    onRenamed?.call();
                  } catch (e) {
                    debugPrint("❌ Failed to rename outfit: $e");
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Failed to update outfit'),
                          duration: Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryLime,
                foregroundColor: Colors.black,
              ),
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  void _showMoveToFolderDialog(Map<String, dynamic> outfit, VoidCallback? onMoved) {
    final outfitTitle = outfit['title'] ?? outfit['occasion'] ?? 'Outfit';
    
    // Find current folder name
    String? currentFolderName;
    if (outfit['folder_id'] != null) {
      final currentFolder = _folders.firstWhere(
        (f) => f['id'] == outfit['folder_id'],
        orElse: () => <String, dynamic>{},
      );
      currentFolderName = currentFolder['name'];
    }
    
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDark,
      isScrollControlled: true,  // ✅ Allow sheet to size dynamically
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,  // ✅ Limit max height to 70% of screen
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(  // ✅ Make scrollable
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.drive_file_move, color: AppColors.primaryLime, size: 20),
                              const SizedBox(width: 8),
                              const Text(
                                "Move to folder",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            outfitTitle,
                            style: TextStyle(color: Colors.grey[400], fontSize: 12),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(bottomSheetContext),
                      ),
                    ],
                  ),
                  
                  // Current folder indicator
                  if (currentFolderName != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLime.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "Currently in: $currentFolderName",
                        style: const TextStyle(
                          color: AppColors.primaryLime,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 16),
                  
                  // No folder option
                  ListTile(
                    leading: const Icon(Icons.folder_off, color: Colors.grey),
                    title: const Text(
                      "No folder (Uncategorized)",
                      style: TextStyle(color: Colors.white),
                    ),
                    trailing: outfit['folder_id'] == null
                        ? const Icon(Icons.check_circle, color: AppColors.primaryLime)
                        : const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
                    tileColor: outfit['folder_id'] == null 
                        ? AppColors.primaryLime.withOpacity(0.1) 
                        : null,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onTap: outfit['folder_id'] == null ? null : () async {
                      Navigator.pop(bottomSheetContext);
                      await _moveOutfitToFolder(outfit, null);
                      onMoved?.call();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Moved "$outfitTitle" to Uncategorized'),
                            backgroundColor: AppColors.surfaceDark,
                          ),
                        );
                      }
                    },
                  ),
                  
                  // User folders
                  ..._folders.map((folder) {
                    final isSelected = outfit['folder_id'] == folder['id'];
                    return ListTile(
                      leading: Icon(
                        folder['is_favorites'] == true ? Icons.star : Icons.folder,
                        color: isSelected ? Colors.amber : AppColors.primaryLime,
                      ),
                      title: Text(
                        folder['name'],
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle, color: AppColors.primaryLime)
                          : const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
                      tileColor: isSelected ? AppColors.primaryLime.withOpacity(0.1) : null,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      onTap: isSelected ? null : () async {
                        Navigator.pop(bottomSheetContext);
                        await _moveOutfitToFolder(outfit, folder['id']);
                        onMoved?.call();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Moved "$outfitTitle" to ${folder['name']}'),
                              backgroundColor: AppColors.surfaceDark,
                            ),
                          );
                        }
                      },
                    );
                  }).toList(),
                  
                  const SizedBox(height: 8),
                  const Divider(color: Colors.white12),
                  
                  // Create new folder
                  ListTile(
                    leading: const Icon(Icons.create_new_folder, color: AppColors.primaryLime),
                    title: const Text(
                      "Create new folder",
                      style: TextStyle(color: Colors.white),
                    ),
                    trailing: const Icon(Icons.add, color: AppColors.primaryLime),
                    onTap: () {
                      Navigator.pop(bottomSheetContext);
                      _showCreateFolderDialog();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _toggleFavorite(Map<String, dynamic> outfit) async {
    final newValue = !(outfit['is_favorite'] == true);
    
    setState(() {
      outfit['is_favorite'] = newValue;
    });

    await LocalWardrobeStorage.saveOutfits(_savedOutfits);

    // Sync with backend
    try {
      final userId = await LocalAuthStorage.getUserId() as String;
      await WardrobeApi.updateOutfit(
        userId: userId,
        outfitId: outfit['id'],
        isFavorite: newValue,
      );
    } catch (e) {
      debugPrint("❌ Failed to sync favorite status: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update outfit'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }


}

Map<String, dynamic> emptyItem(String type) => {
  'id': null,
  'type': type,
  'image_url': null,
  'internal_image_url': null,
  'isEmpty': true,
};