import 'package:flutter/material.dart';
import '../navigation_tab.dart';
import '../dashboard_wardrobe/add_avatar_screen.dart';
import '../../services/local_auth_storage.dart';
import '../../services/wardrobe_api.dart';
import '../../services/local_storage_wardrobe.dart';

class RegisterAvatarScreen extends StatelessWidget {
  const RegisterAvatarScreen({super.key});

  /// ✅ Fetch wardrobe/avatar/outfits and navigate to main screen
  void _finishRegistration(BuildContext context) async {
    final userId = await LocalAuthStorage.getUserId();
    if (userId == null) return;

    try {
      // Fetch all backend data
      final wardrobe = await WardrobeApi.fetchWardrobe(userId);
      final avatar = await WardrobeApi.fetchAvatar(userId);
      final outfits = await WardrobeApi.fetchOutfits(userId);

      // Save locally
      await LocalWardrobeStorage.saveWardrobe(wardrobe);
      await LocalWardrobeStorage.saveAvatar(avatar);
      await LocalWardrobeStorage.saveOutfits(outfits);

      // Navigate to main app
      if (!context.mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
      );
    } catch (e) {
      debugPrint("Failed to fetch wardrobe: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to load wardrobe.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add your avatar"),
        actions: [
          TextButton(
            onPressed: () => _finishRegistration(context),
            child: const Text("Skip"),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              icon: const Icon(Icons.camera_alt),
              label: const Text("Add Avatar"),
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddAvatarScreen(),
                  ),
                );

                if (result != null && context.mounted) {
                  _finishRegistration(context);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
