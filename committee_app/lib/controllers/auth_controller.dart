import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

class AuthController extends GetxController {
  final _storage = GetStorage();

  // Login form
  final phoneController = TextEditingController();
  final otpController = TextEditingController();
  // Login form using emial
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  // State
  final isLoading = false.obs;
  final isOtpSent = false.obs;
  final otpResendSeconds = 0.obs;

  // User data
  final userName = ''.obs;
  final userPhone = ''.obs;
  final userAvatar = ''.obs;
  final societyName = ''.obs;
  final designation = ''.obs;
  final isCommitteeMember = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadUserData();
  }

  @override
  void onClose() {
    phoneController.dispose();
    otpController.dispose();

    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }

  void _loadUserData() {
    userName.value = _storage.read(AppConstants.keyUserName) ?? '';
    userPhone.value = _storage.read(AppConstants.keyUserPhone) ?? '';
    userAvatar.value = _storage.read(AppConstants.keyUserAvatar) ?? '';
    societyName.value = _storage.read(AppConstants.keySocietyName) ?? '';
    designation.value = _storage.read('committee_designation') ?? '';
    isCommitteeMember.value = _storage.read('is_committee_member') ?? false;
  }

  bool get isLoggedIn => ApiClient.isLoggedIn;

  // Check session and navigate appropriately
  Future<void> checkSession() async {
    await Future.delayed(const Duration(milliseconds: 1500));

    if (isLoggedIn && isCommitteeMember.value) {
      Get.offAllNamed('/home');
    } else if (isLoggedIn) {
      // Token exists but need to verify committee membership
      // await _verifyCommitteeMembership();
    } else {
      Get.offAllNamed('/login');
    }
  }

  // Future<void> _verifyCommitteeMembership() async {
  //   try {
  //     final response = await ApiClient.get('${ApiConfig.committee}/my-role');
  //     if (response['success'] == true && response['data'] != null) {
  //       final data = response['data'];
  //       final memberDesignation = data['designation'] ?? '';
  //       final isPrimary = data['is_primary'] == true || data['is_primary'] == 1;
  //       final isActive = data['is_active'] == true || data['is_active'] == 1;
  //
  //       if (isActive && (isPrimary || memberDesignation.isNotEmpty)) {
  //         designation.value = memberDesignation;
  //         isCommitteeMember.value = true;
  //         _storage.write('committee_designation', memberDesignation);
  //         _storage.write('is_committee_member', true);
  //         Get.offAllNamed('/home');
  //         return;
  //       }
  //     }
  //     // Not a committee member
  //     AppHelpers.showError('Access denied. You are not a committee member.');
  //     logout();
  //   } catch (e) {
  //     AppHelpers.showError('Could not verify your role. Please try again.');
  //     Get.offAllNamed('/login');
  //   }
  // }

  // Send OTP
  // Future<void> sendOtp() async {
  //   final phone = phoneController.text.trim();
  //   if (phone.isEmpty || phone.length < 10) {
  //     AppHelpers.showError('Please enter a valid phone number');
  //     return;
  //   }
  //
  //   isLoading.value = true;
  //   try {
  //     final response = await ApiClient.post(
  //       '${ApiConfig.auth}/send-otp',
  //       body: {'phone': phone},
  //     );
  //
  //     if (response['success'] == true) {
  //       isOtpSent.value = true;
  //       _startResendTimer();
  //       AppHelpers.showSuccess(response['message'] ?? 'OTP sent successfully');
  //       Get.toNamed('/otp');
  //     } else {
  //       AppHelpers.showError(response['message'] ?? 'Failed to send OTP');
  //     }
  //   } finally {
  //     isLoading.value = false;
  //   }
  // }
  //
  // // Verify OTP and check committee membership
  // Future<void> verifyOtp() async {
  //   final phone = phoneController.text.trim();
  //   final otp = otpController.text.trim();
  //
  //   if (otp.isEmpty || otp.length < 4) {
  //     AppHelpers.showError('Please enter a valid OTP');
  //     return;
  //   }
  //
  //   isLoading.value = true;
  //   try {
  //     final response = await ApiClient.post(
  //       '${ApiConfig.auth}/verify-otp',
  //       body: {'phone': phone, 'otp': otp},
  //     );
  //
  //     if (response['success'] == true && response['data'] != null) {
  //       final data = response['data'];
  //
  //       // Save auth token
  //       ApiClient.saveToken(data['token']);
  //
  //       // Save user data
  //       if (data['user'] != null) {
  //         ApiClient.saveUserData(Map<String, dynamic>.from(data['user']));
  //         userName.value = data['user']['name'] ?? '';
  //         userPhone.value = data['user']['phone'] ?? '';
  //         userAvatar.value = data['user']['avatar'] ?? '';
  //       }
  //
  //       // Save society data
  //       if (data['society'] != null) {
  //         ApiClient.saveSocietyData(Map<String, dynamic>.from(data['society']));
  //         societyName.value = data['society']['society_name'] ?? '';
  //       }
  //
  //       // Check committee membership
  //       await _verifyCommitteeMembership();
  //     } else {
  //       AppHelpers.showError(response['message'] ?? 'Invalid OTP');
  //     }
  //   } finally {
  //     isLoading.value = false;
  //   }
  // }
  //
  // // Resend OTP
  // Future<void> resendOtp() async {
  //   if (otpResendSeconds.value > 0) return;
  //
  //   isLoading.value = true;
  //   try {
  //     final response = await ApiClient.post(
  //       '${ApiConfig.auth}/send-otp',
  //       body: {'phone': phoneController.text.trim()},
  //     );
  //
  //     if (response['success'] == true) {
  //       _startResendTimer();
  //       AppHelpers.showSuccess('OTP resent successfully');
  //     } else {
  //       AppHelpers.showError(response['message'] ?? 'Failed to resend OTP');
  //     }
  //   } finally {
  //     isLoading.value = false;
  //   }
  // }



  // void _startResendTimer() {
  //   otpResendSeconds.value = 30;
  //   Future.doWhile(() async {
  //     await Future.delayed(const Duration(seconds: 1));
  //     if (otpResendSeconds.value > 0) {
  //       otpResendSeconds.value--;
  //       return true;
  //     }
  //     return false;
  //   });
  // }


  Future<void> login() async {
    debugPrint("========== LOGIN CALLED ==========");
    debugPrint(StackTrace.current.toString());
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty) {
      AppHelpers.showError("Please enter email");
      return;
    }

    if (password.isEmpty) {
      AppHelpers.showError("Please enter password");
      return;
    }

    isLoading.value = true;

    try {
      final response = await ApiClient.post(
        '${ApiConfig.auth}/login',
        body: {
          'email': email,
          'password': password,
        },
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];

        ApiClient.saveToken(data['api_token']);

        userName.value = data['name'] ?? '';
        userPhone.value = data['email'] ?? '';
        societyName.value = data['society_name'] ?? '';

        _storage.write(AppConstants.keyUserName, userName.value);
        _storage.write(AppConstants.keyUserPhone, userPhone.value);
        _storage.write(AppConstants.keySocietyName, societyName.value);

        Get.offAllNamed('/home');
        // await _verifyCommitteeMembership(); // or Get.offAllNamed('/home');
      } else {
        AppHelpers.showError(
          response['message'] ?? "Invalid email or password",
        );
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Update profile
  Future<void> updateProfile({
    required String name,
    String? email,
  }) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.put(
        '${ApiConfig.auth}/profile',
        body: {
          'name': name,
          if (email != null) 'email': email,
        },
      );

      if (response['success'] == true) {
        userName.value = name;
        _storage.write(AppConstants.keyUserName, name);
        AppHelpers.showSuccess('Profile updated successfully');
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to update profile');
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Logout
  void logout() {
    ApiClient.clearAll();
    _storage.remove('committee_designation');
    _storage.remove('is_committee_member');
    userName.value = '';
    userPhone.value = '';
    userAvatar.value = '';
    societyName.value = '';
    designation.value = '';
    isCommitteeMember.value = false;
    isOtpSent.value = false;
    phoneController.clear();
    otpController.clear();
    Get.offAllNamed('/login');
  }
}
