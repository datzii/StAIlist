import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' show join;
import '../widgets/glass_button.dart';

// TODO: Llamar api cuando se acepte la foto

class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  CameraController? _controller;
  late Future<void> _initializeControllerFuture;
  List<CameraDescription>? cameras;
  XFile? _capturedImage; // Para preview

  @override
  void initState() {
    super.initState();
    _setupCamera();
  }

  Future<void> _setupCamera() async {
    cameras = await availableCameras();
    if (cameras!.isNotEmpty) {
      _controller = CameraController(
        cameras![0],
        ResolutionPreset.high,
        enableAudio: false,
      );
      _initializeControllerFuture = _controller!.initialize();
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    try {
      await _initializeControllerFuture;
      final XFile file = await _controller!.takePicture();
      setState(() {
        _capturedImage = file; // Guardamos la foto para preview
      });
    } catch (e) {
      print(e);
    }
  }

  Future<void> _processPicture() async {
    if (_capturedImage == null) return;
    final directory = await getTemporaryDirectory();
    final path = join(directory.path, '${DateTime.now()}.png');
    await _capturedImage!.saveTo(path);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Foto procesada y guardada en $path')),
    );
    // Aquí podrías hacer procesamiento adicional, subirla, etc.
    setState(() {
      _capturedImage = null; // Volver a cámara
    });
  }

  void _retakePicture() {
    setState(() {
      _capturedImage = null; // Volver a cámara
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Mostrar cámara o preview de la foto
          _capturedImage == null
              ? FutureBuilder<void>(
                  future: _initializeControllerFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.done) {
                      return CameraPreview(_controller!);
                    } else {
                      return const Center(child: CircularProgressIndicator());
                    }
                  },
                )
              : Positioned.fill(
                  child: Image.file(File(_capturedImage!.path), fit: BoxFit.cover),
                ),

          // Controles superiores
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassIconButton(icon: Icons.close, onTap: () => Navigator.pop(context)),
                      const Text(
                        "Añadir Prenda",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          shadows: [Shadow(blurRadius: 10, color: Colors.black)],
                        ),
                      ),
                      GlassIconButton(icon: Icons.flash_on, onTap: () {}),
                    ],
                  ),
                ),
                const Spacer(),
                // Aquí podrías poner tu overlay de escáner si quieres
                const Spacer(),

                // Controles inferiores
                Container(
                  padding: const EdgeInsets.only(top: 30, bottom: 40, left: 30, right: 30),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  ),
                  child: _capturedImage == null
                      ? GestureDetector(
                          onTap: _takePicture,
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 4),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: Container(
                                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                              ),
                            ),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton(
                              onPressed: _retakePicture,
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              child: const Text("Reintentar"),
                            ),
                            ElevatedButton(
                              onPressed: _processPicture,
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                              child: const Text("Procesar"),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
