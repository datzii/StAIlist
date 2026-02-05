import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import '../config/config.dart';
import 'dashboard_wardrobe/dashboard_screen.dart';
import 'try_on/tryon_screen.dart';
import 'dashboard_wardrobe/add_item_screen.dart';
import 'outfit_recommend/outfit_screen.dart';
import 'social/social_screen.dart'; 

// --- NAVEGACIÓ PRINCIPAL I BOTTOM BAR ---
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});
  
  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  late final List<Widget> _screens;
  late DashboardScreen _dashboardScreen;
  final GlobalKey<DashboardScreenState> _dashboardKey = GlobalKey<DashboardScreenState>();

  @override
  void initState() {
    super.initState();
    _dashboardScreen = DashboardScreen(
      key: _dashboardKey,
      onWardrobeChanged: () {
      setState(() {}); // optional
    });

    _screens = [
      _dashboardScreen,
      const TryOnScreen(),  
      const OutfitRecommenderScreen(),
      const SocialScreen(), // Changed from FriendsScreen()
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      floatingActionButton: _currentIndex == 0
        ? FloatingActionButton(
            onPressed: () async {
              final wardrobeChanged = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const AddItemScreen()),
              );

              if (wardrobeChanged == true) {
                // Notify DashboardScreen to reload
                _dashboardKey.currentState?.reloadWardrobe(); // This will rebuild _screens[_currentIndex]
              }
            },
            backgroundColor: AppColors.primary,
            child: const Icon(Icons.add_a_photo, color: Colors.white),
          )
        : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
          boxShadow: [BoxShadow(blurRadius: 20, color: Colors.black.withOpacity(0.2))],
        ),
        child: BottomNavigationBar(
          backgroundColor: AppColors.surfaceDark,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: "My Wardrobe"),
            BottomNavigationBarItem(icon: Icon(Icons.accessibility_new_outlined), activeIcon: Icon(Icons.accessibility_new), label: "Try On"),
            BottomNavigationBarItem(icon: Icon(Icons.auto_awesome_outlined), activeIcon: Icon(Icons.auto_awesome), label: "AI Stylist"),
            BottomNavigationBarItem(icon: Icon(Icons.people_outlined), activeIcon: Icon(Icons.people), label: "Social"), // Changed label and icon if needed
          ],
        ),
      ),
    );
  }
}