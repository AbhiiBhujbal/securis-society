import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../api/api_client.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

class AuthController extends GetxController {
  final isLoading = false.obs;
  final phone = ''.obs;

  // Profile fields
  final userName = ''.obs;
  final userEmail = ''.obs;
  final userAvatar = ''.obs;

  final _storage = GetStorage();

  @override
  void onInit() {
    super.onInit();
    // Load cached user info
    userName.value = _storage.read(AppConstants.keyUserName) ?? '';
    userAvatar.value = _storage.read(AppConstants.keyUserAvatar) ?? '';
  }

  // ─── Check Auth State ───────────────────────────────────
  /// Returns true if user is logged in and is a guard.
  bool get isAuthenticated => ApiClient.isLoggedIn && ApiClient.isGuard;

  /// Called from SplashScreen to decide navigation.
  void checkAuthAndNavigate() {
    if (!ApiClient.isLoggedIn) {
      Get.offAllNamed('/login');
      return;
    }

    if (!ApiClient.isGuard) {
      // Logged in but not a guard -- clear and send to login
      AppHelpers.showError('This app is for security guards only');
      ApiClient.clearAll();
      Get.offAllNamed('/login');
      return;
    }

    Get.offAllNamed('/home');
  }

  // ─── Send OTP ───────────────────────────────────────────
  Future<void> sendOtp(String phoneNumber) async {
    if (phoneNumber.length != 10) {
      AppHelpers.showError('Please enter a valid 10-digit phone number');
      return;
    }

    isLoading.value = true;
    phone.value = phoneNumber;

    final response = await ApiClient.post('auth/send-otp', body: {
      'phone': '+91$phoneNumber',
    });

    isLoading.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess(response['message'] ?? 'OTP sent successfully');
      Get.toNamed('/otp');
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to send OTP');
    }
  }

  // ─── Verify OTP ─────────────────────────────────────────
  Future<void> verifyOtp(String otp) async {
    if (otp.length != 6) {
      AppHelpers.showError('Please enter the 6-digit OTP');
      return;
    }

    isLoading.value = true;

    final response = await ApiClient.post('auth/verify-otp', body: {
      'phone': '+91${phone.value}',
      'firebase_uid': 'dev_${phone.value}',
      'fcm_token': _storage.read('fcm_token') ?? '',
    });

    isLoading.value = false;

    if (response['success'] == true) {
      final data = response['data'] ?? {};

      // Save auth token
      if (data['token'] != null) {
        ApiClient.saveToken(data['token']);
      }

      // Save user data
      if (data['user'] != null) {
        ApiClient.saveUserData(data['user']);
        userName.value = data['user']['name'] ?? '';
        userAvatar.value = data['user']['avatar'] ?? '';
      }

      // Sync feature toggles
      _syncFeatureToggles();

      // Save society data if present
      if (data['society'] != null) {
        ApiClient.saveSocietyData(data['society']);
      }

      // Guard check: verify user is a security guard
      final bool isGuard = data['society']?['is_guard'] == true ||
          data['user']?['is_guard'] == true ||
          ApiClient.isGuard;

      if (!isGuard) {
        AppHelpers.showError('This app is for security guards only');
        ApiClient.clearAll();
        Get.offAllNamed('/login');
        return;
      }

      Get.offAllNamed('/home');
    } else {
      AppHelpers.showError(response['message'] ?? 'Verification failed');
    }
  }

  // ─── Update Profile ─────────────────────────────────────
  Future<void> updateProfile(String name, String email) async {
    if (name.trim().isEmpty) {
      AppHelpers.showError('Please enter your name');
      return;
    }

    isLoading.value = true;

    final response = await ApiClient.put('auth/profile', body: {
      'name': name.trim(),
      'email': email.trim(),
    });

    isLoading.value = false;

    if (response['success'] == true) {
      if (response['data'] != null && response['data']['user'] != null) {
        ApiClient.saveUserData(response['data']['user']);
        userName.value = response['data']['user']['name'] ?? '';
        userAvatar.value = response['data']['user']['avatar'] ?? '';
      }
      AppHelpers.showSuccess('Profile updated');
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to update profile');
    }
  }

  // ─── Get Profile ────────────────────────────────────────
  Future<void> fetchProfile() async {
    final response = await ApiClient.get('auth/profile');
    if (response['success'] == true && response['data'] != null) {
      final user = response['data']['user'] ?? response['data'];
      userName.value = user['name'] ?? '';
      userEmail.value = user['email'] ?? '';
      userAvatar.value = user['avatar'] ?? '';
    }
  }

  // ─── Sync Feature Toggles ──────────────────────────────
  Future<void> _syncFeatureToggles() async {
    try {
      final response = await ApiClient.get('auth/feature-toggles');
      if (response['success'] == true && response['data'] != null) {
        final toggles = response['data']['toggles'];
        if (toggles is Map) {
          _storage.write('feature_toggles', Map<String, dynamic>.from(toggles));
        }
      }
    } catch (_) {
      // Silent fail -- use local defaults
    }
  }

  // ─── Logout ─────────────────────────────────────────────
  void logout() {
    ApiClient.clearAll();
    userName.value = '';
    userAvatar.value = '';
    userEmail.value = '';
    Get.offAllNamed('/login');
  }
}
