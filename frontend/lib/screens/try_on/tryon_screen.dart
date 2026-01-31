import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../config/config.dart';
import '../../config/config.dart' as Config;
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
  bool _loadingTryOn = false;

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

  @override
  void initState() {
    super.initState();
    _loadWardrobe();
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
          const SnackBar(content: Text("Error al eliminar el outfit")),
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

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return Dialog.fullscreen(
          backgroundColor: AppColors.backgroundDark,
          child: Stack(
            children: [
              Center(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.85,
                    maxHeight: MediaQuery.of(context).size.height * 0.75,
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
              ),
              Positioned(
                top: 40,
                left: 20,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 28),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              Positioned(
                top: 40,
                right: 20,
                child: IconButton(
                  icon: const Icon(Icons.delete, color: AppColors.primaryLime, size: 26),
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
                            child: const Text("Delete", style: TextStyle(color: AppColors.primaryLime)),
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
              Center(child: Text("✨ Generated with AI Diffusion", style: TextStyle(fontSize: 10, color: Colors.grey[600]))),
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
                  "CONJUNTO",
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
                  "VESTIDOS",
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
              "Probar en mi foto",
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
    final groupedOutfits = _groupOutfitsByOccasion();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "SAVED OUTFITS",
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),

        if (groupedOutfits.isEmpty)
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
            children: groupedOutfits.entries.map((entry) {
              final occasion = entry.key;
              final outfits = entry.value;

              return GestureDetector(
                onTap: () => _openOccasionFolder(
                  occasion: occasion,
                  outfits: outfits,
                ),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.folder, color: AppColors.primaryLime),
                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              occasion,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              "${outfits.length} outfits",
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Icon(Icons.chevron_right, color: Colors.white54),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Map<String, List<Map<String, dynamic>>> _groupOutfitsByOccasion() {
    final Map<String, List<Map<String, dynamic>>> grouped = {};

    for (final outfit in _savedOutfits) {
      final String occasion = outfit['occasion'] ?? 'Other';

      grouped.putIfAbsent(occasion, () => []);
      grouped[occasion]!.add(outfit);
    }

    return grouped;
  }

  void _openOccasionFolder({
    required String occasion,
    required List<Map<String, dynamic>> outfits,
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
          builder: (context, setModalState){
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HEADER
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Folder title (centered)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.primaryLime,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            occasion.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),

                      // ❌ Close button (positioned left)
                      Positioned(
                        left: 0,
                        child: IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 20,
                          ),
                          // style: IconButton.styleFrom(
                          //   backgroundColor: Colors.white.withOpacity(0.12),
                          //   shape: const CircleBorder(),
                          // ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Expanded(
                    child: GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.75,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: outfits.length,
                      itemBuilder: (context, index) {
                        final outfit = outfits[index];
                        final List<String> images = [];
                        if (outfit['images'] is List) {
                          images.addAll(List<String>.from(outfit['images']));
                        } else if (outfit['image_url'] is String &&
                            (outfit['image_url'] as String).isNotEmpty) {
                          images.add(outfit['image_url']);
                        }
                        final weather = outfit['weather_context'] ?? 'Any';
                        final itemsCount = (outfit['clothing_items'] as List?)?.length ?? images.length;

                        return GestureDetector(
                          onTap: () => _openOutfitPreview(
                            outfit,
                            onDeleted: () {
                              setModalState(() {
                                outfits.removeWhere((o) => o['id'] == outfit['id']);
                              });
                            },
                          ),
                          onLongPress: () => _showOutfitActions(
                            outfit,
                            onDelete: () {
                              setModalState(() {
                                outfits.removeWhere((o) => o['id'] == outfit['id']);
                              });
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

                                      // ⭐ Favorite button
                                      Positioned(
                                        top: 6,
                                        right: 6,
                                        child: GestureDetector(
                                          onTap: () => _toggleFavorite(outfit),
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withOpacity(0.5),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              outfit['is_favorite'] == true
                                                  ? Icons.star
                                                  : Icons.star_border,
                                              size: 18,
                                              color: AppColors.primaryLime,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "$itemsCount prendas",
                                  style: const TextStyle(color: Colors.white),
                                ),
                                Text(
                                  "Weather: $weather",
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 10,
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
    }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Outfit options",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  "Delete outfit",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () async {
                  Navigator.pop(context);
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

  void _toggleFavorite(Map<String, dynamic> outfit) async {
    setState(() {
      outfit['is_favorite'] = !(outfit['is_favorite'] == true);
    });

    await LocalWardrobeStorage.saveOutfits(_savedOutfits);
  }


}

Map<String, dynamic> emptyItem(String type) => {
  'id': null,
  'type': type,
  'image_url': null,
  'internal_image_url': null,
  'isEmpty': true,
};