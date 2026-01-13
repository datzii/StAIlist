import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)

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