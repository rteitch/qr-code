import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/utils/constants.dart';
import '../../../models/scan_history.dart';
import '../../history/providers/history_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../widgets/scanner_overlay.dart';
import '../widgets/zoom_slider.dart';

class ScannerPage extends ConsumerStatefulWidget {
  const ScannerPage({super.key});

  @override
  ConsumerState<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends ConsumerState<ScannerPage>
    with WidgetsBindingObserver {
  final ImagePicker _imagePicker = ImagePicker();
  final ValueNotifier<double> _zoomNotifier =
      ValueNotifier<double>(AppConstants.minZoom);

  late MobileScannerController _controller;
  late bool _activeAutoZoom;
  int _controllerEpoch = 0;

  bool _isProcessing = false;
  bool _isRoutePaused = false;
  bool _isAnalyzingImage = false;
  bool _hasMultiLens = false;
  double _pinchBaseZoom = AppConstants.minZoom;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activeAutoZoom = ref.read(settingsProvider).autoZoomEnabled;
    _controller = _createController(_activeAutoZoom);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isRoutePaused && !_isProcessing) {
        unawaited(_safeStart());
      }
    });
    unawaited(_detectSupportedLenses());
  }

  static const List<BarcodeFormat> _supportedFormats = [
    BarcodeFormat.qrCode,
    BarcodeFormat.ean13,
    BarcodeFormat.ean8,
    BarcodeFormat.code128,
    BarcodeFormat.upcA,
    BarcodeFormat.upcE,
    BarcodeFormat.dataMatrix,
  ];

  MobileScannerController _createController(bool autoZoom) {
    return MobileScannerController(
      autoStart: false,
      autoZoom: autoZoom,
      detectionSpeed: DetectionSpeed.normal,
      detectionTimeoutMs: 250,
      formats: _supportedFormats,
      returnImage: false,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _zoomNotifier.dispose();
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_controller.value.hasCameraPermission) return;

    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
        unawaited(_safeStop());
      case AppLifecycleState.resumed:
        if (!_isRoutePaused && !_isProcessing) {
          unawaited(_safeStart());
        }
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        break;
    }
  }

  Future<void> _detectSupportedLenses() async {
    try {
      final lenses =
          await _controller.getSupportedLenses(facing: CameraFacing.back);
      final specific =
          lenses.where((lens) => lens != CameraLensType.any).toSet();
      if (mounted && specific.length > 1) {
        setState(() => _hasMultiLens = true);
      }
    } catch (_) {
      // Single lens or platform does not expose lens metadata.
    }
  }

  Future<void> _safeStart() async {
    if (!mounted || _controller.value.isRunning || _controller.value.isStarting) {
      return;
    }
    try {
      await _controller.start();
    } catch (e) {
      debugPrint('Scanner start error: $e');
    }
  }

  Future<void> _safePause() async {
    if (!_controller.value.isRunning) return;
    try {
      await _controller.pause();
    } catch (e) {
      debugPrint('Scanner pause error: $e');
    }
  }

  Future<void> _safeStop() async {
    if (!_controller.value.isRunning) return;
    try {
      await _controller.stop();
    } catch (e) {
      debugPrint('Scanner stop error: $e');
    }
  }

  void _recreateController({bool? autoZoom}) {
    final oldController = _controller;
    final nextAutoZoom = autoZoom ?? _activeAutoZoom;
    _activeAutoZoom = nextAutoZoom;
    _zoomNotifier.value = AppConstants.minZoom;

    setState(() {
      _controllerEpoch++;
      _controller = _createController(nextAutoZoom);
    });

    unawaited(oldController.dispose());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isRoutePaused && !_isProcessing) {
        unawaited(_safeStart());
      }
    });
    unawaited(_detectSupportedLenses());
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing || _isRoutePaused) return;
    final code = _extractCode(capture);
    if (code == null) return;
    unawaited(_handleDetectedCode(code));
  }

  String? _extractCode(BarcodeCapture? capture) {
    if (capture == null || capture.barcodes.isEmpty) return null;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue ?? barcode.displayValue;
      if (value != null && value.trim().isNotEmpty) {
        return value;
      }
    }
    return null;
  }

  Future<void> _handleDetectedCode(String code) async {
    if (_isProcessing) return;
    _isProcessing = true;

    final settings = ref.read(settingsProvider);
    if (settings.hapticEnabled) {
      unawaited(HapticFeedback.mediumImpact());
    }

    // Pause camera immediately without blocking navigation on SQLite I/O.
    unawaited(_safePause());

    final type = ScanHistory.detectType(code);
    if (settings.saveHistoryEnabled) {
      final scan = ScanHistory(
        content: code,
        type: type,
        scannedAt: DateTime.now(),
      );
      unawaited(ref.read(historyProvider.notifier).addScan(scan));
    }

    if (!mounted) {
      _isProcessing = false;
      return;
    }

    await context.push('/result', extra: {'content': code, 'type': type});

    if (!mounted) return;
    _isProcessing = false;
    if (!_isRoutePaused) {
      await _safeStart();
    }
  }

  Future<void> _openRoute(String route) async {
    if (_isRoutePaused || _isProcessing) return;
    _isRoutePaused = true;
    await _safePause();

    if (!mounted) return;
    await context.push(route);

    if (!mounted) return;
    _isRoutePaused = false;

    final desiredAutoZoom = ref.read(settingsProvider).autoZoomEnabled;
    if (desiredAutoZoom != _activeAutoZoom) {
      _recreateController(autoZoom: desiredAutoZoom);
    } else {
      await _safeStart();
    }
  }

  Future<void> _scanFromGallery() async {
    if (_isRoutePaused || _isProcessing || _isAnalyzingImage) return;
    _isRoutePaused = true;
    await _safePause();

    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (!mounted) return;

      if (picked == null) {
        _isRoutePaused = false;
        await _safeStart();
        return;
      }

      setState(() => _isAnalyzingImage = true);
      final capture = await _controller.analyzeImage(
        picked.path,
        formats: _supportedFormats,
      );
      if (!mounted) return;
      setState(() => _isAnalyzingImage = false);

      final code = _extractCode(capture);
      if (code != null) {
        _isRoutePaused = false;
        await _handleDetectedCode(code);
        return;
      }

      _showSnackBar(AppStrings.noQrInImage);
      _isRoutePaused = false;
      await _safeStart();
    } catch (e) {
      debugPrint('Gallery scan error: $e');
      if (mounted) {
        setState(() => _isAnalyzingImage = false);
        _showSnackBar('Gagal membaca gambar dari galeri');
      }
      _isRoutePaused = false;
      await _safeStart();
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppConstants.cardDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
  }

  Future<void> _toggleFlash() async {
    try {
      await _controller.toggleTorch();
    } catch (e) {
      debugPrint('Flash toggle error: $e');
    }
  }

  Future<void> _switchCameraOrLens() async {
    try {
      _zoomNotifier.value = AppConstants.minZoom;
      if (_hasMultiLens) {
        await _controller.switchCamera(const ToggleLensType());
      } else {
        await _controller.switchCamera(const ToggleDirection());
      }
    } catch (e) {
      debugPrint('Camera switch error: $e');
    }
  }

  void _applyZoom(double zoom) {
    final clamped = zoom.clamp(AppConstants.minZoom, AppConstants.maxZoom);
    _zoomNotifier.value = clamped;
    final normalized = ZoomSlider.toNormalizedScale(
      clamped,
      AppConstants.minZoom,
      AppConstants.maxZoom,
    );
    unawaited(
      _controller.setZoomScale(normalized).catchError((Object e) {
        debugPrint('Zoom error: $e');
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppConstants.primaryColor.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GestureDetector(
                          onScaleStart: (_) {
                            _pinchBaseZoom = _zoomNotifier.value;
                          },
                          onScaleUpdate: (details) {
                            if (details.pointerCount < 2) return;
                            _applyZoom(_pinchBaseZoom * details.scale);
                          },
                          child: MobileScanner(
                            key: ValueKey(_controllerEpoch),
                            controller: _controller,
                            tapToFocus: true,
                            onDetect: _onDetect,
                            overlayBuilder: (context, constraints) =>
                                const ScannerOverlay(),
                            errorBuilder: (context, error) =>
                                _buildErrorView(error),
                            placeholderBuilder: (context) =>
                                _buildPlaceholder(),
                          ),
                        ),
                        if (_isAnalyzingImage)
                          const ColoredBox(
                            color: Color(0xB3000000),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(
                                    color: AppConstants.accentCyan,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Memindai gambar...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _scanFromGallery,
                    icon: const Icon(
                      Icons.photo_library_outlined,
                      size: 18,
                      color: AppConstants.accentCyan,
                    ),
                    label: const Text(
                      AppStrings.scanFromGallery,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppConstants.primaryColor.withValues(alpha: 0.6),
                      ),
                      backgroundColor: AppConstants.cardDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ValueListenableBuilder<double>(
                      valueListenable: _zoomNotifier,
                      builder: (context, zoom, _) {
                        return ZoomSlider(
                          value: zoom,
                          min: AppConstants.minZoom,
                          max: AppConstants.maxZoom,
                          onChanged: _applyZoom,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            AppStrings.scanner,
            style: TextStyle(
              color: AppConstants.textLight,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<MobileScannerState>(
                valueListenable: _controller,
                builder: (context, state, _) {
                  final torch = state.torchState;
                  final unavailable = torch == TorchState.unavailable;
                  final isOn = torch == TorchState.on;
                  return IconButton(
                    onPressed: unavailable ? null : _toggleFlash,
                    icon: Icon(
                      isOn ? Icons.flash_on : Icons.flash_off,
                      color: unavailable
                          ? Colors.white24
                          : (isOn ? Colors.amberAccent : AppConstants.textLight),
                    ),
                    tooltip: isOn ? 'Matikan Flash' : 'Nyalakan Flash',
                  );
                },
              ),
              ValueListenableBuilder<MobileScannerState>(
                valueListenable: _controller,
                builder: (context, state, _) {
                  final hasMultipleCameras = (state.availableCameras ?? 0) >= 2;
                  if (!_hasMultiLens && !hasMultipleCameras) {
                    return const SizedBox.shrink();
                  }

                  if (_hasMultiLens) {
                    final label = switch (state.cameraLensType) {
                      CameraLensType.wide => '0.5x',
                      CameraLensType.zoom => 'Tele',
                      CameraLensType.normal || CameraLensType.any => '1x',
                    };
                    return TextButton(
                      onPressed: _switchCameraOrLens,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        foregroundColor: AppConstants.accentCyan,
                      ),
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }

                  return IconButton(
                    onPressed: _switchCameraOrLens,
                    icon: const Icon(
                      Icons.cameraswitch,
                      color: AppConstants.textLight,
                    ),
                    tooltip: 'Ganti Kamera',
                  );
                },
              ),
              IconButton(
                onPressed: () => _openRoute('/history'),
                icon: const Icon(
                  Icons.history,
                  color: AppConstants.textLight,
                ),
                tooltip: AppStrings.history,
              ),
              IconButton(
                onPressed: () => _openRoute('/settings'),
                icon: const Icon(
                  Icons.settings,
                  color: AppConstants.textLight,
                ),
                tooltip: AppStrings.settings,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return const ColoredBox(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppConstants.accentCyan),
            SizedBox(height: 16),
            Text(
              'Memulai kamera...',
              style: TextStyle(color: Colors.white60, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView(MobileScannerException error) {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.videocam_off,
                color: Colors.white38,
                size: 56,
              ),
              const SizedBox(height: 16),
              const Text(
                'Kamera tidak tersedia',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _getErrorMessage(error.errorCode),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, fontSize: 13),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _recreateController(),
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getErrorMessage(MobileScannerErrorCode errorCode) {
    switch (errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return 'Izin kamera ditolak. Berikan izin kamera di Pengaturan perangkat.';
      case MobileScannerErrorCode.unsupported:
        return 'Kamera tidak didukung pada perangkat ini.';
      case MobileScannerErrorCode.controllerUninitialized:
      case MobileScannerErrorCode.controllerInitializing:
        return 'Scanner belum siap. Coba lagi.';
      default:
        return 'Terjadi kesalahan saat mengakses kamera.';
    }
  }
}
