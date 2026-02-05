import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../config/config.dart';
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

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  bool _loading = false;

  // Animation controllers
  late AnimationController _gradientController;
  late AnimationController _floatingController;
  late AnimationController _fadeInController;
  late AnimationController _pulseController;

  // Animations
  late Animation<double> _fadeIn;
  late Animation<double> _slideUp;
  late Animation<double> _buttonFade;
  late Animation<double> _pulse;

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
    } catch (e) {
      setState(() => _loading = false);
      // if (mounted) {
      //   ScaffoldMessenger.of(context).showSnackBar(
      //     const SnackBar(
      //       content: Text('Failed to load wardrobe'),
      //       duration: Duration(seconds: 2),
      //       behavior: SnackBarBehavior.floating,
      //     ),
      //   );
      // }
    }
  }

  Future<void> _warmUpDailyOutfits(String userId) async {
    try {
      final result = await WardrobeApi.fetchDailyOutfits(userId);
      debugPrint("trying to fetch");
      if (result['status'] == 'completed') {
        final outfits = (result['recommendations'] as List<dynamic>)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        await LocalWardrobeStorage.saveDailyOutfits(outfits);
        return;
      }

      if (result['status'] == 'failed') {
        return;
      }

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

    // Gradient animation (slow continuous rotation)
    _gradientController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    )..repeat();

    // Floating elements animation
    _floatingController = AnimationController(
      duration: const Duration(seconds: 6),
      vsync: this,
    )..repeat(reverse: true);

    // Fade in animation
    _fadeInController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    // Pulse animation for logo
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _fadeIn = CurvedAnimation(
      parent: _fadeInController,
      curve: Curves.easeOutCubic,
    );

    _slideUp = Tween<double>(begin: 50, end: 0).animate(
      CurvedAnimation(
        parent: _fadeInController,
        curve: Curves.easeOutCubic,
      ),
    );

    _buttonFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _fadeInController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      ),
    );

    _pulse = Tween<double>(begin: 0.97, end: 1.03).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    _fadeInController.forward();
    _bootstrapApp();
  }

  @override
  void dispose() {
    _gradientController.dispose();
    _floatingController.dispose();
    _fadeInController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          // Animated gradient background
          AnimatedBuilder(
            animation: _gradientController,
            builder: (context, child) {
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(
                      math.cos(_gradientController.value * 2 * math.pi),
                      math.sin(_gradientController.value * 2 * math.pi),
                    ),
                    end: Alignment(
                      math.cos(
                          (_gradientController.value + 0.5) * 2 * math.pi),
                      math.sin(
                          (_gradientController.value + 0.5) * 2 * math.pi),
                    ),
                    colors: const [
                      Color(0xFF0D0714),
                      Color(0xFF1A0F26),
                      AppColors.backgroundDark,
                      Color(0xFF2A1540),
                      Color(0xFF0D0714),
                    ],
                    stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
                  ),
                ),
              );
            },
          ),

          // ✨ Floating orbs
          ..._buildFloatingOrbs(size),

          // 🔮 Mesh gradient overlay
          Positioned.fill(
            child: CustomPaint(
              painter: _MeshGradientPainter(
                animation: _gradientController,
              ),
            ),
          ),
          // 🌟 Grain texture overlay (procedural)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: GrainPainter(),
              ),
            ),
          ),
          // 📱 Main Content
          SafeArea(
            child: AnimatedBuilder(
              animation: _fadeIn,
              builder: (context, child) {
                return Opacity(
                  opacity: _fadeIn.value,
                  child: Transform.translate(
                    offset: Offset(0, _slideUp.value),
                    child: child,
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  children: [
                    const Spacer(flex: 2),

                    // 🎯 Logo & Icon
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _pulse.value,
                          child: child,
                        );
                      },
                      child: _buildLogo(),
                    ),

                    const SizedBox(height: 24),

                    // ✨ App Name with gradient
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [
                          Colors.white,
                          Color(0xFFE0C3FC),
                          AppColors.primaryLime,
                        ],
                        stops: [0.0, 0.6, 1.0],
                      ).createShader(bounds),
                      child: const Text(
                        "AI-Wardrobe",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                          height: 1.1,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // 💬 Tagline
                    Text(
                      "Your personal AI stylist",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // ⚡ Feature pills
                    _buildFeaturePills(),

                    const Spacer(flex: 3),

                    // 🚀 Buttons
                    AnimatedBuilder(
                      animation: _buttonFade,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _buttonFade.value,
                          child: child,
                        );
                      },
                      child: _loading
                          ? _buildLoadingIndicator()
                          : _buildButtons(),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            Color(0xFF9B4DCA),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.4),
            blurRadius: 40,
            spreadRadius: 5,
          ),
          BoxShadow(
            color: AppColors.primaryLime.withOpacity(0.2),
            blurRadius: 60,
            spreadRadius: 10,
          ),
        ],
      ),
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Hanger icon
            Icon(
              Icons.checkroom_rounded,
              size: 48,
              color: Colors.white.withOpacity(0.95),
            ),
            // AI sparkle
            Positioned(
              top: 18,
              right: 20,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryLime,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryLime.withOpacity(0.6),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  size: 10,
                  color: Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturePills() {
    final features = ['Smart', 'Personalized', 'Effortless'];

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: features.asMap().entries.map((entry) {
          final index = entry.key;
          final feature = entry.value;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withOpacity(0.15),
                  width: 1,
                ),
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.08),
                    Colors.white.withOpacity(0.02),
                  ],
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    index == 0
                        ? Icons.psychology_rounded
                        : index == 1
                            ? Icons.person_rounded
                            : Icons.touch_app_rounded,
                    size: 14,
                    color: AppColors.primaryLime.withOpacity(0.8),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    feature,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildButtons() {
    return Column(
      children: [
        // 🚀 Get Started (Primary CTA)
        Container(
          width: double.infinity,
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [
                AppColors.primaryLime,
                Color(0xFFBFE200),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryLime.withOpacity(0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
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
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Get Started",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 20),
              ],
            ),
          ),
        ),

        const SizedBox(height: 18),

        // 🔑 Login (Secondary)
        Container(
          width: double.infinity,
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1.5,
            ),
            color: Colors.white.withOpacity(0.05),
          ),
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: Text(
              "I already have an account",
              style: TextStyle(
                color: Colors.white.withOpacity(0.85),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingIndicator() {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.05),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.primaryLime.withOpacity(0.9),
                  ),
                ),
              ),
              Icon(
                Icons.checkroom_rounded,
                size: 20,
                color: Colors.white.withOpacity(0.7),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "Loading your wardrobe...",
          style: TextStyle(
            color: Colors.white.withOpacity(0.6),
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildFloatingOrbs(Size size) {
    return [
      // Large purple orb (top right)
      AnimatedBuilder(
        animation: _floatingController,
        builder: (context, child) {
          final offset = math.sin(_floatingController.value * math.pi) * 20;
          return Positioned(
            top: size.height * 0.08 + offset,
            right: -size.width * 0.2,
            child: child!,
          );
        },
        child: Container(
          width: size.width * 0.7,
          height: size.width * 0.7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.primary.withOpacity(0.4),
                AppColors.primary.withOpacity(0.0),
              ],
            ),
          ),
        ),
      ),

      // Lime accent orb (bottom left)
      AnimatedBuilder(
        animation: _floatingController,
        builder: (context, child) {
          final offset =
              math.cos(_floatingController.value * math.pi) * 25;
          return Positioned(
            bottom: size.height * 0.15 + offset,
            left: -size.width * 0.3,
            child: child!,
          );
        },
        child: Container(
          width: size.width * 0.6,
          height: size.width * 0.6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.primaryLime.withOpacity(0.15),
                AppColors.primaryLime.withOpacity(0.0),
              ],
            ),
          ),
        ),
      ),

      // Small accent orb (center)
      AnimatedBuilder(
        animation: _floatingController,
        builder: (context, child) {
          final offsetX =
              math.sin(_floatingController.value * 2 * math.pi) * 15;
          final offsetY =
              math.cos(_floatingController.value * 2 * math.pi) * 10;
          return Positioned(
            top: size.height * 0.35 + offsetY,
            left: size.width * 0.1 + offsetX,
            child: child!,
          );
        },
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                const Color(0xFF9B4DCA).withOpacity(0.5),
                const Color(0xFF9B4DCA).withOpacity(0.0),
              ],
            ),
          ),
        ),
      ),
    ];
  }
}

// Custom mesh gradient painter
class _MeshGradientPainter extends CustomPainter {
  final Animation<double> animation;

  _MeshGradientPainter({required this.animation}) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Draw subtle grid lines
    paint.color = Colors.white.withOpacity(0.02);
    paint.strokeWidth = 0.5;
    paint.style = PaintingStyle.stroke;

    const spacing = 60.0;
    final offset = (animation.value * spacing) % spacing;

    for (double x = offset; x < size.width; x += spacing) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
    }

    for (double y = offset; y < size.height; y += spacing) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MeshGradientPainter oldDelegate) => true;
}

class GrainPainter extends CustomPainter {
  final math.Random _rand = math.Random();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.04);

    for (int i = 0; i < size.width * size.height * 0.002; i++) {
      final x = _rand.nextDouble() * size.width;
      final y = _rand.nextDouble() * size.height;
      canvas.drawRect(Rect.fromLTWH(x, y, 1, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_) => true;
}