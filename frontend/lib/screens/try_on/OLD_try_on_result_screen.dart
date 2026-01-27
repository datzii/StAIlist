import 'package:flutter/material.dart';
//import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // Per a l'efecte de vidre (blur)
import '../../config/config.dart';
import 'processing_screen_try_on.dart';

// --- PANTALLA DE RESULTADO FINAL ---
class TryOnResultScreen extends StatefulWidget {
  final List<String> usedItems; // URLs de las prendas usadas
  final List<String> usedItemIds; // IDs of the used items
  final String? generatedImageUrl; // URL de la imagen generada por IA
  
  const TryOnResultScreen({
    super.key, 
    required this.usedItems,
    required this.usedItemIds,
    this.generatedImageUrl,
  });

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
          MaterialPageRoute(builder: (_) => ProcessingScreen(
            selectedItems: widget.usedItems,
            selectedItemIds: widget.usedItemIds,
          ))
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
                      widget.generatedImageUrl ?? "https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?q=80&w=1000",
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