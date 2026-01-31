import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../config/config.dart';
import '../../services/analytics_service.dart';
import '../../services/local_auth_storage.dart';
import '../../services/local_storage_wardrobe.dart' show LocalWardrobeStorage;
import '../../services/local_storage_wardrobe.dart';
import '../../widgets/multi_segment_cirlce.dart';
import '../../widgets/wardrobe.dart';
import '../welcome/welcome_screen.dart';
import 'add_avatar_screen.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onWardrobeChanged;

  const DashboardScreen({super.key, this.onWardrobeChanged});
  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  String? _avatarUrl;
  bool _loadingAvatar = true;
  List<Map<String, dynamic>> _wardrobe = [];
  bool _loadingWardrobe = true;
  
  final GlobalKey<InteractiveWardrobeState> _wardrobeKey = GlobalKey<InteractiveWardrobeState>();

  @override
  void initState() {
    super.initState();
    _loadAvatar();
    _loadWardrobe();
  }

  Future<void> reloadWardrobe() async {
    await _loadWardrobe();
    _wardrobeKey.currentState?.reloadCount();
  }

  Future<void> _onAvatarActionSelected(_AvatarAction action) async {
    switch (action) {
      case _AvatarAction.changePhoto:
        await _openCameraForAvatar();
        break;
      case _AvatarAction.logout:
        await _logOut();
        break;
    }
  }

  Future<void> _logOut() async {
    // Optional: confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Log Out"),
        content: const Text("Are you sure you want to Log Out?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              "Log Out",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Clear local data
    await LocalAuthStorage.clear();
    await LocalWardrobeStorage.clear(); 

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }


  Future<void> _openCameraForAvatar() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const AddAvatarScreen(),
      ),
    );

    if (result != null && mounted) {
      await LocalWardrobeStorage.saveAvatar(result);
      _loadAvatar(); // refresca el avatar
    }
  }

  Future<void> _loadWardrobe() async {
    final data = await LocalWardrobeStorage.loadWardrobe();

    if (!mounted) return;

    setState(() {
      _wardrobe = data ?? [];
      _loadingWardrobe = false;
    });

    widget.onWardrobeChanged?.call();
  }

  Future<void> _loadAvatar() async {
    final avatar = await LocalWardrobeStorage.loadAvatar();

    if (!mounted) return;

    setState(() {
      _avatarUrl = avatar;
      _loadingAvatar = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------------- HEADER ----------------
            Row(
              children: [
                _buildAvatar(),
                const SizedBox(width: 30),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "Mi Armario",
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primaryLime),
                    ),
                    Text(
                      "Dashboard & Analytics",
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),

                const Spacer(),
              ],
            ),

            const SizedBox(height: 24),

            const SizedBox(height: 24),

            InteractiveWardrobe(key: _wardrobeKey),

            const SizedBox(height: 24),

            // ---------------- ANALYTICS ----------------
            Text(
              "ANALYTICS",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            if (_loadingWardrobe)
              const Center(child: CircularProgressIndicator())
            else
              Column(
                children: [
                  _buildAnalyticsCard(title: "Colors", attributeKey: "color"),
                  const SizedBox(height: 16),
                  _buildAnalyticsCard(title: "Clothing", attributeKey: "type"),
                  const SizedBox(height: 16),
                  _buildAnalyticsCard(title: "Seasons", attributeKey: "season"),
                  const SizedBox(height: 16),
                  _buildAnalyticsCard(title: "Materials", attributeKey: "material"),
                ],
              ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  // ---------------- AVATAR WIDGET ----------------
  Widget _buildAvatar() {
    return PopupMenuButton<_AvatarAction>(
      offset: const Offset(0, 50),
      onSelected: _onAvatarActionSelected,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
      ),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: _AvatarAction.changePhoto,
          child: Row(
            children: [
              Icon(Icons.camera_alt, size: 18),
              SizedBox(width: 8),
              Text("Change Avatar"),
            ],
          ),
        ),
        const PopupMenuItem(
          value: _AvatarAction.logout,
          child: Row(
            children: [
              Icon(Icons.logout, size: 18, color: Colors.red),
              SizedBox(width: 8),
              Text(
                "Log Out",
                style: TextStyle(color: Colors.red),
              ),
            ],
          ),
        ),
      ],
      child: _buildAvatarContent(),
    );
  }


  Widget _buildAvatarContent() {
    if (_loadingAvatar) {
      return SizedBox(
        width: 72,
        height: 100,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (_avatarUrl == null || _avatarUrl!.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12), // Rounded but not circular
        child: Container(
          width: 72,
          height: 100,
          color: Colors.grey[300],
          child: Icon(Icons.person, size: 40),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: _avatarUrl!,
        memCacheHeight: 300,
        memCacheWidth: 200,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        width: 72,
        height: 100,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          width: 72,
          height: 100,
          color: Colors.grey[300],
          child: const Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          width: 72,
          height: 100,
          color: Colors.grey[300],
          child: const Icon(Icons.person, size: 40),
        ),
      ),
    );

  }



  Widget _buildAnalyticsCard({
    required String title,
    required String attributeKey,
  }) {
    final rawStats = calculatePercentages(_wardrobe, attributeKey);
    final stats = topEightWithOther(rawStats);

    final sorted = stats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      width: double.infinity, // Give it a fixed width so they fit side-by-side
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column( // New Column to put title on top
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 16),
          Row( // Your original Row (Circle + Legend)
            children: [
              MultiSegmentCircle(
                data: stats,
                size: 60, // Reduced size slightly to fit side-by-side better
                strokeWidth: 8,
              ),
              const SizedBox(width: 12),
              // Legend
              Expanded(
                child: Wrap(
                  spacing: 12,     // horizontal space between items
                  runSpacing: 8,   // vertical space between rows
                  children: sorted.map((e) {
                    return SizedBox(
                      width: 90, // 3 items per row (adjust if needed)
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 4,
                            backgroundColor: colorForCategory(e.key),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              "${e.key} ${(e.value * 100).toStringAsFixed(0)}%",
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _AvatarAction {
    changePhoto,
    logout,
}