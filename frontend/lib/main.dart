import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)
import 'dart:math' as math;

void main() {
  runApp(const AiWardrobeApp());
}

// --- CONFIGURACIÓ DEL TEMA I COLORS ---
class AppColors {
  static const primary = Color(0xFF7317cf);
  static const primaryLime = Color(0xFFD4F416);
  static const backgroundDark = Color(0xFF191121);
  static const surfaceDark = Color(0xFF251b30);
  static const inputDark = Color(0xFF2d2238);
  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFF734e97);
}

class AiWardrobeApp extends StatelessWidget {
  const AiWardrobeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Wardrobe',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.backgroundDark,
        primaryColor: AppColors.primary,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          secondary: AppColors.primaryLime,
          surface: AppColors.surfaceDark,
        ),
        useMaterial3: true,
      ),
      home: const WelcomeScreen(),
    );
  }
}

// --- PANTALLA 1: BENVINGUDA ---
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Fons amb degradats
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.2),
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(blurRadius: 100, color: AppColors.primary.withOpacity(0.3))],
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Spacer(),
                // Targeta central (simulada)
                Container(
                  width: 300,
                  height: 400,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    image: const DecorationImage(
                      image: NetworkImage('https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?q=80&w=1000&auto=format&fit=crop'),
                      fit: BoxFit.cover,
                    ),
                    boxShadow: [
                      BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))
                    ],
                  ),
                  child: Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [AppColors.backgroundDark.withOpacity(0.9), Colors.transparent],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 16,
                        right: 16,
                        child: GlassContainer(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.checkroom, color: AppColors.primary, size: 20),
                              SizedBox(width: 8),
                              Text("AI STYLIST", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                
                // Títols
                Column(
                  children: [
                    Text("AI-wardrobe"),
                    const SizedBox(height: 8),
                    Text("Your Personal AI Stylist"),
                  ],
                ),
                
                const Spacer(),
                
                // Botó d'acció
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MainNavigationScreen())),
                        child: Container(
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 5))],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text("Get Started", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                          children: [
                            TextSpan(text: "Already have an account? "),
                            TextSpan(text: "Log in", style: TextStyle(fontWeight: FontWeight.bold, decoration: TextDecoration.underline)),
                          ],
                        ),
                      ),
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

// --- NAVEGACIÓ PRINCIPAL I BOTTOM BAR ---
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  final List<Widget> _screens = [
    const DashboardScreen(),
    const TryOnScreen(), // Pantalla 5
    const Center(child: Text("Outfits Placeholder")), // Pantalla 6
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      // Floating Action Button per la Càmera (com al disseny)
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddItemScreen())),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_a_photo, color: Colors.white),
      ),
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
            BottomNavigationBarItem(icon: Icon(Icons.calendar_month_outlined), activeIcon: Icon(Icons.calendar_month), label: "Outfits"),
          ],
        ),
      ),
    );
  }
}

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

// --- WIDGETS AUXILIARS ---

// Container amb efecte vidre (Glassmorphism)
class GlassContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  const GlassContainer({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white.withOpacity(0.1),
          child: child,
        ),
      ),
    );
  }
}

class GlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const GlassIconButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CircleAvatar(
        backgroundColor: Colors.black.withOpacity(0.2),
        radius: 20,
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

// Cantonades per l'escàner
class Corner extends StatelessWidget {
  final bool isTop;
  final bool isLeft;
  const Corner({super.key, required this.isTop, required this.isLeft});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20, height: 20,
      decoration: BoxDecoration(
        border: Border(
          top: isTop ? const BorderSide(color: Colors.white, width: 3) : BorderSide.none,
          bottom: !isTop ? const BorderSide(color: Colors.white, width: 3) : BorderSide.none,
          left: isLeft ? const BorderSide(color: Colors.white, width: 3) : BorderSide.none,
          right: !isLeft ? const BorderSide(color: Colors.white, width: 3) : BorderSide.none,
        ),
        borderRadius: BorderRadius.only(
          topLeft: isTop && isLeft ? const Radius.circular(12) : Radius.zero,
          topRight: isTop && !isLeft ? const Radius.circular(12) : Radius.zero,
          bottomLeft: !isTop && isLeft ? const Radius.circular(12) : Radius.zero,
          bottomRight: !isTop && !isLeft ? const Radius.circular(12) : Radius.zero,
        ),
      ),
    );
  }
}
// --- PANTALLA 4: WARDROBE (ARMARIO VIRTUAL) ---
class AllItemsScreen extends StatefulWidget {
  const AllItemsScreen({super.key});

  @override
  State<AllItemsScreen> createState() => _AllItemsScreenState();
}

class _AllItemsScreenState extends State<AllItemsScreen> {
  // 1. Estado para el filtro actual
  String _selectedFilter = 'Type'; // 'Type', 'Color', 'Brand'

  // 2. Datos extendidos para simular un armario lleno
  final List<Map<String, dynamic>> allItems = [
    // --- OUTERWEAR ---
    {"id": 1, "title": "Winter Coat", "brand": "Mixed", "image": "https://images.unsplash.com/photo-1544923246-77307dd65c77?q=80&w=500", "type": "Outerwear", "colorName": "Beige", "color": const Color(0xFFD3B8AE)},
    {"id": 2, "title": "Leather Jacket", "brand": "Zara", "image": "https://images.unsplash.com/photo-1551028919-ac669d665075?q=80&w=500", "type": "Outerwear", "colorName": "Black", "color": Colors.black},
    
    // --- TOPS ---
    {"id": 3, "title": "Floral Dress", "brand": "Zara", "image": "https://images.unsplash.com/photo-1572804013309-59a88b7e92f1?q=80&w=500", "type": "Tops", "colorName": "Pink", "color": Colors.pinkAccent},
    {"id": 4, "title": "Silk Blouse", "brand": "H&M", "image": "", "type": "Tops", "colorName": "Beige", "color": const Color(0xFFF5F5DC)},
    {"id": 5, "title": "White Tee", "brand": "Uniqlo", "image": "https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?q=80&w=500", "type": "Tops", "colorName": "White", "color": Colors.white, "isBorder": true},
    
    // --- BOTTOMS ---
    {"id": 6, "title": "Denim Jeans", "brand": "Levi's", "image": "https://images.unsplash.com/photo-1542272454324-9927c7499b76?q=80&w=500", "type": "Bottoms", "colorName": "Blue", "color": Colors.blue},
    {"id": 7, "title": "Black Skirt", "brand": "Mango", "image": "", "type": "Bottoms", "colorName": "Black", "color": Colors.black},
    
    // --- SHOES ---
    {"id": 8, "title": "Sneakers", "brand": "Nike", "image": "https://images.unsplash.com/photo-1549298916-b41d501d3772?q=80&w=500", "type": "Shoes", "colorName": "White", "color": Colors.white, "isBorder": true},
    {"id": 9, "title": "Heels", "brand": "Gucci", "image": "https://images.unsplash.com/photo-1543163521-1bf539c55dd2?q=80&w=500", "type": "Shoes", "colorName": "Blue", "color": Colors.blueAccent},
  ];

  // 3. Lógica para agrupar los items según el filtro
  Map<String, List<Map<String, dynamic>>> _getGroupedItems() {
    Map<String, List<Map<String, dynamic>>> groups = {};

    for (var item in allItems) {
      String key;
      if (_selectedFilter == 'Type') {
        key = item['type'];
      } else if (_selectedFilter == 'Color') {
        key = item['colorName'];
      } else {
        key = item['brand'];
      }

      if (!groups.containsKey(key)) {
        groups[key] = [];
      }
      groups[key]!.add(item);
    }
    return groups;
  }

  // Orden específico para el modo "Tipo" (Armario físico: Abrigos arriba, zapatos abajo)
  List<String> _getSortedKeys(List<String> keys) {
    if (_selectedFilter == 'Type') {
      List<String> order = ['Outerwear', 'Tops', 'Bottoms', 'Shoes'];
      // Ordena las keys basándose en la lista 'order', las que no estén van al final
      keys.sort((a, b) {
        int indexA = order.indexOf(a);
        int indexB = order.indexOf(b);
        if (indexA == -1) indexA = 999;
        if (indexB == -1) indexB = 999;
        return indexA.compareTo(indexB);
      });
      return keys;
    }
    // Si es color o marca, orden alfabético
    keys.sort();
    return keys;
  }

  @override
  Widget build(BuildContext context) {
    final groupedItems = _getGroupedItems();
    final sortedKeys = _getSortedKeys(groupedItems.keys.toList());

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3F0), // Un tono crema/madera muy suave
      body: SafeArea(
        child: Column(
          children: [
            // --- HEADER ---
            _buildHeader(context),
            
            // --- FILTER BAR ---
            _buildFilterBar(),

            // --- ESTANTERÍAS (SHELVES) ---
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 40),
                itemCount: sortedKeys.length,
                itemBuilder: (context, index) {
                  String category = sortedKeys[index];
                  List<Map<String, dynamic>> shelfItems = groupedItems[category]!;
                  return _buildWardrobeShelf(category, shelfItems);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget Header Simple
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.brown),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("The Wardrobe", style: TextStyle(fontSize: 20, fontFamily: 'Serif', fontWeight: FontWeight.bold, color: Colors.black87)),
              Text("${allItems.length} Luxury Items", style: const TextStyle(fontSize: 12, color: Colors.brown, letterSpacing: 1.0)),
            ],
          ),
          const Spacer(),
          const CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFFD3B8AE),
            backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=5'),
          ),
        ],
      ),
    );
  }

  // Widget Barra de Filtros
  Widget _buildFilterBar() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.white,
      child: Row(
        children: [
          Text("ORGANIZE:", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey[400], letterSpacing: 1.2)),
          const SizedBox(width: 12),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildFilterButton("Type", Icons.checkroom),
                const SizedBox(width: 10),
                _buildFilterButton("Color", Icons.palette),
                const SizedBox(width: 10),
                _buildFilterButton("Brand", Icons.local_offer),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(String label, IconData icon) {
    bool isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFA67B5B) : Colors.white, // Color madera para activo
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: isSelected ? Colors.transparent : Colors.grey.shade300),
          boxShadow: isSelected ? [BoxShadow(color: const Color(0xFFA67B5B).withOpacity(0.4), blurRadius: 4, offset: const Offset(0, 2))] : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isSelected ? Colors.white : Colors.black87),
            const SizedBox(width: 6),
            Text(label.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black87, letterSpacing: 0.5)),
          ],
        ),
      ),
    );
  }

  // --- LÓGICA DE DIBUJO DE ESTANTERÍA ---
  Widget _buildWardrobeShelf(String title, List<Map<String, dynamic>> items) {
    // Determinamos si es ropa colgada (barra) o doblada (estante)
    // Si estamos filtrando por Tipo, es fácil. Si es por color, asumimos estante genérico.
    bool isHanging = (title == 'Outerwear' || title == 'Tops') && _selectedFilter == 'Type';
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Etiqueta del Estante
        Padding(
          padding: const EdgeInsets.only(left: 24, top: 24, bottom: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEBE5DF),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFFD3B8AE).withOpacity(0.5)),
            ),
            child: Text(
              "$title  ${items.length}".toUpperCase(),
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.brown, letterSpacing: 1.5),
            ),
          ),
        ),

        // 2. El área del armario
        SizedBox(
          height: isHanging ? 260 : 200, // Los abrigos necesitan más altura
          child: Stack(
            children: [
              // FONDO DEL ARMARIO (Sombra interior)
              Positioned.fill(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.5),
                    border: Border.symmetric(vertical: BorderSide(color: Colors.grey.withOpacity(0.2))),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, spreadRadius: -5, offset: const Offset(0, 5))
                    ],
                  ),
                ),
              ),

              // DECORACIÓN: BARRA DE COLGAR (Si es Hanging)
              if (isHanging)
                Positioned(
                  top: 40,
                  left: 16,
                  right: 16,
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Colors.grey.shade400, Colors.grey.shade200, Colors.grey.shade400], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),

              // LISTA DE PRENDAS (Scroll Horizontal)
              ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                itemBuilder: (context, index) {
                  return _buildItemInShelf(items[index], isHanging);
                },
              ),

              // DECORACIÓN: SUELO DEL ESTANTE (Siempre visible abajo)
              Positioned(
                bottom: 0,
                left: 10,
                right: 10,
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3DACD), // Color madera clara
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))
                    ]
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemInShelf(Map<String, dynamic> item, bool isHanging) {
    bool hasImage = item['image'] != null && item['image'].toString().isNotEmpty;

    return Container(
      width: 140,
      margin: const EdgeInsets.only(right: 16),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Gancho de la percha (Solo visual, si es hanging)
          if (isHanging)
             Positioned(
               top: 24, // Justo encima de la barra
               child: Icon(Icons.checkroom, color: Colors.grey[400], size: 24),
             ),

          // La Prenda
          Padding(
            padding: EdgeInsets.only(top: isHanging ? 46 : 20, bottom: 14), // Ajuste según si cuelga o apoya
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: hasImage ? Colors.transparent : Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                      image: hasImage 
                        ? DecorationImage(image: NetworkImage(item['image']), fit: BoxFit.contain)
                        : null,
                      boxShadow: hasImage ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 4))] : null,
                    ),
                    child: !hasImage 
                      ? Center(child: Icon(Icons.checkroom, color: Colors.grey[300], size: 40)) 
                      : null,
                  ),
                ),
                const SizedBox(height: 8),
                // Mini info
                Text(item['title'], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                Text(item['brand'], style: TextStyle(fontSize: 10, color: Colors.grey[600])),
              ],
            ),
          ),
        ],
      ),
    );
  }
}



// --- NUEVO WIDGET: ARMARIO DE MADERA REALISTA ---
class InteractiveWardrobe extends StatefulWidget {
  const InteractiveWardrobe({super.key});

  @override
  State<InteractiveWardrobe> createState() => _InteractiveWardrobeState();
}

class _InteractiveWardrobeState extends State<InteractiveWardrobe> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;

  // Colores de madera para el degradado (Simula vetas/volumen)
  final Color woodDark = const Color(0xFF6D4C41); // Marrón oscuro (bordes)
  final Color woodMedium = const Color(0xFF8D6E63); // Marrón medio (base)
  final Color woodLight = const Color(0xFFA1887F); // Marrón claro (brillo central)

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200), // Un poco más lento para dar sensación de peso a la madera
    );

    _slideAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubicEmphasized,
    );

    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.2)),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapWardrobe() async {
    await _controller.forward();
    await Future.delayed(const Duration(milliseconds: 200));

    if (mounted) {
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const AllItemsScreen(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 600),
        ),
      ).then((_) {
        // Cerrar puertas al volver
        _controller.reverse();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Título encima del armario
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Mi Armario", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: Colors.brown[800], borderRadius: BorderRadius.circular(12), border: Border.all(color: woodLight)),
                child: const Text("142 Prendas", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // EL MUEBLE ARMARIO
        GestureDetector(
          onTap: _onTapWardrobe,
          child: Container(
            height: 320, // Un poco más alto
            width: double.infinity,
            // Marco exterior del mueble
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8), // Esquinas menos redondeadas para parecer un mueble
              color: woodDark, // Color del marco
              border: Border.all(color: woodDark, width: 4), // Marco grueso
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 15, offset: const Offset(0, 10)), // Sombra en el suelo
              ],
            ),
            // LayoutBuilder para calcular el ancho de las puertas
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double width = constraints.maxWidth;
                
                return Stack(
                  children: [
                    // --- CAPA 1: INTERIOR (Ropa y Fondo) ---
                    Container(
                      decoration: BoxDecoration(
                         borderRadius: BorderRadius.circular(4),
                         color: const Color(0xFF2C2C2C), // Fondo oscuro interior
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        // Imagen del interior (puedes cambiarla por una foto de un armario real por dentro)
                      ),
                    ),
                    
                    // Mensaje Central (Desaparece al abrir)
                    Center(
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white.withOpacity(0.2)),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.touch_app, color: Colors.white, size: 30),
                              SizedBox(height: 8),
                              Text(
                                "Click here to see\nyour wardrobe",
                                textAlign: TextAlign.center,
                                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // --- CAPA 2: PUERTAS DE MADERA ANIMADAS ---
                    AnimatedBuilder(
                      animation: _slideAnimation,
                      builder: (context, child) {
                        // Calculamos el desplazamiento exacto
                        double slideDistance = (width / 2) * _slideAnimation.value;

                        return Stack(
                          children: [
                            // PUERTA IZQUIERDA
                            Transform.translate(
                              offset: Offset(-slideDistance, 0),
                              child: _buildWoodenDoor(isLeft: true, width: width / 2),
                            ),
                            
                            // PUERTA DERECHA
                            Transform.translate(
                               // Ajustamos un pelín (width/2 - 1) para que cierren perfecto en el medio sin solaparse
                              offset: Offset(width - (width / 2) + slideDistance - 0.5, 0),
                              child: _buildWoodenDoor(isLeft: false, width: width / 2),
                            ),
                          ],
                        );
                      },
                    ),
                    
                    // --- CAPA 3: MARCO SUPERIOR (Cornisa) ---
                    // Esto tapa un poco la parte de arriba de las puertas para que parezca que están encajadas
                    Positioned(
                      top: 0, left:0, right: 0,
                      child: Container(height: 12, decoration: BoxDecoration(color: woodDark, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)), border: Border(bottom: BorderSide(color: Colors.black.withOpacity(0.3), width: 2)))),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // Helper para construir una puerta de madera
  Widget _buildWoodenDoor({required bool isLeft, required double width}) {
    return Container(
      width: width,
      height: double.infinity,
      decoration: BoxDecoration(
        // Degradado para simular madera (oscuro en bordes, claro en centro)
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: isLeft 
            ? [woodDark, woodMedium, woodLight, woodMedium] // Puerta Izq
            : [woodMedium, woodLight, woodMedium, woodDark], // Puerta Der
          stops: const [0.0, 0.2, 0.8, 1.0],
        ),
        // Borde para definir la puerta
        border: Border(
          right: isLeft ? BorderSide(color: Colors.black.withOpacity(0.5), width: 1) : BorderSide.none,
          left: !isLeft ? BorderSide(color: Colors.black.withOpacity(0.5), width: 1) : BorderSide.none,
          bottom: BorderSide(color: woodDark, width: 4), // Base de la puerta más gruesa
        ),
        boxShadow: [
          // Sombra interior para dar volumen
           BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 2, spreadRadius: 0, offset: const Offset(0,0), blurStyle: BlurStyle.inner),
           // Sombra que proyecta la puerta al abrirse
           if (_slideAnimation.value > 0.1)
            BoxShadow(
              color: Colors.black.withOpacity(0.6 * _slideAnimation.value),
              blurRadius: 15,
              offset: Offset(isLeft ? 10 : -10, 0),
            )
        ]
      ),
      child: Stack(
        children: [
          // Líneas verticales sutiles para simular tablones (opcional, se puede quitar)
          Row(
             mainAxisAlignment: MainAxisAlignment.spaceEvenly,
             children: List.generate(3, (index) => Container(width: 1, color: Colors.black.withOpacity(0.05)))),

          // POMO / TIRADOR
          Align(
            alignment: isLeft ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: EdgeInsets.only(
                right: isLeft ? 12 : 0,
                left: !isLeft ? 12 : 0,
              ),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Degradado metálico (bronce/oro viejo)
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFD700), Color(0xFFB8860B), Color(0xFF8B4513)],
                ),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 4, offset: const Offset(0, 2))
                ]
              ),
            ),
          )
        ],
      ),
    );
  }
}

// --- PANTALLA 5: TRY ON (PROBADOR VIRTUAL) ---
class TryOnScreen extends StatefulWidget {
  const TryOnScreen({super.key});

  @override
  State<TryOnScreen> createState() => _TryOnScreenState();
}

class _TryOnScreenState extends State<TryOnScreen> {
  // 1. Control del Modo: Conjunto (2 piezas) o Vestido (1 pieza)
  bool _isOutfitMode = true; // true = Conjunto, false = Vestidos

  // 2. Controladores para las listas deslizables
  final PageController _jacketController = PageController(viewportFraction: 0.35);
  final PageController _topController = PageController(viewportFraction: 0.35);
  final PageController _bottomController = PageController(viewportFraction: 0.35);
  final PageController _dressController = PageController(viewportFraction: 0.35); // Nuevo para vestidos
  final PageController _shoesController = PageController(viewportFraction: 0.35);
  final PageController _accessoriesController = PageController(viewportFraction: 0.35);

  // 3. Índices seleccionados (para saber qué borde pintar de verde)
  int _selectedJacket = 0;
  int _selectedTop = 0;
  int _selectedBottom = 0;
  int _selectedDress = 0;
  int _selectedShoes = 0;
  int _selectedAccessory = 0;

  // 4. Datos Mock (Imágenes de ejemplo)
  final List<String> jackets = [
    "https://images.unsplash.com/photo-1591047139829-d91aecb6caea?q=80&w=400", // Jacket 1
    "https://images.unsplash.com/photo-1551028919-ac669d665075?q=80&w=400", // Jacket 2
    "https://images.unsplash.com/photo-1544923246-77307dd65c77?q=80&w=400", // Jacket 3
  ];

  final List<String> tops = [
    "https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?q=80&w=400", // White Tee
    "https://images.unsplash.com/photo-1618354691373-d851c5c3a990?q=80&w=400", // Black Top
    "https://images.unsplash.com/photo-1602810318383-e386cc2a3ccf?q=80&w=400", // Shirt
  ];

  final List<String> bottoms = [
    "https://images.unsplash.com/photo-1542272454324-9927c7499b76?q=80&w=400", // Jeans
    "https://images.unsplash.com/photo-1582142327529-43a2176d54d8?q=80&w=400", // Shorts
    "https://images.unsplash.com/photo-1583496661160-fb5886a0aaaa?q=80&w=400", // Skirt
  ];
  
  final List<String> dresses = [
    "https://images.unsplash.com/photo-1572804013309-59a88b7e92f1?q=80&w=400", // Floral
    "https://images.unsplash.com/photo-1595777457583-95e059d581b8?q=80&w=400", // White Dress
    "https://images.unsplash.com/photo-1612336307429-8a898d10e223?q=80&w=400", // Evening
  ];

  final List<String> shoes = [
    "https://images.unsplash.com/photo-1549298916-b41d501d3772?q=80&w=400", // Sneakers
    "https://images.unsplash.com/photo-1543163521-1bf539c55dd2?q=80&w=400", // Heels
    "https://images.unsplash.com/photo-1603808033192-082d6919d3e1?q=80&w=400", // Boots
  ];

  final List<String> accessories = [
    "https://images.unsplash.com/photo-1584917865442-de89df76afd3?q=80&w=400", // Bag
    "https://images.unsplash.com/photo-1524592094714-0f0654e20314?q=80&w=400", // Watch
    "https://images.unsplash.com/photo-1599643478518-17488fbbcd75?q=80&w=400", // Purse
  ];

  final List<Map<String, dynamic>> savedFolders = [
    {"name": "Verano", "count": "12 Outfits", "icon": Icons.wb_sunny_outlined, "color": Colors.orange},
    {"name": "Invierno", "count": "8 Outfits", "icon": Icons.ac_unit, "color": Colors.blue},
    {"name": "Formal", "count": "5 Outfits", "icon": Icons.work_outline, "color": Colors.purple},
    {"name": "Cena", "count": "3 Outfits", "icon": Icons.local_bar, "color": Colors.pink},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA), // Fondo muy claro
      body: SafeArea(
        child: Column(
          children: [
            // --- HEADER ---
            _buildHeader(),
            
            // --- TOGGLE (CONJUNTO / VESTIDOS) ---
            _buildToggle(),

            // --- CANVAS DE ROPA (Scroll Vertical principal) ---
            Expanded(
              child: SingleChildScrollView(
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    // FONDO: LÍNEA DE PUNTOS CENTRAL
                    Positioned.fill(
                      child: Center(
                        child: CustomPaint(
                          size: const Size(1, double.infinity),
                          painter: DottedLinePainter(),
                        ),
                      ),
                    ),

                    // CONTENIDO: CATEGORÍAS
                    Column(
                      children: [
                        const SizedBox(height: 20),
                        _buildCategoryRow("CHAQUETAS", jackets, _jacketController, _selectedJacket, (i) => setState(() => _selectedJacket = i)),
                        
                        // Lógica: Si es Conjunto muestra Top + Bottom, si no, muestra Vestido
                        if (_isOutfitMode) ...[
                          _buildCategoryRow("TOPS", tops, _topController, _selectedTop, (i) => setState(() => _selectedTop = i)),
                          _buildCategoryRow("BOTTOMS", bottoms, _bottomController, _selectedBottom, (i) => setState(() => _selectedBottom = i)),
                        ] else ...[
                          _buildCategoryRow("VESTIDOS", dresses, _dressController, _selectedDress, (i) => setState(() => _selectedDress = i), height: 180), // Más alto para vestidos
                        ],

                        _buildCategoryRow("CALZADO", shoes, _shoesController, _selectedShoes, (i) => setState(() => _selectedShoes = i)),
                        _buildCategoryRow("ACCESORIOS", accessories, _accessoriesController, _selectedAccessory, (i) => setState(() => _selectedAccessory = i)),
                        
                        const SizedBox(height: 30),

                        // BOTÓN DE ACCIÓN (Try On)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0),
                          child: SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                                onPressed: () {
                                      // Recopilamos las imágenes seleccionadas para pasarlas
                                      // (En un caso real usarías los índices _selectedJacket, etc.)
                                      List<String> currentSelection = [
                                        jackets[_selectedJacket],
                                        _isOutfitMode ? tops[_selectedTop] : dresses[_selectedDress], // Top o Vestido
                                        if (_isOutfitMode) bottoms[_selectedBottom], // Bottom si no es vestido
                                        shoes[_selectedShoes],
                                        accessories[_selectedAccessory]
                                      ];

                                      // Navegamos a la pantalla de procesamiento
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ProcessingScreen(selectedItems: currentSelection)
                                        ),
                                      );
                                },                              
                                style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryLime,
                                foregroundColor: Colors.black,
                                elevation: 4,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.accessibility_new),
                                  SizedBox(width: 8),
                                  Text("Probar en mi foto", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  SizedBox(width: 4),
                                  Icon(Icons.arrow_forward, size: 18),
                                ],
                              ),
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 10),
                        Center(child: Text("✨ Generado con IA Diffusion", style: TextStyle(fontSize: 10, color: Colors.grey[500]))),
                        
                        const SizedBox(height: 40),

                        // SECCIÓN GUARDADOS (Footer)
                        _buildSavedSection(),
                        
                        const SizedBox(height: 40),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- WIDGETS INTERNOS ---

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
          const Text("Probador Virtual", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          IconButton(icon: const Icon(Icons.more_vert), onPressed: () {}),
        ],
      ),
    );
  }

  Widget _buildToggle() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
      padding: const EdgeInsets.all(4),
      height: 44,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _isOutfitMode = true),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _isOutfitMode ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: _isOutfitMode ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)] : null,
                ),
                child: Text("CONJUNTO", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _isOutfitMode ? Colors.black : Colors.grey)),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _isOutfitMode = false),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: !_isOutfitMode ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: !_isOutfitMode ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)] : null,
                ),
                child: Text("VESTIDOS", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: !_isOutfitMode ? Colors.black : Colors.grey)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryRow(String title, List<String> items, PageController controller, int selectedIndex, Function(int) onPageChanged, {double height = 130}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 24.0, bottom: 8.0, top: 16.0),
          child: Text(title, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey[500], letterSpacing: 1.5)),
        ),
        SizedBox(
          height: height,
          child: PageView.builder(
            controller: controller,
            itemCount: items.length,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              bool isSelected = index == selectedIndex;
              // Animamos un poco la escala del seleccionado
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppColors.primaryLime : Colors.transparent, // Borde VERDE LIMA si seleccionado
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                padding: const EdgeInsets.all(8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    items[index],
                    fit: BoxFit.contain, // Contain para que se vea la prenda entera
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSavedSection() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Outfits Guardados", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton(onPressed: () {}, child: Text("Ver todo", style: TextStyle(color: AppColors.primaryLime.withOpacity(0.8)))), // Color lima oscuro para texto
            ],
          ),
        ),
        SizedBox(
          height: 100,
          child: ListView.builder(
            padding: const EdgeInsets.only(left: 24, right: 24),
            scrollDirection: Axis.horizontal,
            itemCount: savedFolders.length + 1, // +1 para el botón de "Nuevo"
            itemBuilder: (context, index) {
              if (index == 0) {
                // Botón de Añadir Nuevo
                return Container(
                  width: 80,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey[200]!)),
                  child: const Center(child: Icon(Icons.add, size: 30, color: Colors.grey)),
                );
              }
              final folder = savedFolders[index - 1];
              return Container(
                width: 140,
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(folder['icon'], color: folder['color']),
                    const Spacer(),
                    Text(folder['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text(folder['count'], style: TextStyle(color: Colors.grey[500], fontSize: 10)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// Pintor para la línea de puntos vertical
class DottedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.primaryLime.withOpacity(0.5) // Color de la línea (lima suave)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    const double dashHeight = 5;
    const double dashSpace = 5;
    double startY = 0;

    while (startY < size.height) {
      canvas.drawLine(Offset(0, startY), Offset(0, startY + dashHeight), paint);
      startY += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}


// --- PANTALLA DE CARGA (AI PROCESSING) ---
class ProcessingScreen extends StatefulWidget {
  final List<String> selectedItems;
  
  const ProcessingScreen({super.key, required this.selectedItems});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  int _loadingStep = 0;
  
  // Mensajes que irán cambiando para dar sensación de proceso complejo
  final List<String> _loadingMessages = [
    "Analizando tu morfología...",
    "Mapeando prendas 3D...",
    "Ajustando texturas e iluminación...",
    "Generando render final..."
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    _startSimulation();
  }

  void _startSimulation() async {
    // Paso 1
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) setState(() => _loadingStep = 1);
    
    // Paso 2
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) setState(() => _loadingStep = 2);

    // Paso 3
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) setState(() => _loadingStep = 3);

    // Finalizar
    await Future.delayed(const Duration(milliseconds: 1000));
    
    if (mounted) {
      // Navegamos al resultado REEMPLAZANDO la pantalla de carga (para que al volver atrás no volvamos aquí)
      Navigator.pushReplacement(
        context, 
        MaterialPageRoute(
          builder: (_) => TryOnResultScreen(usedItems: widget.selectedItems)
        )
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Fondo oscuro para sensación "Tech"
      body: Stack(
        children: [
          // Fondo animado sutil (gradientes)
          Positioned.fill(
            child: Opacity(
              opacity: 0.3,
              child: Image.network(
                "https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?q=80&w=1000", // Abstract tech background
                fit: BoxFit.cover,
              ),
            ),
          ),
          
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animación central (Simulando escaneo o núcleo de IA)
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 150, height: 150,
                      child: CircularProgressIndicator(
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryLime),
                        strokeWidth: 2,
                      ),
                    ),
                    RotationTransition(
                      turns: _controller,
                      child: Container(
                        width: 120, height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.2), width: 1, style: BorderStyle.solid),
                          gradient: SweepGradient(
                            colors: [Colors.transparent, AppColors.primaryLime.withOpacity(0.5), Colors.transparent],
                          )
                        ),
                      ),
                    ),
                    const Icon(Icons.auto_awesome, color: Colors.white, size: 40),
                  ],
                ),
                
                const SizedBox(height: 40),
                
                // Texto cambiante
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  child: Text(
                    _loadingMessages[_loadingStep],
                    key: ValueKey<int>(_loadingStep),
                    style: const TextStyle(
                      color: Colors.white, 
                      fontSize: 16, 
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.2
                    ),
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // Barra de progreso lineal pequeña
                SizedBox(
                  width: 200,
                  child: LinearProgressIndicator(
                    value: (_loadingStep + 1) / 4,
                    backgroundColor: Colors.grey[800],
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryLime),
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


// --- PANTALLA DE RESULTADO FINAL ---
class TryOnResultScreen extends StatefulWidget {
  final List<String> usedItems; // URLs de las prendas usadas
  
  const TryOnResultScreen({super.key, required this.usedItems});

  @override
  State<TryOnResultScreen> createState() => _TryOnResultScreenState();
}

class _TryOnResultScreenState extends State<TryOnResultScreen> {
  final TextEditingController _titleController = TextEditingController();

  // Función para simular cambio de prenda
  void _onChangeItem(int index) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          height: 250,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Cambiar prenda", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    // Simulamos opciones alternativas
                    _buildAlternativeOption("https://images.unsplash.com/photo-1551028919-ac669d665075?q=80&w=200", "Opción A"),
                    _buildAlternativeOption("https://images.unsplash.com/photo-1591047139829-d91aecb6caea?q=80&w=200", "Opción B"),
                    _buildAlternativeOption("https://images.unsplash.com/photo-1544923246-77307dd65c77?q=80&w=200", "Opción C"),
                  ],
                ),
              )
            ],
          ),
        );
      }
    );
  }

  Widget _buildAlternativeOption(String imgUrl, String label) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context); // Cerrar modal
        // Volver a simular proceso de IA
        Navigator.pushReplacement(
          context, 
          MaterialPageRoute(builder: (_) => ProcessingScreen(selectedItems: widget.usedItems))
        );
      },
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                child: Image.network(imgUrl, fit: BoxFit.cover),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(label, style: const TextStyle(fontSize: 12)),
            )
          ],
        ),
      ),
    );
  }

  // Función para guardar outfit
  void _showSaveDialog() {
    // Generar título automático sugerido
    _titleController.text = "Casual Urbano ${DateTime.now().day}/${DateTime.now().month}";

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Guardar Outfit"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Ponle un nombre a tu look para encontrarlo luego:"),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: "Nombre del Outfit",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Cerrar diálogo
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Outfit '${_titleController.text}' guardado correctamente"),
                  backgroundColor: AppColors.primary,
                )
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryLime, foregroundColor: Colors.black),
            child: const Text("Guardar"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context), // Volver al Try-on (Mantiene estado previo)
        ),
        title: const Text("Resultado", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.share_outlined, color: Colors.black), onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          // 1. IMAGEN PRINCIPAL (RESULTADO)
          Expanded(
            flex: 3,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Mock de la imagen generada
                    Image.network(
                      "https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?q=80&w=1000",
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      bottom: 16, right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.black.withOpacity(0.6), borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          children: [
                            Icon(Icons.auto_awesome, color: AppColors.primaryLime, size: 14),
                            SizedBox(width: 4),
                            Text("AI Generated", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),

          // 2. LISTA DE PRENDAS USADAS
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Prendas utilizadas", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey)),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.usedItems.isEmpty ? 3 : widget.usedItems.length, // Fallback si está vacío
                      itemBuilder: (context, index) {
                        String img = widget.usedItems.isNotEmpty 
                            ? widget.usedItems[index] 
                            : "https://images.unsplash.com/photo-1551028919-ac669d665075?q=80&w=200"; // Fallback image
                        
                        return GestureDetector(
                          onTap: () => _onChangeItem(index),
                          child: Container(
                            width: 70,
                            margin: const EdgeInsets.only(right: 12, bottom: 12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[300]!),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(11),
                                  child: Image.network(img, fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                                ),
                                Positioned(
                                  top: 4, right: 4,
                                  child: CircleAvatar(
                                    radius: 8,
                                    backgroundColor: Colors.white,
                                    child: Icon(Icons.refresh, size: 10, color: Colors.black),
                                  ),
                                )
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. BOTÓN GUARDAR
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _showSaveDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black, // Estilo diferente al de generar para distinguir acción
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 5,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.bookmark_border),
                    SizedBox(width: 8),
                    Text("Guardar Outfit", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}