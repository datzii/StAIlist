import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)
import '../config/config.dart';
import 'try_on_result_screen.dart';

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