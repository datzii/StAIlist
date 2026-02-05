import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../config/config.dart';
import '../../services/wardrobe_api.dart';
import '../try_on/processing_screen_try_on.dart';

class SocialScreen extends StatefulWidget {
  const SocialScreen({super.key});

  @override
  State<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends State<SocialScreen> {
  List<Map<String, dynamic>> _friends = [];
  Map<String, List<Map<String, dynamic>>> _friendsWardrobes = {};
  Map<String, bool> _loadingWardrobes = {};
  String? _selectedFriendId;

  // UUIDs requested
  static const String user1Id = '4ae1e23d-d419-41dc-a3de-bd54b199a15f';
  static const String user2Id = 'e25d8d53-6bd6-433e-8d1a-65634f9ce4b1';

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  void _loadFriends() {
    // Mocked friends with specific IDs
    setState(() {
      _friends = [
        {
          'id': user1Id,
          'name': 'Alex',
          'avatar_url': 'https://upload.wikimedia.org/wikipedia/commons/thumb/c/ca/Marilyn_Monroe%2C_Photoplay_1953.jpg/250px-Marilyn_Monroe%2C_Photoplay_1953.jpg',
          'wardrobe_count': 0, // Will be updated when loaded
        },
        {
          'id': user2Id,
          'name': 'Sam',
          'avatar_url': 'https://pbs.twimg.com/media/B338156CIAAABM_.jpg',
          'wardrobe_count': 0, // Will be updated when loaded
        },
      ];
    });
    
    // Load wardrobes for all friends (mocked for now)
    for (final friend in _friends) {
      _loadFriendWardrobe(friend['id'] as String);
    }
  }

  Future<void> _loadFriendWardrobe(String friendId) async {
    setState(() {
      _loadingWardrobes[friendId] = true;
    });

    try {
      // Fetch actual wardrobe from API using the friend's ID
      final wardrobe = await WardrobeApi.fetchWardrobe(friendId);
      
      if (mounted) {
        setState(() {
          _friendsWardrobes[friendId] = wardrobe;
          _loadingWardrobes[friendId] = false;
          
          // Update wardrobe count
          final friendIndex = _friends.indexWhere((f) => f['id'] == friendId);
          if (friendIndex != -1) {
            _friends[friendIndex]['wardrobe_count'] = wardrobe.length;
          }
        });
      }
    } catch (e) {
      debugPrint("❌ Failed to load wardrobe for friend $friendId: $e");
      // Fallback to empty list or handle error gracefully
      // For now, we will just show empty if it fails, or you could keep the mock as emergency fallback
      // But the user explicitly asked for "actual wardrobe", so we should try to show that.
      if (mounted) {
        setState(() {
          _loadingWardrobes[friendId] = false;
          _friendsWardrobes[friendId] = []; // Show empty on error to avoid confusion with mock data
        });
      }
    }
  }


  void _onFriendSelected(String friendId) {
    setState(() {
      _selectedFriendId = _selectedFriendId == friendId ? null : friendId;
    });
  }

  void _onTryOnFriendItem(Map<String, dynamic> item, String friendId) {
    final friend = _friends.firstWhere((f) => f['id'] == friendId);
    final friendName = friend['name'] as String;
    
    // Show confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.checkroom, color: AppColors.primaryLime, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                "Try On ${friendName}'s Item",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          "Try on this item from ${friendName}'s wardrobe? You'll see how it looks on your avatar!",
          style: TextStyle(color: Colors.grey[300], fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Cancel",
              style: TextStyle(color: Colors.grey[400]),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _navigateToTryOn([item]);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLime,
              foregroundColor: Colors.black,
            ),
            child: const Text("Try On"),
          ),
        ],
      ),
    );
  }

  void _navigateToTryOn(List<Map<String, dynamic>> items) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProcessingScreen(
          selectedItems: items
              .map((e) => e['internal_image_url'] as String? ?? e['image_url'] as String)
              .toList(),
          selectedItemIds: items.map((e) => e['id'] as String).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _friends.isEmpty
                  ? _buildEmptyState()
                  : _buildFriendsList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryLime.withOpacity(0.15),
            AppColors.surfaceDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.05)),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryLime,
                  AppColors.primaryLime.withOpacity(0.7),
                ],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryLime.withOpacity(0.4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: const Icon(
              Icons.people,
              color: Colors.black,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Social Wardrobes",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${_friends.length} friends • Share & discover style together",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[400],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primaryLime.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_outline,
              size: 64,
              color: AppColors.primaryLime,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "No friends yet",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[300],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Add friends to share wardrobes",
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _friends.length,
      itemBuilder: (context, index) {
        final friend = _friends[index];
        final friendId = friend['id'] as String;
        final isExpanded = _selectedFriendId == friendId;
        final wardrobe = _friendsWardrobes[friendId] ?? [];
        final isLoading = _loadingWardrobes[friendId] == true;

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isExpanded
                  ? AppColors.primaryLime.withOpacity(0.5)
                  : Colors.white.withOpacity(0.05),
              width: isExpanded ? 2 : 1,
            ),
            boxShadow: isExpanded
                ? [
                    BoxShadow(
                      color: AppColors.primaryLime.withOpacity(0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              // Friend header
              GestureDetector(
                onTap: () => _onFriendSelected(friendId),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      // Avatar
                      Hero(
                        tag: 'friend_avatar_$friendId',
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryLime,
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryLime.withOpacity(0.3),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: friend['avatar_url'] as String,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                color: Colors.grey[800],
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primaryLime,
                                  ),
                                ),
                              ),
                              errorWidget: (_, __, ___) => Container(
                                color: Colors.grey[800],
                                child: const Icon(
                                  Icons.person,
                                  color: Colors.grey,
                                  size: 30,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Friend info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              friend['name'] as String,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.checkroom,
                                  size: 14,
                                  color: Colors.grey[500],
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isLoading
                                      ? "Loading..."
                                      : "${wardrobe.length} items",
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[400],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Expand icon
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isExpanded
                              ? AppColors.primaryLime.withOpacity(0.2)
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          color: isExpanded
                              ? AppColors.primaryLime
                              : Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              // Wardrobe items (expanded)
              if (isExpanded)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: isLoading
                      ? Container(
                          padding: const EdgeInsets.all(40),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primaryLime,
                            ),
                          ),
                        )
                      : wardrobe.isEmpty
                          ? Container(
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.inventory_2_outlined,
                                    size: 48,
                                    color: Colors.grey[600],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    "${friend['name']} hasn't added any items yet",
                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : _buildWardrobeGrid(wardrobe, friendId),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWardrobeGrid(List<Map<String, dynamic>> wardrobe, String friendId) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.75,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: wardrobe.length,
      itemBuilder: (context, index) {
        final item = wardrobe[index];
        return _buildWardrobeItem(item, friendId);
      },
    );
  }

  Widget _buildWardrobeItem(Map<String, dynamic> item, String friendId) {
    final imageUrl = item['image_url'] as String?;
    final type = item['type'] as String? ?? 'item';

    return GestureDetector(
      onTap: () => _onTryOnFriendItem(item, friendId),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.primaryLime.withOpacity(0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Item image
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: (_, __) => Container(
                        color: Colors.grey[200],
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 1),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: Colors.grey[200],
                        child: const Icon(
                          Icons.checkroom,
                          color: Colors.grey,
                          size: 32,
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.grey[200],
                      child: const Icon(
                        Icons.checkroom,
                        color: Colors.grey,
                        size: 32,
                      ),
                    ),
            ),
            
            // Try On overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.7),
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLime,
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(14),
                          bottomRight: Radius.circular(14),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.checkroom,
                            color: Colors.black,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Try On",
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Type badge (top left)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  type.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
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
