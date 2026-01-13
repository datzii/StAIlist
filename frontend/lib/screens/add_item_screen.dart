import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)
import '../config/config.dart';
import '../widgets/glass_button.dart';

// --- PANTALLA 2: AFEGIR ITEM (CÀMERA) ---
class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Imatge de la càmera (Simulació)
          Positioned.fill(
            child: Image.network(
              'https://images.unsplash.com/photo-1550928431-ee0ec6db30d3?q=80&w=1000',
              fit: BoxFit.cover,
            ),
          ),
          
          // 2. Overlay i Escàner
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassIconButton(icon: Icons.close, onTap: () => Navigator.pop(context)),
                      const Text("Añadir Prenda", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 10, color: Colors.black)])),
                      GlassIconButton(icon: Icons.flash_on, onTap: () {}),
                    ],
                  ),
                ),
                
                const Spacer(),
                
                // Zona d'escaneig amb animació
                Center(
                  child: Container(
                    width: 300,
                    height: 400,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white.withOpacity(0.5), width: 1),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Stack(
                      children: [
                        // Cantonades
                        const Positioned(top: 0, left: 0, child: Corner(isTop: true, isLeft: true)),
                        const Positioned(top: 0, right: 0, child: Corner(isTop: true, isLeft: false)),
                        const Positioned(bottom: 0, left: 0, child: Corner(isTop: false, isLeft: true)),
                        const Positioned(bottom: 0, right: 0, child: Corner(isTop: false, isLeft: false)),
                        
                        // Línia d'escàner
                        AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            return Positioned(
                              top: _controller.value * 380, // Moure's amunt i avall
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 2,
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  boxShadow: [BoxShadow(color: AppColors.primary, blurRadius: 10, spreadRadius: 1)],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                
                const Spacer(),
                
                // Controls inferiors
                Container(
                  padding: const EdgeInsets.only(top: 30, bottom: 40, left: 30, right: 30),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Galeria
                      Container(
                        width: 50, height: 50,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white, width: 2),
                          image: const DecorationImage(image: NetworkImage('https://i.pravatar.cc/150'), fit: BoxFit.cover),
                        ),
                      ),
                      // Shutter Button
                      Container(
                        width: 80, height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Container(decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                        ),
                      ),
                      // Info
                      const SizedBox(width: 50), 
                    ],
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}