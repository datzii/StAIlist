import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../config/config.dart' as Config;
import '../../services/wardrobe_api.dart';
import '../../services/local_auth_storage.dart';

class ProcessingScreen extends StatefulWidget {
  final List<String> selectedItems;
  final List<String> selectedItemIds;

  const ProcessingScreen({super.key, required this.selectedItems, required this.selectedItemIds});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _loading = true;
  Map<String, dynamic>? _outfit;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

    _generateOutfit(); // <--- hacemos la request aquí
  }

  Future<void> _generateOutfit() async {
    try {
      final outfit = await WardrobeApi.generateOutfit(
        userId: await LocalAuthStorage.getUserId() as String,
        selectedItems: widget.selectedItems,
        selectedItemIds: widget.selectedItemIds
      );
      if (!mounted) return;
      setState(() {
        _outfit = outfit;
        _loading = false;
      });
      
    } catch (e) {
      debugPrint("❌ Outfit generation failed: $e");
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildProcessingAnimation() {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 150,
          height: 150,
          child: CircularProgressIndicator(
            valueColor: const AlwaysStoppedAnimation<Color>(Config.AppColors.primaryLime),
            strokeWidth: 2,
          ),
        ),
        RotationTransition(
          turns: _controller,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
              gradient: SweepGradient(
                colors: [Colors.transparent, Config.AppColors.primaryLime.withOpacity(0.5), Colors.transparent],
              ),
            ),
          ),
        ),
        const Icon(Icons.auto_awesome, color: Colors.white, size: 40),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.3,
              child: CachedNetworkImage(
                imageUrl:
                    "https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?q=80&w=1000",
                fit: BoxFit.cover,
                fadeInDuration: Duration.zero,
                fadeOutDuration: Duration.zero,
              ),
            ),
          ),
          Center(
            child: _loading
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildProcessingAnimation(),
                      const SizedBox(height: 40),
                      const Text(
                        "Processing your outfit...",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CachedNetworkImage(
                        imageUrl: _outfit!['image_url'],
                        height: 400,
                        fit: BoxFit.contain,
                        placeholder: (context, url) => const SizedBox(
                          height: 400,
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Config.AppColors.primaryLime,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => const Icon(
                          Icons.broken_image,
                          color: Colors.white54,
                          size: 64,
                        ),
                        fadeInDuration: Duration.zero,
                        fadeOutDuration: Duration.zero,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        "Occasion: ${_outfit!['occasion']}",
                        style: const TextStyle(color: Colors.white),
                      ),
                      Text(
                        "Weather: ${_outfit!['weather_context']}",
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.pop(context, {
                              ..._outfit!,
                              'accepted': false,
                            }),
                            child: const Text("Decline"),
                          ),
                          const SizedBox(width: 16),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context, {
                              ..._outfit!,
                              'accepted': true,
                            }),
                            child: const Text("Save Outfit"),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}