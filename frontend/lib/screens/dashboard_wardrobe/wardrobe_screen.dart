import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../services/local_storage_wardrobe.dart';
import '../../services/wardrobe_api.dart';
import 'wardrobe_item_detail_screen.dart';
import '../../services/local_auth_storage.dart';

class AllItemsScreen extends StatefulWidget {
  const AllItemsScreen({super.key});

  @override
  State<AllItemsScreen> createState() => _AllItemsScreenState();
}

class _AllItemsScreenState extends State<AllItemsScreen> {
  String _selectedFilter = 'Type';
  List<Map<String, dynamic>> allItems = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadWardrobe();
  }

  Future<void> _loadWardrobe() async {
    // 1️⃣ Load local data FIRST
    final stored = await LocalWardrobeStorage.loadWardrobe();
    if (mounted && stored != null) {
      setState(() {
        allItems = stored;
        _loading = false;
      });
    }

    // 2️⃣ Refresh from network in background
    //_refreshFromNetwork();
  }

  Future<void> _refreshFromNetwork() async {
    try {
      final userId = await LocalAuthStorage.getUserId() as String;
      final fetchedItems = await WardrobeApi.fetchWardrobe(userId);

      await LocalWardrobeStorage.saveWardrobe(fetchedItems);

      if (mounted) {
        setState(() {
          allItems = fetchedItems;
        });
      }
    } catch (e) {
      debugPrint("❌ Failed to refresh wardrobe: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to refresh wardrobe'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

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

  List<String> _getSortedKeys(List<String> keys) {
    keys.sort();
    return keys;
  }

  // bool _isHanging(String type) {
  //   final t = type.toLowerCase();
  //   return ['shirt', 'jacket', 'coat', 'dress', 'hoodie', 'blazer', 'top']
  //       .contains(t);
  // }

  bool _isShoe(String type) {
    final t = type.toLowerCase();
    return ['shoes', 'sneakers', 'boots'].contains(t);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && allItems.isEmpty) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final groupedItems = _getGroupedItems();
    final sortedKeys = _getSortedKeys(groupedItems.keys.toList());

    return Scaffold(
      backgroundColor: const Color(0xFFF7F3E8),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildFilterBar(),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 40),
                separatorBuilder: (_, __) => const SizedBox(height: 20),
                itemCount: sortedKeys.length,
                itemBuilder: (context, index) {
                  final category = sortedKeys[index];
                  return _buildShelf(category, groupedItems[category]!);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.brown),
            onPressed: () => Navigator.pop(context, true),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "The Wardrobe",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.brown,
                  fontFamily: 'Serif',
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

  Widget _buildFilterBar() {
    return Container(
      height: 60,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Text(
            "ORGANIZE:",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.brown.shade700,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _filterButton("Type", Icons.checkroom),
                const SizedBox(width: 10),
                _filterButton("Color", Icons.palette),
                const SizedBox(width: 10),
                _filterButton("Season", Icons.wb_sunny),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterButton(String label, IconData icon) {
    final bool selected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFA67B5B) : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: selected ? Colors.transparent : Colors.grey.shade300),
          boxShadow: selected
              ? [BoxShadow(color: const Color(0xFFA67B5B).withOpacity(0.4), blurRadius: 5, offset: const Offset(0, 2))]
              : [],
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: selected ? Colors.white : Colors.black87),
            const SizedBox(width: 6),
            Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShelf(String title, List<Map<String, dynamic>> items) {
    final firstType = items.first['type'] ?? '';
    // final bool isHanging = _isHanging(firstType);
    // final double shelfHeight = isHanging ? 300 : 220;
    final double shelfHeight = 220;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Container(width: 4, height: 18, color: const Color(0xFFD7CCC8)),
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
        const SizedBox(height: 12),
        SizedBox(
          height: shelfHeight,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            itemBuilder: (_, index) => _buildItem(items[index]),
          ),
        ),
      ],
    );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    final bool hasImage = item['image_url'] != null;
    // final bool isHanging = _isHanging(item['type'] ?? '');
    
    return GestureDetector(
      onTap: () async {
        final changed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => WardrobeItemDetailScreen(
              item: item,
              onDelete: () async {
                try {
                  final userId = await LocalAuthStorage.getUserId() as String;

                  await WardrobeApi.deleteClothingItem(
                    userId: userId,
                    clothingItemId: item['id'],
                  );

                  setState(() {
                    allItems.removeWhere((i) => i['id'] == item['id']);
                  });

                  await LocalWardrobeStorage.saveWardrobe(allItems);
                } catch (e) {
                  debugPrint("❌ Failed to delete item: $e");
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Failed to delete item'),
                        duration: Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              },
            ),
          ),
        );

        if (changed == true) {
          await _loadWardrobe();
        }
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // if (isHanging)
            //   Container(
            //     height: 40,
            //     child: Icon(Icons.checkroom_rounded, size: 32, color: Colors.grey.shade500),
            //   ),
            Expanded(
              child: Hero(
                tag: item['id'] ?? item['image_url'],
                child: Container(
                  // margin: EdgeInsets.only(top: isHanging ? 10 : 0),
                  margin: EdgeInsets.only(top: 0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 6, offset: const Offset(0, 4))
                    ],
                  ),
                  child: hasImage
                      ? CachedNetworkImage(
                          imageUrl: item['image_url'],
                          fit: BoxFit.contain,
                          placeholder: (_, __) => const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          errorWidget: (_, __, ___) =>
                              const Icon(Icons.broken_image, size: 40),
                        )
                      : Opacity(
                          opacity: 0.3,
                          child: Icon(Icons.checkroom, size: 50, color: Colors.brown.shade200),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
