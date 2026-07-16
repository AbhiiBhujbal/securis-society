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
  /// Attempts to check in a visitor.
  /// Returns true if successful, false otherwise.
  /// Additionally, it checks the visitor's current status locally
  /// to avoid unnecessary API calls and give early feedback.
  Future<bool> checkInVisitor(int visitorId) async {
    // Find the visitor in the expected list
    final visitor = expectedVisitors.firstWhereOrNull((v) => v['id'] == visitorId);

    // If the visitor exists, check if they are already in a check-in-able state
    if (visitor != null) {
      final status = visitor['status']?.toString().toLowerCase() ?? '';
      if (status == 'checked_in') {
        AppHelpers.showInfo('Visitor is already checked in.');
        return false;
      }
      if (status == 'checked_out') {
        AppHelpers.showInfo('Visitor has already checked out. Please create a new visit.');
        return false;
      }
      if (status == 'denied' || status == 'rejected') {
        AppHelpers.showInfo('This visitor was denied entry and cannot be checked in.');
        return false;
      }
      if (status != 'approved' && status != 'expected') {
        // The visitor is pending or something else – we can still try, but let the user know
        AppHelpers.showInfo('Visitor status is "$status". Trying to check in...');
      }
    }

    isSubmitting.value = true;

    // Use the proper endpoint (with visitor ID in the path)
    final response = await ApiClient.post('guard/visitors/$visitorId/check-in');

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Visitor checked in successfully');
      // Update the local list
      final idx = expectedVisitors.indexWhere((v) => v['id'] == visitorId);
      if (idx >= 0) {
        expectedVisitors[idx] = {
          ...expectedVisitors[idx],
          'status': 'checked_in',
          'check_in_at': DateTime.now().toIso8601String(),
        };
        expectedVisitors.refresh();
      }
      return true;
    } else {
      // Show the exact server message
      final msg = response['message'] ?? 'Check-in failed.';
      AppHelpers.showError(msg);

      // If the error is the specific status issue, we can prompt the user to approve first
      if (msg.contains('approved') || msg.contains('expected')) {
        // Optionally, we could offer to send an approval request to the resident
        // or refresh the list to see if status changed.
        AppHelpers.showInfo('Please ensure the visitor is approved or expected before checking in.');
      }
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