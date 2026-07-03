import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../utils/helpers.dart';

class VisitorController extends GetxController {
  // Loading states
  final isLoading = false.obs;
  final isSubmitting = false.obs;

  // Expected visitors for today
  final expectedVisitors = <Map<String, dynamic>>[].obs;

  // Visitor log (history)
  final visitorLog = <Map<String, dynamic>>[].obs;
  final logDateFilter = DateTime.now().obs;
  final logHasMore = false.obs;
  final logPage = 1.obs;

  // Search
  final searchResults = <Map<String, dynamic>>[].obs;
  final searchQuery = ''.obs;
  final isSearching = false.obs;

  // Walk-in form fields
  final walkInName = ''.obs;
  final walkInPhone = ''.obs;
  final walkInFlatNumber = ''.obs;
  final walkInPurpose = ''.obs;
  final walkInType = 'guest'.obs;
  final walkInVehicleNumber = ''.obs;
  final walkInPersonCount = 1.obs;
  final walkInPhoto = Rxn<File>();

  // Visitor types for the form
  static const List<String> visitorTypes = [
    'guest',
    'delivery',
    'cab',
    'vendor',
    'other',
  ];

  @override
  void onInit() {
    super.onInit();
    fetchExpectedVisitors();
  }

  // ─── Fetch Expected Visitors ────────────────────────────
  Future<void> fetchExpectedVisitors() async {
    isLoading.value = true;
    try {
      final response = await ApiClient.get('guard/expected-visitors');
      if (response['success'] == true && response['data'] != null) {
        final list = response['data'] is List
            ? response['data']
            : response['data']['visitors'] ?? [];
        expectedVisitors.value = List<Map<String, dynamic>>.from(
          (list as List).map((e) => Map<String, dynamic>.from(e)),
        );
      }
    } catch (e) {
      debugPrint('VisitorController: Failed to fetch expected visitors: $e');
    }
    isLoading.value = false;
  }

  // ─── Walk-In Registration ───────────────────────────────
  Future<bool> registerWalkIn() async {
    if (walkInName.value.trim().isEmpty) {
      AppHelpers.showError('Please enter the visitor name');
      return false;
    }
    if (walkInPhone.value.trim().isEmpty) {
      AppHelpers.showError('Please enter the visitor phone number');
      return false;
    }
    if (walkInFlatNumber.value.trim().isEmpty) {
      AppHelpers.showError('Please enter the flat number being visited');
      return false;
    }

    isSubmitting.value = true;

    Map<String, dynamic> response;

    if (walkInPhoto.value != null) {
      // Upload with photo
      response = await ApiClient.uploadFiles(
        'guard/visitors/walk-in',
        fields: {
          'name': walkInName.value.trim(),
          'phone': walkInPhone.value.trim(),
          'flat_number': walkInFlatNumber.value.trim(),
          'purpose': walkInPurpose.value.trim(),
          'visitor_type': walkInType.value,
          'vehicle_number': walkInVehicleNumber.value.trim(),
          'person_count': walkInPersonCount.value.toString(),
        },
        files: {'photo': walkInPhoto.value!},
      );
    } else {
      response = await ApiClient.post('guard/visitors/walk-in', body: {
        'name': walkInName.value.trim(),
        'phone': walkInPhone.value.trim(),
        'flat_number': walkInFlatNumber.value.trim(),
        'purpose': walkInPurpose.value.trim(),
        'visitor_type': walkInType.value,
        'vehicle_number': walkInVehicleNumber.value.trim(),
        'person_count': walkInPersonCount.value,
      });
    }

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess(response['message'] ?? 'Walk-in visitor registered');
      _clearWalkInForm();
      // Refresh the expected list in case resident auto-approves
      fetchExpectedVisitors();
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to register visitor');
      return false;
    }
  }

  void _clearWalkInForm() {
    walkInName.value = '';
    walkInPhone.value = '';
    walkInFlatNumber.value = '';
    walkInPurpose.value = '';
    walkInType.value = 'guest';
    walkInVehicleNumber.value = '';
    walkInPersonCount.value = 1;
    walkInPhoto.value = null;
  }

  // ─── Check In Visitor ───────────────────────────────────
  Future<bool> checkInVisitor(int visitorId) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('guard/visitors/$visitorId/check-in');

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Visitor checked in');
      // Update the local list
      final idx = expectedVisitors.indexWhere((v) => v['id'] == visitorId);
      if (idx >= 0) {
        expectedVisitors[idx] = {
          ...expectedVisitors[idx],
          'status': 'checked_in',
          'check_in_time': DateTime.now().toIso8601String(),
        };
        expectedVisitors.refresh();
      }
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Check-in failed');
      return false;
    }
  }

  // ─── Check Out Visitor ──────────────────────────────────
  Future<bool> checkOutVisitor(int visitorId) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('guard/visitors/$visitorId/check-out');

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Visitor checked out');
      final idx = expectedVisitors.indexWhere((v) => v['id'] == visitorId);
      if (idx >= 0) {
        expectedVisitors[idx] = {
          ...expectedVisitors[idx],
          'status': 'checked_out',
          'check_out_time': DateTime.now().toIso8601String(),
        };
        expectedVisitors.refresh();
      }
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Check-out failed');
      return false;
    }
  }

  // ─── Deny / Reject Visitor ──────────────────────────────
  Future<bool> denyVisitor(int visitorId, {String? reason}) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('guard/visitors/$visitorId/deny', body: {
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showInfo('Visitor denied entry');
      expectedVisitors.removeWhere((v) => v['id'] == visitorId);
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Action failed');
      return false;
    }
  }

  // ─── Search Visitor ─────────────────────────────────────
  Future<void> searchVisitor(String query) async {
    if (query.trim().isEmpty) {
      searchResults.clear();
      return;
    }

    searchQuery.value = query;
    isSearching.value = true;

    final response = await ApiClient.get('guard/visitors/search', params: {
      'q': query.trim(),
    });

    isSearching.value = false;

    if (response['success'] == true && response['data'] != null) {
      final list = response['data'] is List
          ? response['data']
          : response['data']['visitors'] ?? [];
      searchResults.value = List<Map<String, dynamic>>.from(
        (list as List).map((e) => Map<String, dynamic>.from(e)),
      );
    }
  }

  // ─── Visitor Log (History) ──────────────────────────────
  Future<void> fetchVisitorLog({bool reset = false}) async {
    if (reset) {
      logPage.value = 1;
      visitorLog.clear();
    }

    isLoading.value = true;

    final dateStr =
        '${logDateFilter.value.year}-${logDateFilter.value.month.toString().padLeft(2, '0')}-${logDateFilter.value.day.toString().padLeft(2, '0')}';

    final response = await ApiClient.get('guard/visitors/log', params: {
      'date': dateStr,
      'page': logPage.value.toString(),
    });

    isLoading.value = false;

    if (response['success'] == true && response['data'] != null) {
      final list = response['data'] is List
          ? response['data']
          : response['data']['visitors'] ?? [];
      final items = List<Map<String, dynamic>>.from(
        (list as List).map((e) => Map<String, dynamic>.from(e)),
      );

      if (reset) {
        visitorLog.value = items;
      } else {
        visitorLog.addAll(items);
      }

      logHasMore.value = items.length >= 20; // Assuming page size 20
    }
  }

  /// Load next page of visitor log
  Future<void> loadMoreLog() async {
    if (!logHasMore.value || isLoading.value) return;
    logPage.value++;
    await fetchVisitorLog();
  }

  /// Change date filter and reload
  void setLogDate(DateTime date) {
    logDateFilter.value = date;
    fetchVisitorLog(reset: true);
  }

  // ─── Process QR Code ────────────────────────────────────
  /// Handle scanned QR data (visitor pass code or staff ID)
  Future<Map<String, dynamic>?> processQrCode(String qrData) async {
    isLoading.value = true;

    final response = await ApiClient.post('guard/scan', body: {
      'qr_data': qrData,
    });

    isLoading.value = false;

    if (response['success'] == true && response['data'] != null) {
      return Map<String, dynamic>.from(response['data']);
    } else {
      AppHelpers.showError(response['message'] ?? 'Invalid QR code');
      return null;
    }
  }
}
