import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:frontend/screens/try_on/processing_screen_try_on.dart';

import '../../config/config.dart';
import '../../services/analytics_service.dart';
import '../../services/local_auth_storage.dart';
import '../../services/local_storage_wardrobe.dart' show LocalWardrobeStorage;
import '../../services/local_storage_wardrobe.dart';
import '../../services/wardrobe_api.dart';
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
  
  // OOTD State
  Map<String, dynamic>? _ootd;
  Map<String, dynamic>? _weather;
  bool _ootdLoading = true;
  
  // Analytics expansion state
  bool _showAllAnalytics = false;
  
  final GlobalKey<InteractiveWardrobeState> _wardrobeKey = GlobalKey<InteractiveWardrobeState>();

  @override
  void initState() {
    super.initState();
    _loadAvatar();
    _loadWardrobe();
    _loadOOTD();
  }
  
  Future<void> _loadOOTD() async {
  try {
    // Try local cache first
    final cached = await LocalWardrobeStorage.loadDailyOutfits();

    if (cached != null && cached.isNotEmpty) {
      if (!mounted) return;
      setState(() {
        _ootd = cached.first;
        _ootdLoading = false;
      });
      return;
    }

    // Fallback to backend if no cache
    final userId = await LocalAuthStorage.getUserId();
    if (userId == null) return;

    final result = await WardrobeApi.fetchDailyOutfits(userId);

    if (!mounted) return;

    if (result['status'] == 'completed') {
      final recommendations =
          (result['recommendations'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e))
              .toList();

      if (recommendations != null && recommendations.isNotEmpty) {
        await LocalWardrobeStorage.saveDailyOutfits(recommendations);
      }

      setState(() {
        _ootd = recommendations?.first;
        _ootdLoading = false;
      });
    } else if (result['status'] == 'computing') {
      Future.delayed(const Duration(seconds: 3), _loadOOTD);
    } else {
      setState(() => _ootdLoading = false);
    }
  } catch (e) {
    debugPrint("❌ Failed to load OOTD: $e");
    if (mounted) {
      setState(() => _ootdLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to load outfit of the day'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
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
                      "My Wardrobe",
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

            const SizedBox(height: 20),

            // Weather & OOTD Section
            _buildWeatherAndOOTD(),

            const SizedBox(height: 20),

            InteractiveWardrobe(key: _wardrobeKey),

            const SizedBox(height: 24),

            // ---------------- ANALYTICS ----------------
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withOpacity(0.3),
                        AppColors.primary.withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.insights_rounded,
                    color: AppColors.primaryLime,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Wardrobe Analytics",
              style: TextStyle(
                color: Colors.white,
                          fontSize: 18,
                fontWeight: FontWeight.bold,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        "${_wardrobe.length} items analyzed",
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Expand/Collapse button
                if (!_loadingWardrobe)
                  GestureDetector(
                    onTap: () => setState(() => _showAllAnalytics = !_showAllAnalytics),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _showAllAnalytics ? "Hide" : "See all",
                            style: TextStyle(
                              color: AppColors.primaryLime,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _showAllAnalytics 
                                ? Icons.keyboard_arrow_up_rounded 
                                : Icons.keyboard_arrow_down_rounded,
                            color: AppColors.primaryLime,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (_loadingWardrobe)
              Container(
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: AppColors.surfaceDark,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColors.primaryLime.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Analyzing your wardrobe...",
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              )
            else
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 300),
                crossFadeState: _showAllAnalytics 
                    ? CrossFadeState.showSecond 
                    : CrossFadeState.showFirst,
                firstChild: Column(
                children: [
                    // Show only the main dashboard (Color Palette)
                    _buildAnalyticsCard(title: "Color Palette", attributeKey: "color"),
                    const SizedBox(height: 12),
                    // Hint to see more
                    GestureDetector(
                      onTap: () => setState(() => _showAllAnalytics = true),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.08),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_chart_rounded,
                              color: Colors.grey[500],
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "View 3 more analytics",
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: Colors.grey[500],
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                secondChild: Column(
                  children: [
                    _buildAnalyticsCard(title: "Color Palette", attributeKey: "color"),
                  const SizedBox(height: 16),
                    _buildAnalyticsCard(title: "Clothing Types", attributeKey: "type"),
                  const SizedBox(height: 16),
                    _buildAnalyticsCard(title: "Seasonal Mix", attributeKey: "season"),
                  const SizedBox(height: 16),
                  _buildAnalyticsCard(title: "Materials", attributeKey: "material"),
                    const SizedBox(height: 12),
                    // Collapse button
                    GestureDetector(
                      onTap: () => setState(() => _showAllAnalytics = false),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.08),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.keyboard_arrow_up_rounded,
                              color: Colors.grey[500],
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "Show less",
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            
            const SizedBox(height: 32),
            
            // ---------------- SECTION SEPARATOR ----------------
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            Colors.grey[700]!,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF4CAF50).withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.eco_rounded,
                            color: const Color(0xFF4CAF50),
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "Sustainability",
                            style: TextStyle(
                              color: const Color(0xFF4CAF50),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.grey[700]!,
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // ---------------- FORGOTTEN ITEMS (SUSTAINABILITY) ----------------
            _buildForgottenItemsSection(),
            
            const SizedBox(height: 32),
            
            // ---------------- AI RECOMMENDED ITEMS ----------------
            _buildAIRecommendedItemsSection(),
            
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

    if (sorted.isEmpty) {
      return const SizedBox.shrink();
    }

    // Get icon and accent color for this category type
    final categoryIcon = _getCategoryIcon(attributeKey);
    final accentColor = _getCategoryAccent(attributeKey);
    
    // Top item (dominant)
    final topItem = sorted.first;
    final topPercent = (topItem.value * 100).round();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withOpacity(0.08),
            AppColors.surfaceDark,
            AppColors.surfaceDark,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accentColor.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Row(
              children: [
                // Icon container
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    categoryIcon,
                    color: accentColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                // Title and items count
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "${sorted.length} categories",
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Dominant badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: colorForCategory(topItem.key).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: colorForCategory(topItem.key).withOpacity(0.4),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colorForCategory(topItem.key),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "${_capitalize(topItem.key)} $topPercent%",
                        style: TextStyle(
                          color: colorForCategory(topItem.key),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Progress bars
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              children: sorted.take(5).map((entry) {
                final percent = (entry.value * 100).round();
                final color = colorForCategory(entry.key);
                final isTop = entry.key == topItem.key;
                
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          // Color indicator
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(4),
                              boxShadow: isTop ? [
                                BoxShadow(
                                  color: color.withOpacity(0.4),
                                  blurRadius: 6,
                                  spreadRadius: 0,
                                ),
                              ] : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Label
                          Expanded(
                            child: Text(
                              _capitalize(entry.key),
                              style: TextStyle(
                                color: isTop ? Colors.white : Colors.grey[400],
                                fontSize: 13,
                                fontWeight: isTop ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ),
                          // Percentage
                          Text(
                            "$percent%",
                            style: TextStyle(
                              color: isTop ? color : Colors.grey[500],
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Progress bar
                      Container(
                        height: isTop ? 8 : 6,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: entry.value,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    color,
                                    color.withOpacity(0.7),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(4),
                                boxShadow: isTop ? [
                                  BoxShadow(
                                    color: color.withOpacity(0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ] : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          
          // Show more if there are more than 5 items
          if (sorted.length > 5) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Mini dots for remaining items
                  ...sorted.skip(5).take(4).map((entry) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colorForCategory(entry.key),
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  }),
                  const SizedBox(width: 8),
                  Text(
                    "+${sorted.length - 5} more",
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String attributeKey) {
    switch (attributeKey) {
      case 'color':
        return Icons.palette_outlined;
      case 'type':
        return Icons.checkroom_outlined;
      case 'season':
        return Icons.wb_sunny_outlined;
      case 'material':
        return Icons.texture_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  Color _getCategoryAccent(String attributeKey) {
    switch (attributeKey) {
      case 'color':
        return const Color(0xFFE040FB); // Pink/Magenta
      case 'type':
        return AppColors.primaryLime;
      case 'season':
        return const Color(0xFFFFB74D); // Amber
      case 'material':
        return const Color(0xFF64B5F6); // Light Blue
      default:
        return AppColors.primary;
    }
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  // ---------------- WEATHER & OOTD ----------------
  Widget _buildWeatherAndOOTD() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryLime.withOpacity(0.1),
            AppColors.surfaceDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryLime.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Weather Row
          _buildWeatherRow(),
          
          if (_ootdLoading) ...[
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryLime,
                    ),
                  ),
                  const SizedBox(height: 8),
          Text(
                    "Creating your Outfit of the Day...",
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ] else if (_ootd != null) ...[
            const SizedBox(height: 12),
            Divider(color: Colors.grey[800]),
            const SizedBox(height: 12),
            _buildOOTDPreview(),
          ] else ...[
            const SizedBox(height: 12),
            Center(
              child: Text(
                "Add more clothes to get outfit recommendations!",
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }
  
  Widget _buildWeatherRow() {
    // Mocked weather for Barcelona if not available from API
    final weather = _weather ?? {
      'temp': 14,
      'condition': 'sunny',
      'city': 'Barcelona',
      'description': 'Clear skies, pleasant day',
    };
    
    final temp = weather['temp'];
    final condition = weather['condition'] as String? ?? 'sunny';
    final city = weather['city'] as String? ?? 'Barcelona';
    final description = weather['description'] as String? ?? '';
    
    IconData weatherIcon;
    Color iconColor;
    switch (condition) {
      case 'sunny':
        weatherIcon = Icons.wb_sunny;
        iconColor = Colors.amber;
        break;
      case 'partly_cloudy':
        weatherIcon = Icons.cloud;
        iconColor = Colors.blueGrey;
        break;
      case 'cloudy':
        weatherIcon = Icons.cloud_queue;
        iconColor = Colors.grey;
        break;
      case 'rainy':
        weatherIcon = Icons.umbrella;
        iconColor = Colors.blue;
        break;
      default:
        weatherIcon = Icons.wb_sunny_outlined;
        iconColor = Colors.amber;
    }
    
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(weatherIcon, color: iconColor, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    "$temp°C",
            style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
              color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    city,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
              Text(
                description,
                style: TextStyle(
              fontSize: 12,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
        ),
        // OOTD Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primaryLime,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome, size: 12, color: Colors.black),
              SizedBox(width: 4),
              Text(
                "OOTD",
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 10,
              fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildOOTDPreview() {
    final title = _ootd!['title'] ?? 'Outfit of the Day';
    final description = _ootd!['description'] ?? '';
    final items = _ootd!['items'] as List? ?? [];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[400],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 12),
        
        // Items preview
        SizedBox(
          height: 70,
          child: Row(
            children: [
              Expanded(
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Container(
                      width: 56,
                      height: 56,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.primaryLime.withOpacity(0.5),
                          width: 1.5,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: item['image_url'] != null
                            ? CachedNetworkImage(
                                imageUrl: item['image_url'],
                                fit: BoxFit.contain,
                                placeholder: (_, __) => const Center(
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 1),
                                  ),
                                ),
                                errorWidget: (_, __, ___) => const Icon(
                                  Icons.checkroom,
                                  color: Colors.grey,
                                  size: 20,
                                ),
                              )
                            : const Icon(Icons.checkroom, color: Colors.grey, size: 20),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              // Try On Button (Mocked - disabled)
              GestureDetector(
                                onTap: () => _onTryOnOOTD(items),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLime,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryLime.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.checkroom, color: Colors.black, size: 18),
                      SizedBox(width: 6),
                      Text(
                        "Try On",
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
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
  
  void _onTryOnOOTD(List<dynamic> items) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProcessingScreen(
          selectedItems: items.map((e) => e['internal_image_url'] as String).toList(),
          selectedItemIds: items.map((e) => e['id'] as String).toList(),
        ),
      ),
    );
  }
  
  void _showMockedTryOnMessage() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryLime.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: AppColors.primaryLime,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "Try On Feature",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primaryLime.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.primaryLime.withOpacity(0.3),
                ),
              ),
              child: const Icon(
                Icons.checkroom,
                color: AppColors.primaryLime,
                size: 48,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "This feature is coming soon!",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              "You'll be able to try on recommended items and see how they look with your current wardrobe before purchasing.",
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 13,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Got it",
              style: TextStyle(
                color: AppColors.primaryLime,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  // ---------------- FORGOTTEN ITEMS (SUSTAINABILITY) ----------------
  List<Map<String, dynamic>> _getForgottenItems() {
    if (_wardrobe.isEmpty) return [];
    
    // Mock: randomly select 2-4 items as "forgotten"
    final shuffled = List<Map<String, dynamic>>.from(_wardrobe)..shuffle();
    final count = (_wardrobe.length >= 2) ? 2 : _wardrobe.length;
    return shuffled.take(count).toList();
  }
  
  Widget _buildForgottenItemsSection() {
    final forgottenItems = _getForgottenItems();
    
    if (forgottenItems.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1a3a2a),
            AppColors.surfaceDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFF4CAF50).withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with eco icon
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.eco,
                  color: Color(0xFF4CAF50),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Forgotten Pieces",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      "Give your clothes a second life",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ),
              // Sustainability badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.recycling, size: 12, color: Colors.white),
                    SizedBox(width: 4),
                    Text(
                      "ECO",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Impactful statistic
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF4CAF50).withOpacity(0.2),
              ),
            ),
            child: Row(
            children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFFFB74D),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[300],
                        height: 1.4,
                      ),
                      children: const [
                        TextSpan(
                          text: "92 million tons ",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFFB74D),
                          ),
                        ),
                        TextSpan(
                          text: "of clothing end up in landfills every year. Your wardrobe can make a difference.",
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Section subtitle
          Text(
            "These items haven't been worn in a while:",
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[400],
              fontWeight: FontWeight.w500,
            ),
          ),
          
          const SizedBox(height: 12),
          
          // Forgotten items grid
          SizedBox(
            height: 90,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: forgottenItems.length,
              itemBuilder: (context, index) {
                final item = forgottenItems[index];
                final imageUrl = item['image_url'] as String?;
                final type = item['type'] as String? ?? 'Item';
                final daysAgo = 30 + (index * 15); // Mock days since last worn
                
                return Container(
                  width: 80,
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF4CAF50).withOpacity(0.4),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4CAF50).withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Stack(
                            children: [
                              if (imageUrl != null)
                                CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  fit: BoxFit.contain,
                                  width: 64,
                                  height: 64,
                                  placeholder: (_, __) => const Center(
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 1),
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => const Icon(
                                    Icons.checkroom,
                                    color: Colors.grey,
                                    size: 24,
                                  ),
                                )
                              else
                                const Icon(Icons.checkroom, color: Colors.grey, size: 24),
                              // Days badge
                              Positioned(
                                top: 4,
                                right: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    "${daysAgo}d",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        type,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey[400],
                        ),
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Sustainability message
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.favorite,
                  color: Color(0xFF4CAF50),
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Sharing is caring. A shared wardrobe reduces fashion's carbon footprint by up to 30%.",
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[300],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Action buttons
          Row(
            children: [
              // Sell button
              Expanded(
                child: GestureDetector(
                  onTap: () => _showSustainabilityAction("sell"),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF66BB6A), Color(0xFF43A047)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4CAF50).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.sell, color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text(
                          "Sell Second-Hand",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              
              const SizedBox(width: 12),
              
              // Share button
              Expanded(
                child: GestureDetector(
                  onTap: () => _showSustainabilityAction("share"),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF4CAF50),
                        width: 2,
                      ),
                    ),
                      child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                        const Icon(Icons.people, color: Color(0xFF4CAF50), size: 18),
                        const SizedBox(width: 8),
                        const Text(
                          "Share with Friends",
                          style: TextStyle(
                            color: Color(0xFF4CAF50),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          // Impact counter (mocked)
          Center(
            child: Text(
              "🌱 You've helped save 2.3 kg of CO₂ this month",
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[500],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  void _showSustainabilityAction(String action) {
    final isShare = action == "share";
    
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[600],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isShare ? Icons.people : Icons.storefront,
                color: const Color(0xFF4CAF50),
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isShare ? "Share Your Wardrobe" : "Sell Second-Hand",
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isShare 
                  ? "Connect with friends and family to share clothes you no longer wear. Building a circular fashion community starts with you!"
                  : "List your forgotten pieces on sustainable marketplaces. Your pre-loved items can find a new home and reduce textile waste.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[400],
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                child: Text(
                  "Coming Soon 🌿",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Join the sustainable fashion movement",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
  
  // ---------------- AI RECOMMENDED ITEMS ----------------
  List<Map<String, dynamic>> _getAIRecommendedItems() {
    // Mocked recommended items based on wardrobe analysis
    return [
      {
        'id': 'rec_1',
        'name': 'Classic Black Trousers',
        'type': 'pants',
        'image_url': 'https://static.zara.net/assets/public/8856/6a18/a37f42bea465/47ba3ce51556/04337999800-e1/04337999800-e1.jpg?ts=1753725354176&w=1280',
        'store': 'Zara',
        'price': 29.99,
        'currency': '€',
        'reason': 'You don\'t have any black pants in your wardrobe. An essential basic that goes with everything.',
        'color': 'black',
        'material': 'cotton',
      },
      {
        'id': 'rec_2',
        'name': 'White Linen Shirt',
        'type': 'shirt',
        'image_url': 'https://images.squarespace-cdn.com/content/v1/57baef93cd0f68daca6084ae/facc3240-5ebf-41cc-9421-87eaf1221a76/unnamed+%283%29.png',
        'store': 'Mango',
        'price': 35.90,
        'currency': '€',
        'reason': 'Your wardrobe needs more white clothes. This linen shirt is perfect for summer and goes well with your beige pants.',
        'color': 'white',
        'material': 'linen',
      },
    ];
  }
  
  Widget _buildAIRecommendedItemsSection() {
    final recommendedItems = _getAIRecommendedItems();
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryLime.withOpacity(0.15),
            AppColors.surfaceDark,
            AppColors.surfaceDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.primaryLime.withOpacity(0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryLime.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with AI badge
          Row(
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
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.black,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          "AI Style Recommendations",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLime,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            "NEW",
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Clothes that complete your wardrobe perfectly",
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
          
          const SizedBox(height: 24),
          
          // Recommended items
          ...recommendedItems.map((item) => _buildRecommendedItemCard(item)),
          
          const SizedBox(height: 20),
          
          // CTA Button
          GestureDetector(
            onTap: () => _showAISuggestedOutfits(recommendedItems),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryLime,
                    AppColors.primaryLime.withOpacity(0.8),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryLime.withOpacity(0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.visibility, color: Colors.black, size: 22),
                  SizedBox(width: 10),
                  Text(
                    "View AI Suggested Outfits",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, color: Colors.black, size: 20),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 12),
          
          // Feature highlight
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.primaryLime.withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.psychology,
                  color: AppColors.primaryLime,
                  size: 20,
                ),
                const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                    "✨ Try on these clothes to see how they look. The AI shows you complete outfits by combining your current wardrobe.",
                              style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[300],
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildRecommendedItemCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.08),
        ),
      ),
      child: Column(
        children: [
          // Image and info row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Item image
              Container(
                width: 100,
                height: 130,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                  ),
                  border: Border.all(
                    color: AppColors.primaryLime.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    bottomLeft: Radius.circular(18),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: item['image_url'],
                    fit: BoxFit.contain,
                    placeholder: (_, __) => const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    errorWidget: (_, __, ___) => const Icon(
                      Icons.checkroom,
                      color: Colors.grey,
                      size: 40,
                    ),
                  ),
                ),
              ),
              
              // Item details
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Store badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLime.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item['store'],
                          style: const TextStyle(
                            color: AppColors.primaryLime,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      // Item name
                      Text(
                        item['name'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      
                      // Price
                      Row(
                        children: [
                          Text(
                            "${item['price']}${item['currency']}",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryLime,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            item['type'],
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          // Reason divider
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  Colors.white.withOpacity(0.1),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          
          // AI reason
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLime.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lightbulb_outline,
                    color: AppColors.primaryLime,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Why do you need it?",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                                color: Colors.grey[400],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item['reason'],
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  void _showAISuggestedOutfits(List<Map<String, dynamic>> recommendedItems) {
    // Mocked outfits that combine the recommended items with user's wardrobe
    final mockedOutfits = [
      {
        'title': 'Casual Elegance',
        'description': 'Perfect for everyday',
        'items': [
          ..._wardrobe.skip(2).take(1).map((item) => {
            'id': item['id'],
            'image_url': item['image_url'],
            'internal_image_url': item['internal_image_url'],
          }),
          {
            'id': recommendedItems[0]['id'],
            'image_url': recommendedItems[0]['image_url'],
            'internal_image_url': recommendedItems[0]['image_url'], // Mocked
            'is_recommended': true,
            'store': recommendedItems[0]['store'],
            'price': recommendedItems[0]['price'],
          },
        ],
      },
      {
        'title': 'Summer Fresh',
        'description': 'Ideal for hot days',
        'items': [
          ..._wardrobe.take(1).map((item) => {
            'id': item['id'],
            'image_url': item['image_url'],
            'internal_image_url': item['internal_image_url'],
          }),
          {
            'id': recommendedItems[1]['id'],
            'image_url': recommendedItems[1]['image_url'],
            'internal_image_url': recommendedItems[1]['image_url'], // Mocked
            'is_recommended': true,
            'store': recommendedItems[1]['store'],
            'price': recommendedItems[1]['price'],
          },
        ],
      },
    ];
    
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.backgroundDark,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(28),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[600],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 28),
            
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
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
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Colors.black,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "AI Suggested Outfits",
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        "Combine the recommended clothes with your wardrobe",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 28),
            
            // Outfits list
            Expanded(
              child: ListView.builder(
                itemCount: mockedOutfits.length,
                itemBuilder: (context, index) {
                  final outfit = mockedOutfits[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.primaryLime.withOpacity(0.3),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryLime.withOpacity(0.1),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    outfit['title'] as String,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    outfit['description'] as String,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Try On button (Mocked - disabled)
                            GestureDetector(
                              onTap: () => _showMockedTryOnMessage(),
                              child: Opacity(
                                opacity: 0.6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[700],
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.checkroom, color: Colors.white, size: 20),
                                      SizedBox(width: 8),
                                      Text(
                                        "Try On",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        
                        // Items preview
                        SizedBox(
                          height: 120,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: (outfit['items'] as List).length,
                            itemBuilder: (context, itemIndex) {
                              final itemsList = outfit['items'] as List;
                              final item = itemsList[itemIndex] as Map<String, dynamic>;
                              final isRecommended = item['is_recommended'] == true;
                              
                              return Container(
                                width: 90,
                                margin: const EdgeInsets.only(right: 12),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Stack(
                                      children: [
                                        Container(
                                          width: 80,
                                          height: 80,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(
                                              color: isRecommended
                                                  ? AppColors.primaryLime
                                                  : Colors.white.withOpacity(0.2),
                                              width: isRecommended ? 3 : 1.5,
                                            ),
                                            boxShadow: isRecommended ? [
                                              BoxShadow(
                                                color: AppColors.primaryLime.withOpacity(0.3),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ] : null,
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(14),
                                            child: CachedNetworkImage(
                                              imageUrl: item['image_url'],
                                              fit: BoxFit.contain,
                                              placeholder: (_, __) => const Center(
                                                child: SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child: CircularProgressIndicator(strokeWidth: 2),
                                                ),
                                              ),
                                              errorWidget: (_, __, ___) => const Icon(
                                                Icons.checkroom,
                                                color: Colors.grey,
                                                size: 28,
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (isRecommended)
                                          Positioned(
                                            top: -6,
                                            right: -6,
                                            child: Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(
                                                color: AppColors.primaryLime,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.black,
                                                  width: 2,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: AppColors.primaryLime.withOpacity(0.5),
                                                    blurRadius: 6,
                                                  ),
                                                ],
                                              ),
                                              child: const Icon(
                                                Icons.add_shopping_cart,
                                                color: Colors.black,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    if (isRecommended) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryLime.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          "${(item['price'] as num).toStringAsFixed(2)}€",
                                          style: const TextStyle(
                                            color: AppColors.primaryLime,
                                fontSize: 11,
                                            fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                                    ],
                        ],
                      ),
                    );
                            },
                ),
              ),
            ],
                    ),
                  );
                },
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Info banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primaryLime.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primaryLime.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.primaryLime,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "The clothes marked with 🛒 are recommended. Try them on before buying them.",
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[300],
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _AvatarAction {
    changePhoto,
    logout,
}