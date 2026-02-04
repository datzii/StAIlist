import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:io';
import 'dart:typed_data'; // Needed for Uint8List
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' show join;
import '../../services/local_storage_wardrobe.dart';
import '../../services/to_png_service.dart';
import '../../services/wardrobe_api.dart';
import '../../widgets/glass_button.dart';
import '../../config/config.dart' as Config;
import '../../services/wardrobe_api.dart';
import 'dart:convert';
import '../dashboard_wardrobe/review_item_screen.dart';
import '../../services/local_auth_storage.dart';

// TODO: Call API when photo is accepted to upload and classify

class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  CameraController? _controller;
  late Future<void> _initializeControllerFuture;
  List<CameraDescription>? cameras;
  XFile? _capturedImage; // Stores the captured or picked image
  Uint8List? _webImageBytes; // For robust web previewing
  final ImagePicker _picker = ImagePicker();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _setupCamera();
  }

  Future<void> _setupCamera() async {
    try {
      cameras = await availableCameras();
      if (cameras!.isNotEmpty) {
        _controller = CameraController(
          cameras![0],
          ResolutionPreset.high,
          enableAudio: false,
        );
        _initializeControllerFuture = _controller!.initialize();
        if (mounted) setState(() {});
      }
    } catch (e) {
      print("Camera init error: $e");
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    try {
      if (_controller == null || !_controller!.value.isInitialized) return;

      await _initializeControllerFuture;
      final XFile file = await _controller!.takePicture();
      
      // If web, read bytes immediately for preview
      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        setState(() {
          _capturedImage = file;
          _webImageBytes = bytes;
        });
      } else {
        setState(() {
          _capturedImage = file;
        });
      }
    } catch (e) {
      print("Error taking picture: $e");
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
         if (kIsWeb) {
            final bytes = await image.readAsBytes();
            setState(() {
              _capturedImage = image;
              _webImageBytes = bytes;
            });
         } else {
            setState(() {
              _capturedImage = image;
            });
         }
      }
    } catch (e) {
      print("Error picking image: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _processPicture() async {
    if (_capturedImage == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {

      String? filePath;
      File? imageFile;

      if (kIsWeb && _webImageBytes != null) {
        // For web, need to create a temporary file in memory
        final bytes = _webImageBytes!;
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/clothes.png');
        await tempFile.writeAsBytes(bytes);
        imageFile = tempFile;
      } else {
        // On mobile, we can use the XFile path directly
        imageFile = File(_capturedImage!.path);
      }

      imageFile = await convertToPng(imageFile);

      // Call your API
      final clothingItem = await WardrobeApi.addClothingItemMobile(
        userId: await LocalAuthStorage.getUserId() as String,
        imageFile: imageFile,
      );

      // Load existing wardrobe
      final existingWardrobe = await LocalWardrobeStorage.loadWardrobe() ?? [];
      existingWardrobe.add(clothingItem);

      // Save updated wardrobe locally
      await LocalWardrobeStorage.saveWardrobe(existingWardrobe);

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReviewItemScreen(
            clothingItem: clothingItem,
            localImageBytes: _webImageBytes,
          ),
        ),
      );

      // After review screen closes, return to wardrobe
      Navigator.pop(context);
    } catch (e) {
      print("Error uploading clothing item: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload clothing item'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _retakePicture() {
    setState(() {
      _capturedImage = null; // Return to camera view
      _webImageBytes = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Check if camera is ready
    if (_controller == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [// Mostrar cámara o preview de la foto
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

          // 2. UI OVERLAY (CONTROLS)
          SafeArea(
            child: Column(
              children: [
                // --- TOP BAR ---
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassIconButton(icon: Icons.close, onTap: () => Navigator.pop(context)),
                      const Text(
                        "Add Item",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [Shadow(blurRadius: 10, color: Colors.black)],
                        ),
                      ),
                      GlassIconButton(icon: Icons.flash_on, onTap: () {}),
                    ],
                  ),
                ),
                
                const Spacer(),

                // --- BOTTOM CONTROLS ---
                Container(
                  padding: const EdgeInsets.only(top: 30, bottom: 40, left: 30, right: 30),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  ),
                  child: _capturedImage == null
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                             // Gallery Button
                             IconButton(
                               onPressed: _pickFromGallery, 
                               icon: const Icon(Icons.photo_library, color: Colors.white, size: 30),
                               tooltip: "Gallery",
                             ),
                             
                             // Shutter Button
                             GestureDetector(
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
                             ),

                             // Spacer acts as a dummy counterpart to Gallery button to center Shutter
                             const SizedBox(width: 48), 
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton.icon(
                              onPressed: _retakePicture,
                              icon: const Icon(Icons.refresh),
                              label: const Text("Retake"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white, 
                                foregroundColor: Colors.black 
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: _isProcessing ? null : _processPicture,
                              icon: _isProcessing 
                                ? Container(width: 24, height: 24, padding: const EdgeInsets.all(2), child: const CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                                : const Icon(Icons.check),
                              label: Text(_isProcessing ? "Processing..." : "Use Photo"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFA67B5B), // Brown theme
                                foregroundColor: Colors.white
                              ),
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
