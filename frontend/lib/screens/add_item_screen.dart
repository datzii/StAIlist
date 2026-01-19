import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:io';
import 'dart:typed_data'; // Needed for Uint8List
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' show join;
import '../services/to_png_service.dart';
import '../services/wardrobe_api.dart';
import '../widgets/glass_button.dart';
import '../config/config.dart' as Config;
import '../services/wardrobe_api.dart';
import 'dart:convert';
import 'review_item_screen.dart';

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

  Future<String?> _convertImageToBase64() async {
    if (_capturedImage == null) return null;
    
    Uint8List bytes;
    if (kIsWeb && _webImageBytes != null) {
      bytes = _webImageBytes!;
    } else {
      bytes = await File(_capturedImage!.path).readAsBytes();
    }
    
    return base64Encode(bytes);
  }

  Future<void> _processPicture() async {

    /// TODO: REFACTOR
    // if (_capturedImage == null) return;

    // setState(() {
    //   _isProcessing = true;
    // });

    // try {
    //   const userId = "e25d8d53-6bd6-433e-8d1a-65634f9ce4b1";
      
    //   final base64String = await _convertImageToBase64();
    //   if (base64String == null) throw Exception("Failed to encode image");
      
    //   // Perform Upload & Classification
    //   // final result = await WardrobeApi.addClothingItem(userId, base64String);

    //   if (mounted) {
    //     // Navigate to Review Screen with the result
    //     Navigator.push(
    //       context,
    //       MaterialPageRoute(
    //         builder: (_) => ReviewItemScreen(
    //           clothingItem: result,
    //           localImageBytes: _webImageBytes, // Shows instant preview if available
    //         ),
    //       )
    //     );
    //   }
    // } catch (e) {
    //   print("Error uploading item: $e");
    //   if (mounted) {
    //     ScaffoldMessenger.of(context).showSnackBar(
    //       SnackBar(content: Text('Failed to add item: $e')),
    //     );
    //   }
    // } finally {
    //   if (mounted) {
    //     setState(() {
    //       _isProcessing = false;
    //     });
    //   }
    // }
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
    final bool isCameraReady = _controller != null && _controller!.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. CAMERA OR IMAGE PREVIEW
          // If we have a captured image, show it.
          if (_capturedImage != null)
             Positioned.fill(
                child: kIsWeb && _webImageBytes != null
                    ? Image.memory(_webImageBytes!, fit: BoxFit.cover)
                    : (!kIsWeb ? Image.file(File(_capturedImage!.path), fit: BoxFit.cover) : const SizedBox()),
             )
// ...
          // If no image, show camera preview if available
          else if (isCameraReady)
            CameraPreview(_controller!)
          // Otherwise show black screen or loading/unavailable message
          else
            const Center(child: Text("Camera not available", style: TextStyle(color: Colors.white))),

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
