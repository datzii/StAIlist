import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)
import '../config/config.dart';
import '../widgets/wardrobe.dart';

// --- PANTALLA 3: DASHBOARD / ARMARI ---
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const CircleAvatar(backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=32'), radius: 24),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text("Mi Armario", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text("Dashboard & Analytics", style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
                const Spacer(),
                IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_outlined)),
              ],
            ),
            const SizedBox(height: 24),
            
            // Search Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.inputDark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: const [
                  Icon(Icons.search, color: AppColors.primary),
                  SizedBox(width: 10),
                  Expanded(child: TextField(decoration: InputDecoration(border: InputBorder.none, hintText: "Search items..."))),
                  Icon(Icons.tune, color: Colors.grey),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            const InteractiveWardrobe(),

            const SizedBox(height: 24),
            // Analytics simple
             Container(
               padding: const EdgeInsets.all(20),
               decoration: BoxDecoration(
                 color: AppColors.surfaceDark,
                 borderRadius: BorderRadius.circular(20),
                 border: Border.all(color: Colors.white.withOpacity(0.05)),
               ),
               child: Row(
                 children: [
                   SizedBox(
                     height: 100, width: 100,
                     child: CircularProgressIndicator(value: 0.75, strokeWidth: 10, color: AppColors.primary, backgroundColor: Colors.grey[800]),
                   ),
                   const SizedBox(width: 20),
                   Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       const Text("Predominant Colors", style: TextStyle(fontWeight: FontWeight.bold)),
                       const SizedBox(height: 8),
                       Row(children: [const CircleAvatar(radius: 4, backgroundColor: Colors.white), const SizedBox(width: 8), Text("Black 35%", style: TextStyle(color: Colors.grey[400]))]),
                       Row(children: [const CircleAvatar(radius: 4, backgroundColor: AppColors.primary), const SizedBox(width: 8), Text("Purple 25%", style: TextStyle(color: Colors.grey[400]))]),
                     ],
                   )
                 ],
               ),
             ),
             const SizedBox(height: 80), // Espai pel FAB
          ],
        ),
      ),
    );
  }
}