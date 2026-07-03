import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../utils/helpers.dart';

class StaffController extends GetxController {
  // Loading states
  final isLoading = false.obs;
  final isSubmitting = false.obs;

  // Staff list (domestic staff for the society)
  final staffList = <Map<String, dynamic>>[].obs;
  final filteredStaff = <Map<String, dynamic>>[].obs;

  // Filter
  final selectedStaffType = ''.obs; // 'maid', 'driver', 'cook', etc. or '' for all
  final searchQuery = ''.obs;

  // Attendance report
  final attendanceRecords = <Map<String, dynamic>>[].obs;
  final attendanceDate = DateTime.now().obs;
  final attendanceSummary = <String, dynamic>{}.obs;

  // Staff types
  static const List<String> staffTypes = [
    'maid',
    'driver',
    'cook',
    'vendor',
    'gardener',
    'other',
  ];

  @override
  void onInit() {
    super.onInit();
    fetchStaffList();

    // React to filter changes
    ever(selectedStaffType, (_) => _applyFilters());
    ever(searchQuery, (_) => _applyFilters());
  }

  // ─── Fetch Staff List ───────────────────────────────────
  Future<void> fetchStaffList() async {
    isLoading.value = true;

    final response = await ApiClient.get('guard/staff');

    isLoading.value = false;

    if (response['success'] == true && response['data'] != null) {
      final list = response['data'] is List
          ? response['data']
          : response['data']['staff'] ?? [];
      staffList.value = List<Map<String, dynamic>>.from(
        (list as List).map((e) => Map<String, dynamic>.from(e)),
      );
      _applyFilters();
    } else {
      debugPrint('StaffController: Failed to fetch staff: ${response['message']}');
    }
  }

  void _applyFilters() {
    List<Map<String, dynamic>> result = List.from(staffList);

    // Filter by type
    if (selectedStaffType.value.isNotEmpty) {
      result = result
          .where((s) =>
              (s['staff_type'] ?? '').toString().toLowerCase() ==
              selectedStaffType.value.toLowerCase())
          .toList();
    }

    // Filter by search query
    if (searchQuery.value.isNotEmpty) {
      final q = searchQuery.value.toLowerCase();
      result = result.where((s) {
        final name = (s['name'] ?? '').toString().toLowerCase();
        final phone = (s['phone'] ?? '').toString().toLowerCase();
        final flat = (s['flat_number'] ?? '').toString().toLowerCase();
        return name.contains(q) || phone.contains(q) || flat.contains(q);
      }).toList();
    }

    filteredStaff.value = result;
  }

  // ─── Check In Staff ─────────────────────────────────────
  Future<bool> checkInStaff(int staffId) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('guard/staff/$staffId/check-in');

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Staff checked in');
      // Update local state
      final idx = staffList.indexWhere((s) => s['id'] == staffId);
      if (idx >= 0) {
        staffList[idx] = {
          ...staffList[idx],
          'today_status': 'checked_in',
          'check_in_time': DateTime.now().toIso8601String(),
        };
        staffList.refresh();
        _applyFilters();
      }
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Check-in failed');
      return false;
    }
  }

  // ─── Check Out Staff ────────────────────────────────────
  Future<bool> checkOutStaff(int staffId) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('guard/staff/$staffId/check-out');

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Staff checked out');
      final idx = staffList.indexWhere((s) => s['id'] == staffId);
      if (idx >= 0) {
        staffList[idx] = {
          ...staffList[idx],
          'today_status': 'checked_out',
          'check_out_time': DateTime.now().toIso8601String(),
        };
        staffList.refresh();
        _applyFilters();
      }
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Check-out failed');
      return false;
    }
  }

  // ─── Check In via QR ────────────────────────────────────
  Future<bool> checkInStaffByQr(String qrData) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('guard/staff/qr-check-in', body: {
      'qr_data': qrData,
    });

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess(response['message'] ?? 'Staff checked in via QR');
      fetchStaffList(); // Refresh the list
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'QR check-in failed');
      return false;
    }
  }

  // ─── Staff Attendance Report ────────────────────────────
  Future<void> fetchAttendance({DateTime? date}) async {
    final reportDate = date ?? attendanceDate.value;
    attendanceDate.value = reportDate;

    isLoading.value = true;

    final dateStr =
        '${reportDate.year}-${reportDate.month.toString().padLeft(2, '0')}-${reportDate.day.toString().padLeft(2, '0')}';

    final response = await ApiClient.get('guard/staff/attendance', params: {
      'date': dateStr,
    });

    isLoading.value = false;

    if (response['success'] == true && response['data'] != null) {
      final data = response['data'];

      // Attendance records
      final list = data['records'] ?? data['attendance'] ?? [];
      if (list is List) {
        attendanceRecords.value = List<Map<String, dynamic>>.from(
          list.map((e) => Map<String, dynamic>.from(e)),
        );
      }

      // Summary stats
      attendanceSummary.value = {
        'total': data['total'] ?? staffList.length,
        'present': data['present'] ?? 0,
        'absent': data['absent'] ?? 0,
        'late': data['late'] ?? 0,
      };
    }
  }

  // ─── Mark Staff Absent ──────────────────────────────────
  Future<bool> markStaffAbsent(int staffId, {String? reason}) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('guard/staff/$staffId/absent', body: {
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showInfo('Staff marked absent');
      fetchStaffList();
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to mark absent');
      return false;
    }
  }

  // ─── Search Staff ───────────────────────────────────────
  void setSearchQuery(String query) {
    searchQuery.value = query;
  }

  void setStaffTypeFilter(String type) {
    selectedStaffType.value = type;
  }

  void clearFilters() {
    selectedStaffType.value = '';
    searchQuery.value = '';
  }
}
