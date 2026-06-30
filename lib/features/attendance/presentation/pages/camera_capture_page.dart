import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/widgets/app_snackbar.dart';

/// Halaman kamera untuk mengambil selfie absensi.
///
/// Mengembalikan [XFile] foto via `Navigator.pop`, atau `null` bila dibatalkan.
/// Default memakai kamera depan (selfie).
class CameraCapturePage extends StatefulWidget {
  const CameraCapturePage({super.key});

  @override
  State<CameraCapturePage> createState() => _CameraCapturePageState();
}

class _CameraCapturePageState extends State<CameraCapturePage>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  bool _initializing = true;
  bool _capturing = false;
  String? _error;

  /// True bila izin ditolak permanen → arahkan ke pengaturan.
  bool _permanentlyDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setup();
  }

  Future<void> _setup() async {
    setState(() {
      _initializing = true;
      _error = null;
      _permanentlyDenied = false;
    });

    // 1) Minta izin kamera LEBIH DULU (sebelum init), agar dialog izin tidak
    //    memicu lifecycle inactive di tengah inisialisasi kamera.
    final status = await Permission.camera.request();
    if (!mounted) return;
    if (!status.isGranted) {
      setState(() {
        _error = status.isPermanentlyDenied
            ? 'Izin kamera ditolak permanen. Aktifkan dari Pengaturan aplikasi.'
            : 'Aplikasi memerlukan izin kamera untuk mengambil selfie.';
        _permanentlyDenied = status.isPermanentlyDenied;
        _initializing = false;
      });
      return;
    }

    // 2) Setelah izin diberikan, baru inisialisasi kamera.
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _error = 'Kamera tidak tersedia pada perangkat ini.';
          _initializing = false;
        });
        return;
      }
      // Pilih kamera depan bila ada.
      _cameraIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      if (_cameraIndex < 0) _cameraIndex = 0;
      await _initController(_cameras[_cameraIndex]);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal mengakses kamera. Coba lagi.';
        _initializing = false;
      });
    }
  }

  Future<void> _initController(CameraDescription camera) async {
    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    _controller = controller;
    await controller.initialize();
    if (!mounted) return;
    setState(() => _initializing = false);
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    setState(() => _initializing = true);
    await _controller?.dispose();
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _initController(_cameras[_cameraIndex]);
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _capturing) {
      return;
    }
    setState(() => _capturing = true);
    try {
      final file = await controller.takePicture();
      if (!mounted) return;
      Navigator.of(context).pop(file);
    } catch (e) {
      if (!mounted) return;
      setState(() => _capturing = false);
      AppSnackbar.error(context, 'Gagal mengambil foto. Coba lagi.');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    // Jangan tangani 'inactive' (terjadi saat dialog izin muncul) agar tidak
    // men-dispose kamera di tengah inisialisasi. Hanya bereaksi saat benar-benar
    // ke background (paused) atau kembali (resumed).
    if (state == AppLifecycleState.paused) {
      controller?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      if (_error == null &&
          _cameras.isNotEmpty &&
          (controller == null || !controller.value.isInitialized)) {
        _initController(_cameras[_cameraIndex]);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Ambil Selfie'),
        actions: [
          if (_cameras.length > 1 && !_initializing)
            IconButton(
              icon: const Icon(Icons.cameraswitch_outlined),
              onPressed: _switchCamera,
              tooltip: 'Ganti kamera',
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography_outlined,
                  color: Colors.white70, size: 64),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 20),
              _permanentlyDenied
                  ? FilledButton.icon(
                      onPressed: openAppSettings,
                      icon: const Icon(Icons.settings),
                      label: const Text('Buka Pengaturan'),
                    )
                  : FilledButton.icon(
                      onPressed: _setup,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
            ],
          ),
        ),
      );
    }

    if (_initializing || _controller == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return Column(
      children: [
        const Spacer(),
        // Preview kamera berbentuk lingkaran.
        Center(child: _CircularPreview(controller: _controller!)),
        const SizedBox(height: 20),
        const Text(
          'Posisikan wajah di dalam lingkaran',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const Spacer(),
        // Tombol ambil foto.
        GestureDetector(
          onTap: _capture,
          child: Container(
            height: 76,
            width: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: Colors.white38, width: 4),
            ),
            child: _capturing
                ? const Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                : const Icon(Icons.camera_alt, color: Colors.black87, size: 32),
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}

/// Preview kamera yang dipotong menjadi lingkaran (BoxFit.cover, tanpa distorsi).
class _CircularPreview extends StatelessWidget {
  const _CircularPreview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context).width * 0.78;
    final preview = controller.value.previewSize;
    // previewSize berorientasi landscape → tukar sisi untuk potret.
    final previewW = preview?.height ?? size;
    final previewH = preview?.width ?? size;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: ClipOval(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: previewW,
            height: previewH,
            child: CameraPreview(controller),
          ),
        ),
      ),
    );
  }
}
