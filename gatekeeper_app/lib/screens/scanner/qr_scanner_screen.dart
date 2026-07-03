import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  MobileScannerController? _scannerController;
  bool _isProcessing = false;
  bool _showResult = false;
  Map<String, dynamic> _scanResult = {};
  bool _torchOn = false;
  final _pinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing || _showResult) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    setState(() => _isProcessing = true);
    await _verifyCode(barcode.rawValue!);
  }

  Future<void> _verifyCode(String code) async {
    try {
      final response = await ApiClient.post('access/verify-qr', body: {
        'qr_code': code,
      });

      if (response['success'] == true) {
        setState(() {
          _scanResult = response['data'] ?? {};
          _showResult = true;
          _isProcessing = false;
        });
      } else {
        setState(() => _isProcessing = false);
        AppHelpers.showError(response['message'] ?? 'Invalid QR code');
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      AppHelpers.showError('Failed to verify QR code');
    }
  }

  Future<void> _checkIn() async {
    setState(() => _isProcessing = true);
    try {
      final response = await ApiClient.post('guard/check-in', body: {
        'visitor_id': _scanResult['visitor_id'] ?? _scanResult['id'],
      });
      if (response['success'] == true) {
        AppHelpers.showSuccess('Check-in successful');
        Get.back();
      } else {
        AppHelpers.showError(response['message'] ?? 'Check-in failed');
      }
    } catch (e) {
      AppHelpers.showError('Check-in failed');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _verifyPin() async {
    final pin = _pinController.text.trim();
    if (pin.isEmpty || pin.length < 4) {
      AppHelpers.showError('Enter a valid PIN');
      return;
    }
    setState(() => _isProcessing = true);
    try {
      final response = await ApiClient.post('access/verify-pin', body: {
        'pin': pin,
      });
      if (response['success'] == true) {
        setState(() {
          _scanResult = response['data'] ?? {};
          _showResult = true;
          _isProcessing = false;
        });
      } else {
        setState(() => _isProcessing = false);
        AppHelpers.showError(response['message'] ?? 'Invalid PIN');
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      AppHelpers.showError('Verification failed');
    }
  }

  void _resetScanner() {
    setState(() {
      _showResult = false;
      _scanResult = {};
      _isProcessing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera
          if (!_showResult)
            MobileScanner(
              controller: _scannerController,
              onDetect: _onDetect,
            ),

          // Scan overlay
          if (!_showResult) _buildScanOverlay(),

          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                    onPressed: () => Get.back(),
                  ),
                  if (!_showResult)
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            _torchOn ? Icons.flash_on : Icons.flash_off,
                            color: _torchOn ? AppColors.accent : Colors.white,
                          ),
                          onPressed: () {
                            _scannerController?.toggleTorch();
                            setState(() => _torchOn = !_torchOn);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.cameraswitch, color: Colors.white),
                          onPressed: () => _scannerController?.switchCamera(),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          // Loading
          if (_isProcessing && !_showResult)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.accent),
                    SizedBox(height: 16),
                    Text('Verifying...', style: TextStyle(color: Colors.white, fontSize: 16)),
                  ],
                ),
              ),
            ),

          // Result card
          if (_showResult) _buildResultCard(),

          // Manual entry button
          if (!_showResult)
            Positioned(
              bottom: 40,
              left: 24,
              right: 24,
              child: SafeArea(
                child: ElevatedButton.icon(
                  onPressed: _showManualEntry,
                  icon: const Icon(Icons.keyboard, size: 20),
                  label: const Text('Enter PIN Manually'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.15),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScanOverlay() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.accent, width: 2.5),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Stack(
              children: [
                // Corner accents
                for (final alignment in [
                  Alignment.topLeft,
                  Alignment.topRight,
                  Alignment.bottomLeft,
                  Alignment.bottomRight,
                ])
                  Align(
                    alignment: alignment,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        border: Border(
                          top: alignment == Alignment.topLeft || alignment == Alignment.topRight
                              ? const BorderSide(color: AppColors.accent, width: 4)
                              : BorderSide.none,
                          bottom: alignment == Alignment.bottomLeft || alignment == Alignment.bottomRight
                              ? const BorderSide(color: AppColors.accent, width: 4)
                              : BorderSide.none,
                          left: alignment == Alignment.topLeft || alignment == Alignment.bottomLeft
                              ? const BorderSide(color: AppColors.accent, width: 4)
                              : BorderSide.none,
                          right: alignment == Alignment.topRight || alignment == Alignment.bottomRight
                              ? const BorderSide(color: AppColors.accent, width: 4)
                              : BorderSide.none,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Align QR code within the frame',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    final name = _scanResult['visitor_name'] ?? _scanResult['name'] ?? 'Visitor';
    final flat = _scanResult['flat_number'] ?? '';
    final purpose = _scanResult['purpose'] ?? '';
    final status = _scanResult['status'] ?? 'valid';
    final isValid = status == 'valid' || status == 'approved' || status == 'expected';

    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Status icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: isValid
                      ? AppColors.success.withOpacity(0.1)
                      : AppColors.error.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isValid ? Icons.check_circle : Icons.cancel,
                  size: 48,
                  color: isValid ? AppColors.success : AppColors.error,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isValid ? 'Valid Entry Pass' : 'Invalid / Expired',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isValid ? AppColors.success : AppColors.error,
                ),
              ),
              const SizedBox(height: 32),
              // Details card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 10)],
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: AppColors.accent.withOpacity(0.1),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _detailRow('Flat', flat),
                    _detailRow('Purpose', purpose),
                    _detailRow('Status', status.toString().toUpperCase()),
                    if (_scanResult['phone'] != null)
                      _detailRow('Phone', _scanResult['phone']),
                    if (_scanResult['vehicle_number'] != null)
                      _detailRow('Vehicle', _scanResult['vehicle_number']),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              // Action buttons
              if (isValid)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isProcessing ? null : _checkIn,
                    icon: const Icon(Icons.login),
                    label: _isProcessing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Check In', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: _resetScanner,
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    side: const BorderSide(color: AppColors.divider),
                  ),
                  child: const Text('Scan Another'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  void _showManualEntry() {
    _pinController.clear();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Enter Visitor PIN',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            const Text(
              'Enter the PIN code shared with the visitor',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: 8,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: '------',
                hintStyle: TextStyle(color: AppColors.textHint, letterSpacing: 8),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  Get.back();
                  _verifyPin();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: const Text('Verify PIN', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
