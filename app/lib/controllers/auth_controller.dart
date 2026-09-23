import 'dart:io';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' hide Response;
import 'package:image_picker/image_picker.dart';
import '../api/api_client.dart';
import '../services/notification_service.dart';
import '../services/tuya_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import 'home_controller.dart';

class AuthController extends GetxController {
  final isLoading = false.obs;
  final phone = ''.obs;
  final verificationId = ''.obs;

  // Profile setup
  final nameController = ''.obs;
  final emailController = ''.obs;
  final ImagePicker _picker = ImagePicker();

  final Rx<File?> selectedImage = Rx<File?>(null);
  // Society
  final societies = <Map<String, dynamic>>[].obs;
  final flats = <Map<String, dynamic>>[].obs;
  final selectedFlatId = Rxn<int>();
  final myFlats = <Map<String, dynamic>>[].obs;
  // ─── Send OTP ─────────────────────────────────────────────
  // MVP: Skip actual Firebase OTP, just call API to ensure user exists
  Future<void> sendOtp(String phoneNumber) async {
    if (phoneNumber.length != 10) {
      AppHelpers.showError('Please enter a valid 10-digit phone number');
      return;
    }

    try {
      isLoading.value = true;
      phone.value = phoneNumber;
      final response = await ApiClient.post(
        'auth/send-otp',
        body: {
          'phone': '+91$phoneNumber',
        },
      );

      print('OTP API RESPONSE: $response');

      if (response['success'] == true) {
        AppHelpers.showSuccess(
          response['message'] ?? 'OTP sent successfully',
        );

        Get.toNamed('/otp');
      } else {
        AppHelpers.showError(
          response['message'] ?? 'Failed to send OTP',
        );
      }
    } catch (e, stackTrace) {
      print('SEND OTP ERROR: $e');
      print(stackTrace);

      AppHelpers.showError('Unable to send OTP. Please try again.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> pickImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null) {
      selectedImage.value = File(image.path);
    }
  }


  Future<void> verifyOtp(String otp) async {
    if (otp.length != 6) {
      AppHelpers.showError('Please enter the 6-digit OTP');
      return;
    }

    isLoading.value = true;

    final response = await ApiClient.post('auth/verify-otp', body: {
      'phone': '+91${phone.value}',
      'firebase_uid': 'dev_${phone.value}',
      'fcm_token': GetStorage().read('fcm_token') ?? '',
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
      }

      await TuyaService.silentLogin();
      // Sync feature toggles from server
      _syncFeatureToggles();

      // Update FCM token on server (only when FCM is enabled)
      if (AppConstants.enableFCM) {
        NotificationService.updateFcmToken();
      }

      // Navigate based on user state
      // Navigate based on society assignment
      final bool hasSociety = data['has_society'] ?? false;
      if (hasSociety && data['society'] != null) {
        ApiClient.saveSocietyData(data['society']);
      }

      if (hasSociety) {
        // Flat already assigned
        Get.offAllNamed('/home');
      } else {
        // No flat assigned
        Get.offAllNamed('/profile-setup');
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Verification failed');
    }
  }

  // ─── Update Profile ───────────────────────────────────────
  Future<void> updateProfile(String name, String email) async {
    if (name.trim().isEmpty) {
      AppHelpers.showError('Please enter your name');
      return;
    }

    isLoading.value = true;
    final response = await ApiClient.uploadFiles(
      'auth/profile',
      fields: {
        'name': name.trim(),
        'email': email.trim(),
      },
      files: selectedImage.value != null
          ? {
        'avatar': selectedImage.value!,
      }
          : null,
    );

    isLoading.value = false;

    if (response['success'] == true) {
      if (response['data'] != null && response['data']['user'] != null) {
        ApiClient.saveUserData(response['data']['user']);
      }
      AppHelpers.showSuccess('Profile updated');
      Get.offAllNamed('/society-select');
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to update profile');
    }
  }

  // ─── Fetch Societies ──────────────────────────────────────
  Future<void> fetchSocieties({bool autoSelect = true}) async{
    print("fetchSocieties -> autoSelect = $autoSelect");
    isLoading.value = true;

    final response = await ApiClient.get('auth/societies');

    isLoading.value = false;

    if (response['success'] == true) {
      // API returns data as array directly, or wrapped in 'societies' key
      var list = response['data'];
      if (list is Map && list.containsKey('societies')) {
        list = list['societies'];
      }
      if (list != null && list is List) {
        societies.value =
            list.map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e)).toList();

        // Check if any society is approved
        if (autoSelect) {
          final approvedSociety = societies.firstWhereOrNull(
                (society) =>
            (society['status'] ?? '').toString().toLowerCase() == 'approved',
          );

          if (approvedSociety != null) {
            selectSociety(approvedSociety);
          }
        }
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to load societies');
    }
  }

  // ─── Fetch Flats for Invite Code ──────────────────────────
  Future<void> fetchFlats(String inviteCode) async {
    isLoading.value = true;
    flats.clear();
    selectedFlatId.value = null;

    final response = await ApiClient.get('society/flats', params: {
      'invite_code': inviteCode,
    });

    isLoading.value = false;

    if (response['success'] == true) {
      final list = response['data']?['flats'];
      if (list != null && list is List) {
        flats.value =
            list.map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e)).toList();
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Invalid invite code');
    }
  }

  Future<void> fetchMyFlats() async {
    isLoading.value = true;

    final response = await ApiClient.get('resident/my-flats');
    print(response["data"]);
    isLoading.value = false;

    if (response['success'] == true) {
      final list = response['data'];

      if (list != null && list is List) {
        myFlats.value = list
            .map<Map<String, dynamic>>(
                (e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } else {
      AppHelpers.showError(
        response['message'] ?? 'Failed to load flats',
      );
    }
  }
  // ─── Join Society ─────────────────────────────────────────
  Future<void> joinSociety(String inviteCode, int flatId) async {
    isLoading.value = true;

    final response = await ApiClient.post('society/join', body: {
      'invite_code': inviteCode,
      'flat_id': flatId,
    });

    isLoading.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess(response['message'] ?? 'Request submitted');
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to join society');
    }
  }

  // ─── Select an Approved Society ───────────────────────────
  void selectSociety(Map<String, dynamic> society) {
    print("============== SELECT SOCIETY ==============");
    print(society);
    ApiClient.saveSocietyData(society);
    Get.offAllNamed('/home');
  }

  // ─── Sync Feature Toggles from Server ────────────────────
  Future<void> _syncFeatureToggles() async {
    try {
      final response = await ApiClient.get('auth/feature-toggles');
      if (response['success'] == true && response['data'] != null) {
        final toggles = response['data']['toggles'];
        if (toggles is Map) {
          GetStorage().write('feature_toggles', Map<String, dynamic>.from(toggles));
        }
      }
    } catch (_) {
      // Silent fail — use local defaults
    }
  }

  // for switch flat
  Future<void> selectFlat(int residentId) async {
    isLoading.value = true;

    final response = await ApiClient.post(
      "resident/select-flat",
      body: {
        "resident_id": residentId,
      },
    );

    isLoading.value = false;

    if (response["success"] == true) {
      final data = response["data"];

      if (data != null) {
        ApiClient.saveSocietyData(data);
      }

      // Refresh existing HomeController
      if (Get.isRegistered<HomeController>()) {
        await Get.find<HomeController>().refreshData();
      }

      Get.offAllNamed("/home");

      AppHelpers.showSuccess(response["message"]);
    } else {
      AppHelpers.showError(response["message"]);
    }
  }

  // ─── Logout ───────────────────────────────────────────────
  void logout() {
    ApiClient.clearAll();
    Get.offAllNamed('/login');
  }
}
