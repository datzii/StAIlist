import 'dart:async';

import 'package:flutter/material.dart';
import '../../services/local_auth_storage.dart';
import '../../services/local_storage_wardrobe.dart';
import '../../services/wardrobe_api.dart';
import '../navigation_tab.dart';
import 'log_in_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _loading = false;

  Future<void> _bootstrapApp() async {
    setState(() => _loading = true);

    try {
      final userId = await LocalAuthStorage.getUserId();
      if (userId == null) throw Exception("Not authenticated");

      final wardrobe = await WardrobeApi.fetchWardrobe(userId);
      final avatar = await WardrobeApi.fetchAvatar(userId);
      final outfits = await WardrobeApi.fetchOutfits(userId);

      debugPrint("Wardrobe loaded");
      debugPrint("Avatar loaded");
      debugPrint("Outfits loaded");

      await LocalWardrobeStorage.saveWardrobe(wardrobe);
      await LocalWardrobeStorage.saveAvatar(avatar);
      await LocalWardrobeStorage.saveOutfits(outfits);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
      );

      unawaited(_warmUpDailyOutfits(userId));

    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _warmUpDailyOutfits(String userId) async {
    try {
      final result = await WardrobeApi.fetchDailyOutfits(userId);
      debugPrint("trying to fetch");
      if (result['status'] == 'completed') {
        final outfits =
            (result['recommendations'] as List<dynamic>)
                .map((e) => Map<String, dynamic>.from(e))
                .toList();

        await LocalWardrobeStorage.saveDailyOutfits(outfits);
        return;
      }

      if (result['status'] == 'failed') {
        return;
      }

      // computing → poll again
      Future.delayed(
        const Duration(seconds: 3),
        () => _warmUpDailyOutfits(userId),
      );
    } catch (_) {
      // swallow errors, this is background work
    }
  }


  @override
  void initState() {
    super.initState();
    _bootstrapApp();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 🌄 Background image
          Positioned.fill(
            child: Image.network(
              'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?q=80&w=1200&auto=format&fit=crop',
              fit: BoxFit.cover,
            ),
          ),

          // 🌑 Gradient overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.85),
                    Colors.black.withOpacity(0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // ✨ Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),

                  const Text(
                    "AI-Wardrobe",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Your personal AI stylist",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height: 40),

                  if (_loading)
                    const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  else ...[
                    // 🚀 Get Started
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const RegisterDetailsScreen()),
                          );
                        },
                        child: const Text(
                          "Get Started",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 🔑 Login
                    Center(
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                          );
                        },
                        child: const Text(
                          "Already have an account? Log in",
                          style: TextStyle(
                            color: Colors.white70,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
