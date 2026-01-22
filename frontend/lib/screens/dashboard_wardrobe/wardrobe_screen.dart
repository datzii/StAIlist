import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)
import '../../services/local_storage_wardrobe.dart';
import '../../services/wardrobe_api.dart';
import '../../config/config.dart' as Config;
import 'wardrobe_item_detail_screen.dart';

// --- PANTALLA 4: WARDROBE (ARMARIO VIRTUAL) ---
class AllItemsScreen extends StatefulWidget {
  const AllItemsScreen({super.key});

  @override
  State<AllItemsScreen> createState() => _AllItemsScreenState();
}

class _AllItemsScreenState extends State<AllItemsScreen> {
  // 1. Estado para el filtro actual
  String _selectedFilter = 'Type'; // 'Type', 'Color', 'Season'
  List<Map<String, dynamic>> allItems = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadWardrobe();
  }
  
  Future<void> _loadWardrobe() async {
    try {
      
      final fetchedItems = await WardrobeApi.fetchWardrobe(Config.userId);
      
      // Update local storage for offline backup (optional)
      await LocalWardrobeStorage.saveWardrobe(fetchedItems);

      if (mounted) {
        setState(() {
          allItems = fetchedItems;
          _loading = false;
        });
      }
    } catch (e) {
      print("Error loading wardrobe: $e");
      // Fallback to local storage if API fails
      final stored = await LocalWardrobeStorage.loadWardrobe();
      if (mounted) {
        setState(() {
          allItems = stored ?? [];
          _loading = false;
        });
      }
    }
  }

  // ---------- GROUPING LOGIC ----------
  Map<String, List<Map<String, dynamic>>> _getGroupedItems() {
    final Map<String, List<Map<String, dynamic>>> groups = {};

    for (final item in allItems) {
      late String key;

      switch (_selectedFilter) {
        case 'Type':
          key = item['type'];
          break;
        case 'Color':
          key = item['color'];
          break;
        case 'Season':
          key = item['season'];
          break;
      }

      groups.putIfAbsent(key, () => []);
      groups[key]!.add(item);
    }

    return groups;
  }

  // Orden específico para el modo "Tipo" (Armario físico: Abrigos arriba, zapatos abajo)
  List<String> _getSortedKeys(List<String> keys) {
    keys.sort();
    return keys;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final groupedItems = _getGroupedItems();
    final sortedKeys = _getSortedKeys(groupedItems.keys.toList());

    return Scaffold(
      backgroundColor: const Color(0xFFF7F3E8), // Warm/Woody White to match shelving
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildFilterBar(),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 40),
                itemCount: sortedKeys.length,
                itemBuilder: (context, index) {
                  final category = sortedKeys[index];
                  return _buildWardrobeShelf(
                    category,
                    groupedItems[category]!,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- HEADER ----------
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.brown),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "The Wardrobe",
                style: TextStyle(
                  fontSize: 20,
                  fontFamily: 'Serif',
                  fontWeight: FontWeight.bold,
                  color: Colors.brown
                ),
              ),
              Text(
                "${allItems.length} Items",
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.brown,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- FILTER BAR ----------
  Widget _buildFilterBar() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: Colors.white,
      child: Row(
        children: [
          Text(
            "ORGANIZE:",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Colors.brown,
              letterSpacing: 1.2
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildFilterButton("Type", Icons.checkroom),
                const SizedBox(width: 10),
                _buildFilterButton("Color", Icons.palette),
                const SizedBox(width: 10),
                _buildFilterButton("Season", Icons.wb_sunny),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(String label, IconData icon) {
    final bool isSelected = _selectedFilter == label;

    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFA67B5B) : Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.grey.shade300,
          ),
          boxShadow: isSelected ? [BoxShadow(color: const Color(0xFFA67B5B).withOpacity(0.4), blurRadius: 4, offset: const Offset(0, 2))] : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : Colors.black87,
            ),
            const SizedBox(width: 6),
            Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- HELPER: Categorize Item Type ----------
  bool _isHanging(String type) {
    final t = type.toLowerCase();
    return t == 'shirt' ||
        t == 'jacket' ||
        t == 'coat' ||
        t == 'dress' ||
        t == 'hoodie' ||
        t == 'blazer' ||
        t == 'top';
  }

  bool _isShoe(String type) {
    return type.toLowerCase() == 'shoes' || type.toLowerCase() == 'sneakers' || type.toLowerCase() == 'boots';
  }

  Widget _buildWardrobeShelf(
    String title,
    List<Map<String, dynamic>> items,
  ) {
    final firstType = items.isNotEmpty ? items.first['type'].toString() : '';
    final bool isHangingShelf = _isHanging(firstType) || title == 'Hanging';

    const double shelfHeight = 320;
    const double shoeShelfHeight = 220;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---- SECTION TITLE ----
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Row(
            children: [
              Container(width: 4, height: 16, color: const Color(0xFFD7CCC8)),
              const SizedBox(width: 8),
              Text(
                title.toUpperCase(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF8D6E63),
                  letterSpacing: 2.0,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                items.length.toString(),
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),

        // ---- SHELF CONTAINER ----
        Container(
          height: isHangingShelf ? shelfHeight : shoeShelfHeight,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                // Background color
                Positioned.fill(
                  child: Container(color: const Color(0xFFFDFBF9)),
                ),

                // Hanging rod
                if (isHangingShelf)
                  Positioned(
                    top: 60,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.grey.shade400,
                            Colors.grey.shade100,
                            Colors.grey.shade300,
                            Colors.grey.shade500,
                          ],
                          stops: const [0.0, 0.4, 0.6, 1.0],
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 4,
                            offset: Offset(0, 3),
                          )
                        ],
                      ),
                    ),
                  ),

                // SHELF FLOOR
                if (!isHangingShelf)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 12,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFEFEBE9), Color(0xFFD7CCC8)],
                        ),
                      ),
                    ),
                  ),

                // ITEMS: Horizontal scroll
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      height: isHangingShelf ? shelfHeight : shoeShelfHeight,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: items
                              .map((item) => _buildItem(item, isHangingShelf))
                              .toList(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Inside _buildItem, wrap the existing content:
  Widget _buildItem(Map<String, dynamic> item, bool isHanging) {
    final bool hasImage = item['image_url'] != null;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => WardrobeItemDetailScreen(
              item: item,
              onDelete: () async {
                // Call your backend to delete
                await WardrobeApi.deleteClothingItem(userId: Config.userId, clothingItemId: item['id']);
                setState(() {
                  allItems.removeWhere((i) => i['id'] == item['id']);
                });
              },
            ),
          ),
        );
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 12),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (isHanging)
              Positioned(
                top: 42,
                child: Icon(Icons.checkroom_rounded, color: Colors.grey.shade500, size: 32),
              ),
            Padding(
              padding: EdgeInsets.only(top: isHanging ? 70 : 0, bottom: isHanging ? 0 : 12),
              child: Column(
                mainAxisAlignment: isHanging ? MainAxisAlignment.start : MainAxisAlignment.end,
                children: [
                  Hero(
                    tag: item['id'] ?? item['image_url'],
                    child: Container(
                      height: 180,
                      width: 140,
                      child: hasImage
                          ? Image.network(item['image_url'], fit: BoxFit.contain)
                          : Opacity(
                              opacity: 0.3,
                              child: Icon(Icons.checkroom, size: 40, color: Colors.brown.shade200),
                            ),
                    ),
                  ),
                  if (!isHanging)
                    Container(
                      height: 4,
                      width: 80,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8, spreadRadius: 2)],
                      ),
                    ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

}