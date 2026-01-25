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

  final PageController _jacketController = PageController(viewportFraction: 0.45);
  final PageController _topController = PageController(viewportFraction: 0.45);
  final PageController _bottomController = PageController(viewportFraction: 0.45);
  final PageController _dressController = PageController(viewportFraction: 0.45);
  final PageController _shoesController = PageController(viewportFraction: 0.45);
  final PageController _accessoriesController = PageController(viewportFraction: 0.45);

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

  void _openOutfitPreview(Map<String, dynamic> outfit) {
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
                child: Image.network(
                  images.first,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.broken_image,
                    color: Colors.white,
                    size: 40,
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
    final jackets = _filterByTypes(["jacket", "coat"]);
    final tops = _filterByTypes(["shirt", "t-shirt", "hoodie", "sweater"]);
    final bottoms = _filterByTypes(["pants", "jeans", "shorts", "skirt"]);
    final dresses = _filterByTypes(["dress"]);
    final shoes = _filterByTypes(["shoes", "boots", "sandals"]);
    final accessories = _filterByTypes(["accessory", "hat", "scarf", "gloves", "socks", "belt", "bag"]);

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
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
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
    if (jackets.isNotEmpty) selectedImages.add(jackets[_selectedJacket]['image_url']);
    if (_isOutfitMode) {
      if (tops.isNotEmpty) selectedImages.add(tops[_selectedTop]['image_url']);
      if (bottoms.isNotEmpty) selectedImages.add(bottoms[_selectedBottom]['image_url']);
    } else {
      if (dresses.isNotEmpty) selectedImages.add(dresses[_selectedDress]['image_url']);
    }
    if (shoes.isNotEmpty) selectedImages.add(shoes[_selectedShoes]['image_url']);
    if (accessories.isNotEmpty) selectedImages.add(accessories[_selectedAccessory]['image_url']);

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
                    child: Image.network(
                      selectedImages[index],
                      fit: BoxFit.cover,
                    ),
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
          child: PageView.builder(
            controller: controller,
            itemCount: hasItems ? items.length : 1,
            onPageChanged: hasItems ? onPageChanged : null,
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

              bool isSelected = index == selectedIndex;

              return Container(
                width: 140,
                margin: const EdgeInsets.only(right: 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? AppColors.primaryLime : Colors.white.withOpacity(0.05),
                            width: 2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            items[index]['image_url'],
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ],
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

          if (jackets.isNotEmpty) currentSelection.add(jackets[_selectedJacket]['internal_image_url']);
          if (_isOutfitMode) {
            if (tops.isNotEmpty) currentSelection.add(tops[_selectedTop]['internal_image_url']);
            if (bottoms.isNotEmpty) currentSelection.add(bottoms[_selectedBottom]['internal_image_url']);
          } else {
            if (dresses.isNotEmpty) currentSelection.add(dresses[_selectedDress]['internal_image_url']);
          }
          if (shoes.isNotEmpty) currentSelection.add(shoes[_selectedShoes]['internal_image_url']);
          if (accessories.isNotEmpty) currentSelection.add(accessories[_selectedAccessory]['internal_image_url']);

          final Map<String, dynamic>? outfitResult = await Navigator.push<Map<String, dynamic>>(
            context,
            MaterialPageRoute(
              builder: (_) => ProcessingScreen(
                selectedItems: currentSelection,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "SAVED OUTFITS",
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 140,
          child: _savedOutfits.isEmpty
              ? Container(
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
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _savedOutfits.length,
                  itemBuilder: (context, index) {
                    final outfit = _savedOutfits[index];
                    final List<String> images = [];

                    if (outfit['images'] is List) {
                      images.addAll(List<String>.from(outfit['images']));
                    } else if (outfit['image_url'] is String) {
                      images.add(outfit['image_url']);
                    }

                    final String name = (outfit['name'] ?? '').toString();

                    return GestureDetector(
                      onTap: () => _openOutfitPreview(outfit),
                      child: Container(
                        width: 140,
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.05)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              height: 60,
                              child: Row(
                                children: images
                                    .take(3)
                                    .map(
                                      (img) => Padding(
                                        padding: const EdgeInsets.only(right: 4),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.network(
                                            img,
                                            width: 35,
                                            height: 60,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              width: 35,
                                              height: 60,
                                              color: Colors.black.withOpacity(0.2),
                                              child: Icon(
                                                Icons.broken_image,
                                                size: 14,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              name.isNotEmpty ? name : "Sin nombre",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              "${images.length} prendas",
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
    );
  }
}

