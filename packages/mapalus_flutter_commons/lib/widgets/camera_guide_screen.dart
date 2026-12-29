import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/theme/theme.dart';
import 'package:mapalus_flutter_commons/widgets/mapalus_ds/m_loading.dart';

/// A full-screen camera view with a rectangular framing guide overlay.
///
/// Returns the captured [File] via `Navigator.pop(context, file)`.
/// Returns `null` if the user dismisses without capturing.
class CameraGuideScreen extends StatefulWidget {
  const CameraGuideScreen({
    super.key,
    this.guideAspectRatio = 1024 / 720,
    this.guideLabel = 'Posisikan objek di dalam bingkai',
    this.frontCamera = false,
  });

  /// Aspect ratio of the rectangular guide frame (width / height).
  final double guideAspectRatio;

  /// Helper text displayed above the guide frame.
  final String guideLabel;

  /// For a selfie.
  final bool frontCamera;

  @override
  State<CameraGuideScreen> createState() => _CameraGuideScreenState();
}

class _CameraGuideScreenState extends State<CameraGuideScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _isInitialized = false;
  String? _errorMessage;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _errorMessage = 'Kamera tidak tersedia');
        return;
      }

      final wanted = widget.frontCamera
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == wanted,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) {
        unawaited(controller.dispose());
        return;
      }

      setState(() {
        _controller = controller;
        _isInitialized = true;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Gagal membuka kamera: $e');
      }
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _isCapturing) {
      return;
    }

    setState(() => _isCapturing = true);

    try {
      final xFile = await controller.takePicture();
      final file = File(xFile.path);

      if (mounted) {
        Navigator.of(context).pop(file);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCapturing = false;
          _errorMessage = 'Gagal mengambil foto: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: Theme.of(context).appBarTheme.systemOverlayStyle!,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: _errorMessage != null
            ? _buildError()
            : _isInitialized
            ? _buildCameraView()
            : _buildLoading(),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(child: MLoading());
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.camera_alt_outlined,
              size: 48,
              color: context.colors.inkLo,
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: context.text.body.copyWith(color: context.colors.inkLo),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Kembali',
                style: context.text.button.copyWith(
                  color: context.colors.brand,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraView() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera preview — fill the screen
        Center(child: CameraPreview(_controller!)),

        // Semi-transparent overlay with rectangular cutout
        _GuideOverlay(
          aspectRatio: widget.guideAspectRatio,
          label: widget.guideLabel,
        ),

        // Close button
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 12,
          child: _buildCloseButton(),
        ),

        // Capture button
        Positioned(
          bottom: MediaQuery.of(context).padding.bottom + 32,
          left: 0,
          right: 0,
          child: Center(child: _buildCaptureButton()),
        ),
      ],
    );
  }

  Widget _buildCloseButton() {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(120),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
      ),
    );
  }

  Widget _buildCaptureButton() {
    return GestureDetector(
      onTap: _isCapturing ? null : _capture,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
        padding: const EdgeInsets.all(4),
        child: Container(
          decoration: BoxDecoration(
            color: _isCapturing
                ? context.colors.brand.withAlpha(120)
                : context.colors.brand,
            shape: BoxShape.circle,
          ),
          child: _isCapturing
              ? const Padding(
                  padding: EdgeInsets.all(18),
                  child: Center(child: MLoading(size: 32, color: Colors.white)),
                )
              : null,
        ),
      ),
    );
  }
}

// ─── Guide overlay painter ────────────────────────────────────────────────────

class _GuideOverlay extends StatelessWidget {
  const _GuideOverlay({required this.aspectRatio, required this.label});

  final double aspectRatio;
  final String label;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenW = constraints.maxWidth;
        final screenH = constraints.maxHeight;

        // Guide rect: 85% of screen width, height derived from aspect ratio
        final guideW = screenW * 0.85;
        final guideH = guideW / aspectRatio;

        // Center it vertically, shifted slightly up
        final guideLeft = (screenW - guideW) / 2;
        final guideTop = (screenH - guideH) / 2 - 30;

        final guideRect = Rect.fromLTWH(guideLeft, guideTop, guideW, guideH);

        return Stack(
          children: [
            // Dark overlay with cutout
            CustomPaint(
              size: Size(screenW, screenH),
              painter: _OverlayPainter(guideRect: guideRect),
            ),

            // Guide border (rounded rect)
            Positioned(
              left: guideRect.left,
              top: guideRect.top,
              child: Container(
                width: guideRect.width,
                height: guideRect.height,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: context.colors.brand.withAlpha(180),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            // Corner accents
            ..._buildCornerAccents(context, guideRect),

            // Label text
            Positioned(
              left: guideRect.left,
              right: screenW - guideRect.right,
              top: guideRect.top - 36,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: context.text.small.copyWith(
                  color: Colors.white.withAlpha(200),
                  fontSize: 13,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _buildCornerAccents(BuildContext context, Rect rect) {
    const size = 20.0;
    const thickness = 3.0;
    final color = context.colors.brand;

    return [
      // Top-left
      Positioned(
        left: rect.left - 1,
        top: rect.top - 1,
        child: _CornerAccent(
          size: size,
          thickness: thickness,
          color: color,
          topLeft: true,
        ),
      ),
      // Top-right
      Positioned(
        right:
            (WidgetsBinding
                    .instance
                    .platformDispatcher
                    .views
                    .first
                    .physicalSize
                    .width /
                WidgetsBinding
                    .instance
                    .platformDispatcher
                    .views
                    .first
                    .devicePixelRatio) -
            rect.right -
            1,
        top: rect.top - 1,
        child: _CornerAccent(
          size: size,
          thickness: thickness,
          color: color,
          topRight: true,
        ),
      ),
      // Bottom-left
      Positioned(
        left: rect.left - 1,
        bottom:
            (WidgetsBinding
                    .instance
                    .platformDispatcher
                    .views
                    .first
                    .physicalSize
                    .height /
                WidgetsBinding
                    .instance
                    .platformDispatcher
                    .views
                    .first
                    .devicePixelRatio) -
            rect.bottom -
            1,
        child: _CornerAccent(
          size: size,
          thickness: thickness,
          color: color,
          bottomLeft: true,
        ),
      ),
      // Bottom-right
      Positioned(
        right:
            (WidgetsBinding
                    .instance
                    .platformDispatcher
                    .views
                    .first
                    .physicalSize
                    .width /
                WidgetsBinding
                    .instance
                    .platformDispatcher
                    .views
                    .first
                    .devicePixelRatio) -
            rect.right -
            1,
        bottom:
            (WidgetsBinding
                    .instance
                    .platformDispatcher
                    .views
                    .first
                    .physicalSize
                    .height /
                WidgetsBinding
                    .instance
                    .platformDispatcher
                    .views
                    .first
                    .devicePixelRatio) -
            rect.bottom -
            1,
        child: _CornerAccent(
          size: size,
          thickness: thickness,
          color: color,
          bottomRight: true,
        ),
      ),
    ];
  }
}

class _CornerAccent extends StatelessWidget {
  const _CornerAccent({
    required this.size,
    required this.thickness,
    required this.color,
    this.topLeft = false,
    this.topRight = false,
    this.bottomLeft = false,
    this.bottomRight = false,
  });

  final double size;
  final double thickness;
  final Color color;
  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CornerPainter(
          thickness: thickness,
          color: color,
          topLeft: topLeft,
          topRight: topRight,
          bottomLeft: bottomLeft,
          bottomRight: bottomRight,
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  _CornerPainter({
    required this.thickness,
    required this.color,
    this.topLeft = false,
    this.topRight = false,
    this.bottomLeft = false,
    this.bottomRight = false,
  });

  final double thickness;
  final Color color;
  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (topLeft) {
      canvas.drawLine(const Offset(0, 0), Offset(size.width, 0), paint);
      canvas.drawLine(const Offset(0, 0), Offset(0, size.height), paint);
    }
    if (topRight) {
      canvas.drawLine(const Offset(0, 0), Offset(size.width, 0), paint);
      canvas.drawLine(
        Offset(size.width, 0),
        Offset(size.width, size.height),
        paint,
      );
    }
    if (bottomLeft) {
      canvas.drawLine(
        Offset(0, size.height),
        Offset(size.width, size.height),
        paint,
      );
      canvas.drawLine(const Offset(0, 0), Offset(0, size.height), paint);
    }
    if (bottomRight) {
      canvas.drawLine(
        Offset(0, size.height),
        Offset(size.width, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(size.width, 0),
        Offset(size.width, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter({required this.guideRect});

  final Rect guideRect;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withAlpha(150);

    // Draw full-screen rect, then cut out the guide area
    final fullRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final cutout = RRect.fromRectAndRadius(
      guideRect,
      const Radius.circular(12),
    );

    final path = Path()
      ..addRect(fullRect)
      ..addRRect(cutout);
    path.fillType = PathFillType.evenOdd;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter oldDelegate) =>
      guideRect != oldDelegate.guideRect;
}
