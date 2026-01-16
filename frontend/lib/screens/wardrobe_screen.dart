import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)
import '../services/local_storage_wardrobe.dart';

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
    final stored = await LocalWardrobeStorage.loadWardrobe();
    setState(() {
      allItems = stored ?? [];
      _loading = false;
    });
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
      backgroundColor: const Color(0xFFF5F3F0),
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

  Widget _buildWardrobeShelf(
  String title,
  List<Map<String, dynamic>> items,
) {
  final bool isHanging = true;
      // _selectedFilter == 'Type';
      // &&
      // (title == 'shirt' || title == 'jacket' || title == 'coat');

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // ---- SECTION LABEL ----
      Padding(
        padding: const EdgeInsets.only(left: 24, top: 24, bottom: 8),
        child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEBE5DF),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFFD3B8AE).withOpacity(0.5)),
            ),
            child: Text(
              "$title  ${items.length}".toUpperCase(),
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.brown, letterSpacing: 1.5),
            ),
          ),
        ),

      // ---- WARDROBE AREA ----
      SizedBox(
        height: isHanging ? 260 : 200,
        child: Stack(
          children: [
            // BACK PANEL
            Positioned.fill(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.6),
                  border: Border.symmetric(
                    vertical: BorderSide(color: Colors.grey.withOpacity(0.2)),
                  ),
                ),
              ),
            ),

            // HANGING BAR
            if (isHanging)
              Positioned(
                top: 40,
                left: 16,
                right: 16,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.grey.shade400,
                        Colors.grey.shade200,
                        Colors.grey.shade400,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),

            // ITEMS
            ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: items.length,
              itemBuilder: (context, index) {
                return _buildItem(items[index], isHanging);
              },
            ),

            // SHELF FLOOR
            Positioned(
              bottom: 0,
              left: 10,
              right: 10,
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3DACD),
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

  Widget _buildItem(Map<String, dynamic> item, bool isHanging) {
  final bool hasImage = item['image_url'] != null;

  return Container(
    width: 140,
    margin: const EdgeInsets.only(right: 16),
    child: Stack(
      alignment: Alignment.topCenter,
      children: [
        // HANGER ICON
        if (isHanging)
          const Positioned(
            top: 22,
            child: Icon(
              Icons.checkroom,
              size: 22,
              color: Colors.grey,
            ),
          ),

        Padding(
          padding: EdgeInsets.only(
            top: isHanging ? 46 : 20,
            bottom: 14,
          ),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: hasImage ? null : Colors.grey[200],
                    image: hasImage
                        ? DecorationImage(
                            image: NetworkImage(item['image_url']),
                            fit: BoxFit.contain,
                          )
                        : null,
                    boxShadow: hasImage
                        ? [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: !hasImage
                      ? const Icon(Icons.checkroom, size: 40)
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              // Text(
              //   item['type'].toString().toUpperCase(),
              //   maxLines: 1,
              //   overflow: TextOverflow.ellipsis,
              //   style:
              //       const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              // ),
              // Text(
              //   item['season'],
              //   style:
              //       TextStyle(fontSize: 10, color: Colors.grey.shade600),
              // ),
            ],
          ),
        ),
      ],
    ),
  );
  }
}