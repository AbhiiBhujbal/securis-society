import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../api/api_client.dart';
import '../../controllers/access_controller.dart';
import '../../utils/colors.dart';

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final controller = Get.find<AccessController>();
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  bool _isProcessing = false;
  bool _showResult = false;
  bool _accessGranted = false;
  String _resultName = '';
  String _resultMessage = '';
  Timer? _dismissTimer;

  // Access point id — passed via route arguments or defaults to 1
  late final int _accessPointId;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    _accessPointId = (args is Map ? args['access_point_id'] : args) ?? 1;
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _scannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera scanner
          MobileScanner(
            controller: _scannerController,
            onDetect: _onBarcodeDetected,
          ),

          // Overlay with scanning frame
          _buildScanOverlay(),

          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back,
                          color: Colors.white, size: 28),
                      onPressed: () => Get.back(),
                    ),
                    const Expanded(
                      child: Text(
                        'Scan QR Code',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    // Flash toggle
                    IconButton(
                      icon: ValueListenableBuilder(
                        valueListenable: _scannerController,
                        builder: (context, state, child) {
                          return Icon(
                            state.torchState == TorchState.on
                                ? Icons.flash_on
                                : Icons.flash_off,
                            color: Colors.white,
                            size: 28,
                          );
                        },
                      ),
                      onPressed: () => _scannerController.toggleTorch(),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom instructions
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'Point camera at the QR code',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Camera switch
                    IconButton(
                      icon: const Icon(Icons.cameraswitch,
                          color: Colors.white, size: 32),
                      onPressed: () => _scannerController.switchCamera(),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Result overlay
          if (_showResult) _buildResultOverlay(),
        ],
      ),
    );
  }

  Widget _buildScanOverlay() {
    return CustomPaint(
      painter: _ScanOverlayPainter(),
      child: const SizedBox.expand(),
    );
  }

  Widget _buildResultOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.7),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _accessGranted
                      ? AppColors.approvedBg
                      : AppColors.rejectedBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _accessGranted ? Icons.check_circle : Icons.cancel,
                  color: _accessGranted ? AppColors.success : AppColors.error,
                  size: 48,
                ),
              ),
              const SizedBox(height: 20),

              // Status text
              Text(
                _accessGranted ? 'Access Granted' : 'Access Denied',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _accessGranted ? AppColors.success : AppColors.error,
                ),
              ),
              const SizedBox(height: 8),

              // Name
              if (_resultName.isNotEmpty)
                Text(
                  _resultName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),

              // Message
              if (_resultMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _resultMessage,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              const SizedBox(height: 20),

              // Progress indicator for auto-dismiss
              SizedBox(
                width: double.infinity,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 1.0, end: 0.0),
                  duration: const Duration(seconds: 3),
                  builder: (context, value, child) {
                    return LinearProgressIndicator(
                      value: value,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation(
                        _accessGranted ? AppColors.success : AppColors.error,
                      ),
                      minHeight: 3,
                      borderRadius: BorderRadius.circular(2),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onBarcodeDetected(BarcodeCapture capture) {
    if (_isProcessing || _showResult) return;

    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final code = barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;

    _processCode(code);
  }

  Future<void> _processCode(String code) async {
    _isProcessing = true;

    final response = await controller.verifyAccess(
      code,
      _accessPointId,
      'entry',
    );

    if (!mounted) return;

    final d = response['data'] ?? {};
    setState(() {
      _showResult = true;
      _accessGranted = response['success'] == true;
      _resultName = d['user_name'] ?? d['visitor_name'] ?? d['name'] ?? '';
      _resultMessage = response['message'] ?? '';
    });

    // Auto check-in visitor on successful QR scan
    if (_accessGranted && d['visitor_id'] != null) {
      ApiClient.put('visitors/${d['visitor_id']}/checkin');
    }

    // Auto-dismiss after 3 seconds and resume scanning
    _dismissTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _showResult = false;
          _isProcessing = false;
        });
      }
    });
  }
}

// ─── Scan Frame Overlay Painter ─────────────────────────────
class _ScanOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final frameSize = size.width * 0.7;
    final left = (size.width - frameSize) / 2;
    final top = (size.height - frameSize) / 2.5;

    // Semi-transparent background
    final bgPaint = Paint()..color = Colors.black.withOpacity(0.4);
    final framePath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, frameSize, frameSize),
        const Radius.circular(16),
      ))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(framePath, bgPaint);

    // Frame border
    final borderPaint = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, frameSize, frameSize),
        const Radius.circular(16),
      ),
      borderPaint,
    );

    // Corner accents
    final cornerPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const cornerLength = 30.0;

    // Top-left
    canvas.drawLine(
        Offset(left, top + 16), Offset(left, top + cornerLength + 16), cornerPaint);
    canvas.drawLine(
        Offset(left + 16, top), Offset(left + cornerLength + 16, top), cornerPaint);

    // Top-right
    canvas.drawLine(Offset(left + frameSize, top + 16),
        Offset(left + frameSize, top + cornerLength + 16), cornerPaint);
    canvas.drawLine(Offset(left + frameSize - 16, top),
        Offset(left + frameSize - cornerLength - 16, top), cornerPaint);

    // Bottom-left
    canvas.drawLine(Offset(left, top + frameSize - 16),
        Offset(left, top + frameSize - cornerLength - 16), cornerPaint);
    canvas.drawLine(Offset(left + 16, top + frameSize),
        Offset(left + cornerLength + 16, top + frameSize), cornerPaint);

    // Bottom-right
    canvas.drawLine(Offset(left + frameSize, top + frameSize - 16),
        Offset(left + frameSize, top + frameSize - cornerLength - 16), cornerPaint);
    canvas.drawLine(Offset(left + frameSize - 16, top + frameSize),
        Offset(left + frameSize - cornerLength - 16, top + frameSize), cornerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
