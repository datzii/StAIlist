import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'dart:io';
import '../../services/wardrobe_api.dart';
import '../../widgets/glass_button.dart';
import '../../config/config.dart' as Config;
import '../../services/local_auth_storage.dart';

class AddAvatarScreen extends StatefulWidget {
  const AddAvatarScreen({super.key});

  @override
  State<AddAvatarScreen> createState() => _AddAvatarScreenState();
}

class _AddAvatarScreenState extends State<AddAvatarScreen> {
  CameraController? _controller;
  Future<void>? _initializeControllerFuture;

  XFile? _capturedImage;
  Uint8List? _webImageBytes;

  final ImagePicker _picker = ImagePicker();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();

    // Camera is optional and fragile on web
    if (!kIsWeb) {
      _setupCamera();
    }
  }

  Future<void> _setupCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      _controller = CameraController(
        cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );

      _initializeControllerFuture = _controller!.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint("Camera init error: $e");
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_controller == null) return;

    try {
      await _initializeControllerFuture;
      final file = await _controller!.takePicture();

      setState(() {
        _capturedImage = file;
      });
    } catch (e) {
      debugPrint("Take picture error: $e");
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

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
    } catch (e) {
      debugPrint("Pick image error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  Future<void> _processPicture() async {
    if (_capturedImage == null) return;

    setState(() => _isProcessing = true);

    try {
      String uploadedUrl;

      if (kIsWeb) {
        uploadedUrl = await WardrobeApi.uploadAvatarWeb(
          userId: await LocalAuthStorage.getUserId() as String,
          bytes: _webImageBytes!,
        );
      } else {
        final imageFile = File(_capturedImage!.path);
        uploadedUrl = await WardrobeApi.uploadAvatarMobile(
          userId: await LocalAuthStorage.getUserId() as String,
          imageFile: imageFile,
        );
      }

      if (mounted) Navigator.pop(context, uploadedUrl);
    } catch (e) {
      debugPrint("Upload error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to upload avatar")),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _retakePicture() {
    setState(() {
      _capturedImage = null;
      _webImageBytes = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final showCamera = !kIsWeb && _controller != null && _capturedImage == null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // CAMERA / IMAGE PREVIEW
          if (showCamera)
            FutureBuilder(
              future: _initializeControllerFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done) {
                  return CameraPreview(_controller!);
                }
                return const Center(child: CircularProgressIndicator());
              },
            )
          else if (_capturedImage != null)
            Positioned.fill(
              child: kIsWeb
                  ? Image.memory(_webImageBytes!, fit: BoxFit.cover)
                  : Image.file(
                      File(_capturedImage!.path),
                      fit: BoxFit.cover,
                    ),
            )
          else
            const Center(
              child: Text(
                "Select an image",
                style: TextStyle(color: Colors.white),
              ),
            ),

          // UI OVERLAY
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassIconButton(
                        icon: Icons.close,
                        onTap: () => Navigator.pop(context),
                      ),
                      const Text(
                        "Add Avatar",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),

                const Spacer(),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 40,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(30)),
                  ),
                  child: _capturedImage == null
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.photo_library,
                                  color: Colors.white),
                              onPressed: _pickFromGallery,
                            ),
                            if (!kIsWeb)
                              GestureDetector(
                                onTap: _takePicture,
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 4),
                                  ),
                                ),
                              )
                            else
                              const SizedBox(width: 80),
                            const SizedBox(width: 48),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton(
                              onPressed: _retakePicture,
                              child: const Text("Retake"),
                            ),
                            ElevatedButton(
                              onPressed:
                                  _isProcessing ? null : _processPicture,
                              child: _isProcessing
                                  ? const CircularProgressIndicator()
                                  : const Text("Use Photo"),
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
