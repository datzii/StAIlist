import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)
import '../screens/dashboard_wardrobe/dashboard_screen.dart';
import '../screens/dashboard_wardrobe/wardrobe_screen.dart';
import '../services/local_storage_wardrobe.dart';


// --- NUEVO WIDGET: ARMARIO DE MADERA REALISTA ---
class InteractiveWardrobe extends StatefulWidget {
  final VoidCallback? onTap;
  const InteractiveWardrobe({super.key, this.onTap});

  @override
  State<InteractiveWardrobe> createState() => InteractiveWardrobeState();
}

class InteractiveWardrobeState extends State<InteractiveWardrobe> with SingleTickerProviderStateMixin {

  // ---- STATE ----
  int _totalItems = 0;
  bool _loadingCount = true;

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
      ).then((dataChanged) {
        // Cerrar puertas al volver
        _controller.reverse();
        _loadWardrobeCount();
        if (dataChanged == true) {
          // Notify parent dashboard to reload
          if (context.mounted) {
            final dashboardState = context.findAncestorStateOfType<DashboardScreenState>();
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
                child: _loadingCount
                ? const SizedBox(
                    height: 12,
                    width: 12,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(
                  "$_totalItems Prendas",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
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