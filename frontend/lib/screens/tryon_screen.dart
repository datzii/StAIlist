import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)
import '../config/config.dart';
import '../widgets/dotted_line_try_on.dart';
import 'processing_screen_try_on.dart';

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