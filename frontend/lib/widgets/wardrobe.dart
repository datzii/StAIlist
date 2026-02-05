import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'dart:ui';
import '../config/config.dart';
import '../screens/dashboard_wardrobe/dashboard_screen.dart';
import '../screens/dashboard_wardrobe/wardrobe_screen.dart';
import '../services/local_storage_wardrobe.dart';

class InteractiveWardrobe extends StatefulWidget {
  final VoidCallback? onTap;
  const InteractiveWardrobe({super.key, this.onTap});

  @override
  State<InteractiveWardrobe> createState() => InteractiveWardrobeState();
}

class InteractiveWardrobeState extends State<InteractiveWardrobe>
    with TickerProviderStateMixin {
  // ---- STATE ----
  int _totalItems = 0;
  bool _loadingCount = true;

  late AnimationController _doorController;
  late AnimationController _glowController;
  late AnimationController _pulseController;

  late Animation<double> _leftDoorAnimation;
  late Animation<double> _rightDoorAnimation;
  late Animation<double> _interiorFadeAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Door opening animation
    _doorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    // 3D perspective rotation for doors
    _leftDoorAnimation = Tween<double>(begin: 0, end: -math.pi / 2.5).animate(
      CurvedAnimation(
        parent: _doorController,
        curve: Curves.easeOutBack,
      ),
    );

    _rightDoorAnimation = Tween<double>(begin: 0, end: math.pi / 2.5).animate(
      CurvedAnimation(
        parent: _doorController,
        curve: Curves.easeOutBack,
      ),
    );

    _interiorFadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _doorController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
      ),
    );

    // Glow animation for the accent
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    // Pulse animation for the hint
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _loadWardrobeCount();
  }

  void reloadCount() {
    _loadWardrobeCount();
  }

  Future<void> _loadWardrobeCount() async {
    final wardrobe = await LocalWardrobeStorage.loadWardrobe();

    if (!mounted) return;

    setState(() {
      _totalItems = wardrobe?.length ?? 0;
      _loadingCount = false;
    });
  }

  @override
  void dispose() {
    _doorController.dispose();
    _glowController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _onTapWardrobe() async {
    await _doorController.forward();
    await Future.delayed(const Duration(milliseconds: 300));

    if (mounted) {
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const AllItemsScreen(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      ).then((dataChanged) {
        _doorController.reverse();
        _loadWardrobeCount();
        if (dataChanged == true) {
          if (context.mounted) {
            final dashboardState =
                context.findAncestorStateOfType<DashboardScreenState>();
            dashboardState?.reloadWardrobe();
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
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
                      Icons.door_sliding_rounded,
                      color: AppColors.primaryLime,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    "My Wardrobe",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              // Items count badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primaryLime.withOpacity(0.2),
                      AppColors.primaryLime.withOpacity(0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.primaryLime.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: _loadingCount
                    ? const SizedBox(
                        height: 14,
                        width: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryLime,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.checkroom_rounded,
                            color: AppColors.primaryLime,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "$_totalItems items",
                            style: const TextStyle(
                              color: AppColors.primaryLime,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // THE WARDROBE
        GestureDetector(
          onTap: _onTapWardrobe,

          child: AnimatedBuilder(
            animation: _glowAnimation,
            builder: (context, child) {
              return Container(
                height: 280,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  // Outer glow effect
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryLime
                          .withOpacity(_glowAnimation.value * 0.15),
                      blurRadius: 30,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: child,
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                children: [
                  // Interior background
                  _buildInterior(),

                  // Doors
                  _buildDoors(),

                  // Frame overlay
                  _buildFrame(),

                  // Tap hint (fades when doors open)
                  _buildTapHint(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInterior() {
    return AnimatedBuilder(
      animation: _interiorFadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: 0.3 + (_interiorFadeAnimation.value * 0.7),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.surfaceDark,
                  const Color(0xFF1A1025),
                  const Color(0xFF0D0714),
                ],
              ),
            ),
            child: Stack(
              children: [
                // Shelves
                ...List.generate(3, (index) {
                  return Positioned(
                    top: 70.0 + (index * 70),
                    left: 20,
                    right: 20,
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            AppColors.primary.withOpacity(0.3),
                            AppColors.primary.withOpacity(0.3),
                            Colors.transparent,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                // Hanging rod
                Positioned(
                  top: 30,
                  left: 30,
                  right: 30,
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.grey[700]!,
                          Colors.grey[400]!,
                          Colors.grey[700]!,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),

                // Clothes silhouettes on the rod
                Positioned(
                  top: 34,
                  left: 40,
                  right: 40,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(5, (index) {
                      return Opacity(
                        opacity: 0.4 + (index * 0.1),
                        child: Icon(
                          Icons.checkroom_rounded,
                          color: [
                            AppColors.primaryLime,
                            AppColors.primary,
                            Colors.white,
                            AppColors.primaryLime,
                            AppColors.primary,
                          ][index],
                          size: 28 + (index % 2 == 0 ? 4 : 0).toDouble(),
                        ),
                      );
                    }),
                  ),
                ),

                // Bottom glow
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.primaryLime.withOpacity(0.05),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDoors() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        return AnimatedBuilder(
          animation: _doorController,
          builder: (context, child) {
            return Stack(
              children: [
                // Left door with 3D rotation
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Transform(
                    alignment: Alignment.centerLeft,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.002) // Perspective
                      ..rotateY(_leftDoorAnimation.value),
                    child: _buildDoor(
                      isLeft: true,
                      width: width / 2,
                      height: height,
                    ),
                  ),
                ),

                // Right door with 3D rotation
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: Transform(
                    alignment: Alignment.centerRight,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.002) // Perspective
                      ..rotateY(_rightDoorAnimation.value),
                    child: _buildDoor(
                      isLeft: false,
                      width: width / 2,
                      height: height,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDoor({
    required bool isLeft,
    required double width,
    required double height,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        // Modern gradient door
        gradient: LinearGradient(
          begin: isLeft ? Alignment.centerRight : Alignment.centerLeft,
          end: isLeft ? Alignment.centerLeft : Alignment.centerRight,
          colors: [
            const Color(0xFF2A1F35),
            const Color(0xFF1E1528),
            const Color(0xFF15101D),
          ],
        ),
        border: Border(
          right: isLeft
              ? BorderSide(
                  color: AppColors.primary.withOpacity(0.3),
                  width: 1,
                )
              : BorderSide.none,
          left: !isLeft
              ? BorderSide(
                  color: AppColors.primary.withOpacity(0.3),
                  width: 1,
                )
              : BorderSide.none,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 10,
            offset: Offset(isLeft ? 5 : -5, 0),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Subtle vertical lines pattern
          ...List.generate(4, (index) {
            final offset = (width / 5) * (index + 1);
            return Positioned(
              left: offset,
              top: 20,
              bottom: 20,
              child: Container(
                width: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppColors.primary.withOpacity(0.1),
                      AppColors.primary.withOpacity(0.1),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            );
          }),

          // Door panel inset
          Positioned(
            left: 16,
            right: 16,
            top: 20,
            bottom: 20,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.15),
                  width: 1,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.03),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Handle
          Positioned(
            top: height / 2 - 30,
            right: isLeft ? 20 : null,
            left: isLeft ? null : 20,
            child: _buildHandle(),
          ),

          // Decorative accent line
          Positioned(
            top: 0,
            left: isLeft ? null : 0,
            right: isLeft ? 0 : null,
            bottom: 0,
            child: AnimatedBuilder(
              animation: _glowAnimation,
              builder: (context, child) {
                return Container(
                  width: 2,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        AppColors.primaryLime
                            .withOpacity(_glowAnimation.value * 0.5),
                        AppColors.primaryLime
                            .withOpacity(_glowAnimation.value * 0.8),
                        AppColors.primaryLime
                            .withOpacity(_glowAnimation.value * 0.5),
                        Colors.transparent,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryLime
                            .withOpacity(_glowAnimation.value * 0.3),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHandle() {
    return Container(
      width: 8,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFE0E0E0),
            Color(0xFFBDBDBD),
            Color(0xFF9E9E9E),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 4,
            offset: const Offset(2, 2),
          ),
          BoxShadow(
            color: AppColors.primaryLime.withOpacity(0.1),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }

  Widget _buildFrame() {
    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.primary.withOpacity(0.4),
            width: 2,
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withOpacity(0.1),
              Colors.transparent,
              Colors.transparent,
              Colors.black.withOpacity(0.2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTapHint() {
    return AnimatedBuilder(
      animation: Listenable.merge([_doorController, _pulseAnimation]),
      builder: (context, child) {
        final opacity = 1.0 - _doorController.value;
        if (opacity <= 0) return const SizedBox.shrink();

        return Opacity(
          opacity: opacity,
          child: Center(
            child: Transform.scale(
              scale: _pulseAnimation.value,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.primaryLime.withOpacity(0.4),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryLime.withOpacity(0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primaryLime.withOpacity(0.15),
                        border: Border.all(
                          color: AppColors.primaryLime.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.touch_app_rounded,
                        color: AppColors.primaryLime,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "Tap to open",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        fontSize: 16,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "your wardrobe",
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
