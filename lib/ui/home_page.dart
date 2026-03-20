import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:foodrecognizer/controller/lite_rt_controller.dart';
import 'package:foodrecognizer/service/lite_rt_service.dart';
import 'package:foodrecognizer/ui/detail_page.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class CropAspectRatioPresetCustom implements CropAspectRatioPresetData {
  @override
  (int, int)? get data => (2, 3);

  @override
  String get name => '2x3 (customized)';
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (context) => LiteRtService()),
        ChangeNotifierProvider(
          create: (context) => LiteRtController(context.read()),
        ),
      ],
      child: const _HomeBody(),
    );
  }
}

class _HomeBody extends StatefulWidget {
  const _HomeBody();

  @override
  State<_HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<_HomeBody> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraReady = false;
  bool _isModelReady = false;
  bool _isFabExpanded = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    await _initCamera();
    if (!mounted) return;
    final service = context.read<LiteRtService>();
    await service.initModel();
    if (!mounted) return;
    setState(() {
      _isModelReady = true;
    });
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras != null && _cameras!.isNotEmpty) {
      _cameraController = CameraController(
        _cameras![0],
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() {
        _isCameraReady = true;
      });
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<File?> _cropImage(File imageFile) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: imageFile.path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Food Image',
          toolbarColor: Colors.green,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: false,
          aspectRatioPresets: [
            CropAspectRatioPreset.original,
            CropAspectRatioPreset.square,
            CropAspectRatioPresetCustom(),
          ],
        ),
        IOSUiSettings(
          title: 'Crop Food Image',
          aspectRatioPresets: [
            CropAspectRatioPreset.original,
            CropAspectRatioPreset.square,
            CropAspectRatioPresetCustom(),
          ],
        ),
        WebUiSettings(context: context),
      ],
    );
    return croppedFile != null ? File(croppedFile.path) : null;
  }

  Future<void> _analyseImage(
    File imageFile,
    LiteRtController controller,
  ) async {
    final croppedFile = await _cropImage(imageFile);
    if (croppedFile == null) return;

    await controller.predictImage(croppedFile);

    if (mounted && controller.result != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (context) =>
                  DetailPage(image: croppedFile, result: controller.result!),
        ),
      );
    }
  }

  Future<void> _takePictureFromPreview(LiteRtController controller) async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    try {
      final XFile file = await _cameraController!.takePicture();
      if (!mounted) return;
      await _analyseImage(File(file.path), controller);
    } catch (e) {
      debugPrint('Error taking picture (preview): $e');
    }
  }

  Future<void> _pickFromCamera(LiteRtController controller) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (file == null || !mounted) return;
      await _analyseImage(File(file.path), controller);
    } catch (e) {
      debugPrint('Error picking from camera: $e');
    }
  }

  Future<void> _pickFromGallery(LiteRtController controller) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (file == null || !mounted) return;
      await _analyseImage(File(file.path), controller);
    } catch (e) {
      debugPrint('Error picking from gallery: $e');
    }
  }

  void _runFabAction(VoidCallback action) {
    setState(() => _isFabExpanded = false);
    action();
  }

  Widget _miniFab({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          const SizedBox(width: 10),
          FloatingActionButton.small(
            heroTag: label,
            backgroundColor: color,
            onPressed: onTap,
            child: Icon(icon, color: Colors.white),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<LiteRtController>();
    final isReady = _isCameraReady && _isModelReady;
    final disabled = controller.isBusy;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Food Recognizer'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          if (isReady && _cameraController != null)
            SizedBox.expand(child: CameraPreview(_cameraController!))
          else
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.green),
                  SizedBox(height: 16),
                  Text('Initializing camera and model...'),
                ],
              ),
            ),

          if (controller.isBusy)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Identifying Food...',
                      style: TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
              ),
            ),

          if (_isFabExpanded)
            GestureDetector(
              onTap: () => setState(() => _isFabExpanded = false),
              behavior: HitTestBehavior.opaque,
              child: Container(color: Colors.transparent),
            ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child:
                  _isFabExpanded
                      ? Column(
                        key: const ValueKey('expanded'),
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          _miniFab(
                            icon: Icons.camera_alt,
                            color: Colors.green,
                            label: 'Live Camera',
                            onTap:
                                () => _runFabAction(
                                  () => _takePictureFromPreview(controller),
                                ),
                          ),
                          _miniFab(
                            icon: Icons.photo_camera,
                            color: Colors.teal,
                            label: 'System Camera',
                            onTap:
                                () => _runFabAction(
                                  () => _pickFromCamera(controller),
                                ),
                          ),
                          _miniFab(
                            icon: Icons.photo_library,
                            color: Colors.orange,
                            label: 'Gallery',
                            onTap:
                                () => _runFabAction(
                                  () => _pickFromGallery(controller),
                                ),
                          ),
                        ],
                      )
                      : const SizedBox.shrink(key: ValueKey('collapsed')),
            ),
            FloatingActionButton.large(
              heroTag: 'main_fab',
              onPressed:
                  disabled
                      ? null
                      : () => setState(() => _isFabExpanded = !_isFabExpanded),
              backgroundColor: disabled ? Colors.grey : Colors.green,
              tooltip: 'Take / Pick Photo',
              child: AnimatedRotation(
                turns: _isFabExpanded ? 0.125 : 0,
                duration: const Duration(milliseconds: 200),
                child: const Icon(Icons.add_a_photo, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
