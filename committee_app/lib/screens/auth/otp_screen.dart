import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _controllers =
  List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  bool _isLoading = false;
  bool _isResending = false;
  int _resendTimer = 30;
  Timer? _timer;

  String get _phone => Get.arguments?['phone'] ?? '';

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  void _startTimer() {
    _resendTimer = 30;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendTimer > 0) {
        setState(() => _resendTimer--);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _otp => _controllers.map((c) => c.text).join();

  // ✅ Generate unique device ID
  String _getDeviceId() {
    final storage = GetStorage();
    String? deviceId = storage.read('device_id');

    if (deviceId == null) {
      deviceId = 'device_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecondsSinceEpoch}';
      storage.write('device_id', deviceId);
      print('🆕 New Device ID Created: $deviceId');
    } else {
      print('📱 Existing Device ID: $deviceId');
    }

    return deviceId;
  }

  // ✅ Fixed verify OTP with firebase_uid
  Future<void> _verifyOtp() async {
    if (_otp.length != 6) {
      AppHelpers.showError('Please enter complete OTP');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final deviceId = _getDeviceId();

      // Debug print
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('📞 Phone: $_phone');
      print('🔑 OTP: $_otp');
      print('🆔 Device ID: $deviceId');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // ✅ IMPORTANT: firebase_uid add kiya hai
      final response = await ApiClient.post('auth/verify-otp', body: {
        'phone': _phone,
        'otp': _otp,
        'role': 'committee',
        'firebase_uid': deviceId,  // ✅ YEH LINE ADD KI HAI
      });

      print('📥 Response: ${response}');

      if (response['success'] == true) {
        final data = response['data'] ?? {};
        final storage = GetStorage();
        await storage.write(AppConstants.keyAuthToken, data['token']);
        await storage.write(AppConstants.keyUserId, data['user_id']);
        await storage.write(AppConstants.keyUserName, data['name'] ?? '');
        await storage.write(AppConstants.keyUserPhone, _phone);
        await storage.write(AppConstants.keySocietyId, data['society_id']);
        await storage.write(AppConstants.keySocietyName, data['society_name'] ?? '');
        // Save device ID also
        await storage.write('device_id', deviceId);
        AppHelpers.showSuccess('Welcome back!');
        Get.offAllNamed('/home');
      } else {
        AppHelpers.showError(response['message'] ?? 'Invalid OTP');
      }
    } catch (e) {
      print(' Error: $e');
      AppHelpers.showError('Verification failed. Try again.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Fixed resend OTP with firebase_uid
  Future<void> _resendOtp() async {
    if (_resendTimer > 0) return;
    setState(() => _isResending = true);
    try {
      final deviceId = _getDeviceId();

      // ✅ IMPORTANT: firebase_uid add kiya hai
      final response = await ApiClient.post('auth/send-otp', body: {
        'phone': _phone,
        'role': 'committee',
        'firebase_uid': deviceId,  // ✅ YEH LINE ADD KI HAI
      });

      if (response['success'] == true) {
        AppHelpers.showSuccess('OTP resent successfully');
        _startTimer();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to resend OTP');
      }
    } catch (e) {
      print('❌ Resend Error: $e');
      AppHelpers.showError('Failed to resend OTP');
    } finally {
      setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Verify OTP',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the 6-digit code sent to $_phone',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 40),
            // OTP boxes
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(6, (i) {
                return SizedBox(
                  width: 48,
                  height: 56,
                  child: TextFormField(
                    controller: _controllers[i],
                    focusNode: _focusNodes[i],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 1,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                        const BorderSide(color: AppColors.accent, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onChanged: (val) {
                      if (val.isNotEmpty && i < 5) {
                        _focusNodes[i + 1].requestFocus();
                      }
                      if (val.isEmpty && i > 0) {
                        _focusNodes[i - 1].requestFocus();
                      }
                      if (_otp.length == 6) {
                        _verifyOtp();
                      }
                    },
                  ),
                );
              }),
            ),
            const SizedBox(height: 32),
            // Verify button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _verifyOtp,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
                    : const Text(
                  'Verify OTP',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Resend
            Center(
              child: _resendTimer > 0
                  ? Text(
                'Resend OTP in ${_resendTimer}s',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              )
                  : TextButton(
                onPressed: _isResending ? null : _resendOtp,
                child: _isResending
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Text(
                  'Resend OTP',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}