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
  bool _isOutfitMode = true; // Conjunto vs Vestido
  bool _loadingTryOn = false;

  // Controladores
  final PageController _jacketController = PageController(viewportFraction: 0.35);
  final PageController _topController = PageController(viewportFraction: 0.35);
  final PageController _bottomController = PageController(viewportFraction: 0.35);
  final PageController _dressController = PageController(viewportFraction: 0.35);
  final PageController _shoesController = PageController(viewportFraction: 0.35);
  final PageController _accessoriesController = PageController(viewportFraction: 0.35);

  // Índices seleccionados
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
    // Cargar outfits guardados también si los almacenas localmente
    final data_outfits = await LocalWardrobeStorage.loadOutfits();
    if (data_outfits != null) {
      setState(() {
        _savedOutfits = data_outfits;
      });
    }
  }

  
    // Filtra prendas por múltiples tipos
  List<Map<String, dynamic>> _filterByTypes(List<String> types) {
    return _wardrobe
        .where((item) =>
            types.contains(item['type']) && 
            item['image_url'] != null && 
            item['image_url'].toString().isNotEmpty)
        .toList();
  }

  Future<void> _deleteOutfit(Map<String, dynamic> outfit) async {
    final String outfitId = outfit['id']; // or '_id'
    final String userId = await LocalAuthStorage.getUserId() as String;   // wherever you store it

    try {
      // 1️⃣ Call backend
      await WardrobeApi.deleteOutfit(
        userId: userId,
        outfitId: outfitId,
      );

      // 2️⃣ Update local state only if backend succeeds
      setState(() {
        _savedOutfits.removeWhere((o) => o['id'] == outfitId);
      });

      // 3️⃣ Persist locally
      await LocalWardrobeStorage.saveOutfits(_savedOutfits);
    } catch (e) {
      debugPrint("❌ Error deleting outfit: $e");

      // Optional UX feedback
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
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              /// FULL IMAGE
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

              /// CLOSE BUTTON
              Positioned(
                top: 40,
                left: 20,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 28),
                  onPressed: () => Navigator.pop(context),
                ),
              ),

              /// DELETE BUTTON
              Positioned(
                top: 40,
                right: 20,
                child: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent, size: 26),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text("Delete outfit"),
                        content: const Text("Are you sure you want to delete this outfit?"),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text("Cancel"),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text("Delete"),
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
    final jackets = _filterByTypes(["jacket"]);
    final tops = _filterByTypes(["shirt", "hoodie"]); 
    final bottoms = _filterByTypes(["pants", "shorts", "skirt"]); 
    final dresses = _filterByTypes(["dress"]);
    final shoes = _filterByTypes(["shoes"]);
    final accessories = _filterByTypes(["accessory"]);

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildToggle(),

            // Preview Outfit
            _buildMiniPreview(jackets, tops, bottoms, dresses, shoes, accessories),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildCategoryRow("JACKETS", jackets, _jacketController, _selectedJacket, (i) => setState(() => _selectedJacket = i)),
                    if (_isOutfitMode) ...[
                      _buildCategoryRow("TOPS", tops, _topController, _selectedTop, (i) => setState(() => _selectedTop = i)),
                      _buildCategoryRow("BOTTOMS", bottoms, _bottomController, _selectedBottom, (i) => setState(() => _selectedBottom = i)),
                    ] else
                      _buildCategoryRow("DRESSES", dresses, _dressController, _selectedDress, (i) => setState(() => _selectedDress = i), height: 180),
                    _buildCategoryRow("SHOES", shoes, _shoesController, _selectedShoes, (i) => setState(() => _selectedShoes = i)),
                    _buildCategoryRow("ACCESSORIES", accessories, _accessoriesController, _selectedAccessory, (i) => setState(() => _selectedAccessory = i)),

                    const SizedBox(height: 30),
                    _buildTryOnButton(jackets, tops, bottoms, dresses, shoes, accessories),
                    const SizedBox(height: 10),
                    Center(child: Text("✨ Generated with AI Diffusion", style: TextStyle(fontSize: 10, color: Colors.grey[500]))),
                    const SizedBox(height: 40),
                    _buildSavedSection(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- HEADER ---
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("Probador Virtual", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
          IconButton(icon: const Icon(Icons.more_vert), onPressed: () {}),
        ],
      ),
    );
  }

  // --- TOGGLE ---
  Widget _buildToggle() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
      padding: const EdgeInsets.all(4),
      height: 44,
      decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _isOutfitMode = true),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _isOutfitMode ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: _isOutfitMode ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)] : null,
                ),
                child: Text("CONJUNTO", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _isOutfitMode ? Colors.black : Colors.grey)),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _isOutfitMode = false),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: !_isOutfitMode ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: !_isOutfitMode ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)] : null,
                ),
                child: Text("VESTIDOS", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: !_isOutfitMode ? Colors.black : Colors.grey)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- MINI PREVIEW DEL OUTFIT ---
  Widget _buildMiniPreview(List<Map<String, dynamic>> jackets, List<Map<String, dynamic>> tops,
      List<Map<String, dynamic>> bottoms, List<Map<String, dynamic>> dresses,
      List<Map<String, dynamic>> shoes, List<Map<String, dynamic>> accessories) {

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

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
        height: 80,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          itemCount: selectedImages.length,
          itemBuilder: (context, index) {
            return Container(
              margin: const EdgeInsets.only(right: 8),
              width: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryLime, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(selectedImages[index], fit: BoxFit.cover),
              ),
            );
          },
        ),
      ),
    );
  }

  // --- CATEGORY ROW ---
  Widget _buildCategoryRow(
    String title,
    List<Map<String, dynamic>> items,
    PageController controller,
    int selectedIndex,
    Function(int) onPageChanged,
    {double height = 130}
  ) {
    final bool hasItems = items.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 24.0, bottom: 8.0, top: 16.0),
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
                // --- EMPTY STATE CARD ---
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Center(
                    child: Text(
                      'No items yet',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }

              // --- NORMAL ITEM ---
              bool isSelected = index == selectedIndex;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryLime
                        : Colors.transparent,
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    items[index]['image_url'],
                    fit: BoxFit.contain,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }


  // --- BOTÓN DE TRY ON ---
  Widget _buildTryOnButton(
    List<Map<String, dynamic>> jackets,
    List<Map<String, dynamic>> tops,
    List<Map<String, dynamic>> bottoms,
    List<Map<String, dynamic>> dresses,
    List<Map<String, dynamic>> shoes,
    List<Map<String, dynamic>> accessories,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: SizedBox(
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
                // Usuario aceptó el outfit → guardamos
                setState(() {
                  _savedOutfits.add(outfitResult);
                });
                await LocalWardrobeStorage.saveOutfits(_savedOutfits);
              } else {
                // Usuario declinó → borramos
                await _deleteOutfit(outfitResult);
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryLime,
            foregroundColor: Colors.black,
            elevation: 4,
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
      ),
    );
  }


  // --- SECCIÓN GUARDADOS ---
  Widget _buildSavedSection() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Outfits Guardados",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: Text(
                  "Ver todo",
                  style: TextStyle(
                    color: AppColors.primaryLime.withOpacity(0.8),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        SizedBox(
          height: 100,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            scrollDirection: Axis.horizontal,
            itemCount: _savedOutfits.length,
            itemBuilder: (context, index) {
              final outfit = _savedOutfits[index];

              /// SAFELY PARSE IMAGES
              final List<String> images = [];

              if (outfit['images'] is List) {
                images.addAll(List<String>.from(outfit['images']));
              } else if (outfit['image_url'] is String) {
                images.add(outfit['image_url']);
              }

              final String name =
                  (outfit['name'] ?? '').toString();

              return GestureDetector(
                onTap: () => _openOutfitPreview(outfit),
                child: Container(
                  width: 140,
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.05),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// OUTFIT THUMBNAILS
                      SizedBox(
                        height: 40,
                        child: Row(
                          children: images
                              .take(3)
                              .map(
                                (img) => Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: Image.network(
                                      img,
                                      width: 30,
                                      height: 40,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          Container(
                                        width: 30,
                                        height: 40,
                                        color: Colors.grey[200],
                                        child: const Icon(
                                          Icons.broken_image,
                                          size: 14,
                                          color: Colors.grey,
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

                      /// OUTFIT NAME
                      Text(
                        name.isNotEmpty ? name : "Sin nombre",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),

                      /// ITEM COUNT
                      /// TODO: Fix number of clothing items in outfit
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
