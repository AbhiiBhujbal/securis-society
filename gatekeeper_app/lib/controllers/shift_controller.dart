import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../utils/helpers.dart';

class ShiftController extends GetxController {
  // Loading states
  final isLoading = false.obs;
  final isSubmitting = false.obs;

  // My shifts
  final myShifts = <Map<String, dynamic>>[].obs;
  final upcomingShifts = <Map<String, dynamic>>[].obs;
  final pastShifts = <Map<String, dynamic>>[].obs;

  // Current shift
  final currentShift = Rxn<Map<String, dynamic>>();
  final isOnShift = false.obs;
  final shiftElapsed = ''.obs;

  // Handover
  final handoverNotes = ''.obs;
  final handoverItems = <Map<String, dynamic>>[].obs;
  final pendingIssues = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchMyShifts();
    fetchCurrentShift();
  }

  // ─── Fetch My Shifts ───────────────────────────────────
  Future<void> fetchMyShifts() async {
    isLoading.value = true;

    final response = await ApiClient.get('guard/shifts');

    isLoading.value = false;

    if (response['success'] == true && response['data'] != null) {
      final data = response['data'];

      // Parse all shifts
      final all = data is List ? data : data['shifts'] ?? [];
      if (all is List) {
        myShifts.value = List<Map<String, dynamic>>.from(
          all.map((e) => Map<String, dynamic>.from(e)),
        );
      }

      // Separate upcoming and past
      final now = DateTime.now();
      upcomingShifts.value = myShifts.where((s) {
        final startStr = s['start_time'] ?? s['shift_start'] ?? '';
        if (startStr.isEmpty) return false;
        try {
          final start = DateTime.parse(startStr);
          return start.isAfter(now) || s['status'] == 'active';
        } catch (_) {
          return false;
        }
      }).toList();

      pastShifts.value = myShifts.where((s) {
        final status = s['status'] ?? '';
        return status == 'completed' || status == 'ended';
      }).toList();
    }
  }

  // ─── Fetch Current Shift ────────────────────────────────
  Future<void> fetchCurrentShift() async {
    try {
      final response = await ApiClient.get('guard/current-shift');
      if (response['success'] == true && response['data'] != null) {
        currentShift.value = Map<String, dynamic>.from(response['data']);
        isOnShift.value = response['data']['is_active'] == true ||
            response['data']['status'] == 'active';
        _updateElapsedTime();
      } else {
        currentShift.value = null;
        isOnShift.value = false;
      }
    } catch (e) {
      debugPrint('ShiftController: Failed to fetch current shift: $e');
    }
  }

  void _updateElapsedTime() {
    if (currentShift.value == null) {
      shiftElapsed.value = '';
      return;
    }
    final startStr = currentShift.value!['clock_in_time'] ??
        currentShift.value!['start_time'] ??
        '';
    if (startStr.isEmpty) return;

    try {
      final start = DateTime.parse(startStr);
      final diff = DateTime.now().difference(start);
      final hours = diff.inHours;
      final minutes = diff.inMinutes % 60;
      shiftElapsed.value = '${hours}h ${minutes}m';
    } catch (_) {
      shiftElapsed.value = '';
    }
  }

  // ─── Clock In ───────────────────────────────────────────
  Future<bool> clockIn() async {
    isSubmitting.value = true;

    final response = await ApiClient.post('guard/shifts/clock-in');

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Shift started - Clock In recorded');
      if (response['data'] != null) {
        currentShift.value = Map<String, dynamic>.from(response['data']);
        isOnShift.value = true;
      }
      fetchMyShifts();
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Clock-in failed');
      return false;
    }
  }

  // ─── Clock Out ──────────────────────────────────────────
  Future<bool> clockOut() async {
    isSubmitting.value = true;

    final response = await ApiClient.post('guard/shifts/clock-out');

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Shift ended - Clock Out recorded');
      currentShift.value = null;
      isOnShift.value = false;
      shiftElapsed.value = '';
      fetchMyShifts();
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Clock-out failed');
      return false;
    }
  }

  // ─── Submit Handover ────────────────────────────────────
  Future<bool> submitHandover({
    required String notes,
    List<String>? pendingItemIds,
    String? nextGuardId,
  }) async {
    if (notes.trim().isEmpty) {
      AppHelpers.showError('Please enter handover notes');
      return false;
    }

    isSubmitting.value = true;

    final body = <String, dynamic>{
      'notes': notes.trim(),
    };
    if (pendingItemIds != null && pendingItemIds.isNotEmpty) {
      body['pending_items'] = pendingItemIds;
    }
    if (nextGuardId != null && nextGuardId.isNotEmpty) {
      body['next_guard_id'] = nextGuardId;
    }

    final response = await ApiClient.post('guard/shifts/handover', body: body);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Handover submitted successfully');
      handoverNotes.value = '';
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to submit handover');
      return false;
    }
  }

  // ─── Fetch Handover Items ───────────────────────────────
  /// Items that need to be handed over to the next guard
  Future<void> fetchHandoverItems() async {
    isLoading.value = true;

    final response = await ApiClient.get('guard/shifts/handover-items');

    isLoading.value = false;

    if (response['success'] == true && response['data'] != null) {
      final items = response['data'] is List
          ? response['data']
          : response['data']['items'] ?? [];
      if (items is List) {
        handoverItems.value = List<Map<String, dynamic>>.from(
          items.map((e) => Map<String, dynamic>.from(e)),
        );
      }

      final issues = response['data'] is Map
          ? response['data']['pending_issues'] ?? []
          : [];
      if (issues is List) {
        pendingIssues.value = List<Map<String, dynamic>>.from(
          issues.map((e) => Map<String, dynamic>.from(e)),
        );
      }
    }
  }

  // ─── Get Shift Summary ──────────────────────────────────
  Future<Map<String, dynamic>?> getShiftSummary(int shiftId) async {
    try {
      final response = await ApiClient.get('guard/shifts/$shiftId/summary');
      if (response['success'] == true && response['data'] != null) {
        return Map<String, dynamic>.from(response['data']);
      }
    } catch (e) {
      debugPrint('ShiftController: Failed to get shift summary: $e');
    }
    return null;
  }

  // ─── Report Incident During Shift ───────────────────────
  Future<bool> reportIncident({
    required String title,
    required String description,
    String priority = 'medium',
  }) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('guard/incidents', body: {
      'title': title.trim(),
      'description': description.trim(),
      'priority': priority,
    });

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Incident reported');
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to report incident');
      return false;
    }
  }
}
