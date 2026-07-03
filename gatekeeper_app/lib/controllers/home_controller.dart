import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../utils/helpers.dart';

class HomeController extends GetxController {
  // Loading states
  final isLoading = false.obs;
  final isRefreshing = false.obs;

  // Dashboard counts
  final todayVisitorsIn = 0.obs;
  final todayVisitorsOut = 0.obs;
  final todayStaffCheckins = 0.obs;
  final pendingPackages = 0.obs;
  final todayVehiclesLogged = 0.obs;
  final activeAlerts = 0.obs;

  // Lists
  final expectedVisitors = <Map<String, dynamic>>[].obs;
  final recentStaffEntries = <Map<String, dynamic>>[].obs;
  final recentActivity = <Map<String, dynamic>>[].obs;

  // Guard stats
  final guardStats = <String, dynamic>{}.obs;

  // Current shift info
  final currentShift = Rxn<Map<String, dynamic>>();
  final isOnShift = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchDashboard();
  }

  // ─── Fetch All Dashboard Data ───────────────────────────
  Future<void> fetchDashboard() async {
    isLoading.value = true;
    await Future.wait([
      _fetchDashboardStats(),
      _fetchExpectedVisitors(),
      _fetchRecentStaff(),
      _fetchGuardStats(),
      _fetchCurrentShift(),
      _fetchRecentActivity(),
    ]);
    isLoading.value = false;
  }

  // ─── Pull to Refresh ───────────────────────────────────
  Future<void> refreshDashboard() async {
    isRefreshing.value = true;
    await fetchDashboard();
    isRefreshing.value = false;
  }

  // ─── Dashboard Stats ───────────────────────────────────
  Future<void> _fetchDashboardStats() async {
    try {
      final response = await ApiClient.get('guard/dashboard');
      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        todayVisitorsIn.value = data['visitors_in'] ?? 0;
        todayVisitorsOut.value = data['visitors_out'] ?? 0;
        todayStaffCheckins.value = data['staff_checkins'] ?? 0;
        pendingPackages.value = data['pending_packages'] ?? 0;
        todayVehiclesLogged.value = data['vehicles_logged'] ?? 0;
        activeAlerts.value = data['active_alerts'] ?? 0;
      }
    } catch (e) {
      debugPrint('HomeController: Failed to fetch dashboard stats: $e');
    }
  }

  // ─── Expected Visitors ──────────────────────────────────
  Future<void> _fetchExpectedVisitors() async {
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
      debugPrint('HomeController: Failed to fetch expected visitors: $e');
    }
  }

  // ─── Recent Staff Entries ───────────────────────────────
  Future<void> _fetchRecentStaff() async {
    try {
      final response = await ApiClient.get('guard/recent-staff');
      if (response['success'] == true && response['data'] != null) {
        final list = response['data'] is List
            ? response['data']
            : response['data']['staff'] ?? [];
        recentStaffEntries.value = List<Map<String, dynamic>>.from(
          (list as List).map((e) => Map<String, dynamic>.from(e)),
        );
      }
    } catch (e) {
      debugPrint('HomeController: Failed to fetch recent staff: $e');
    }
  }

  // ─── Guard Stats ────────────────────────────────────────
  Future<void> _fetchGuardStats() async {
    try {
      final response = await ApiClient.get('guard/stats');
      if (response['success'] == true && response['data'] != null) {
        guardStats.value = Map<String, dynamic>.from(response['data']);
      }
    } catch (e) {
      debugPrint('HomeController: Failed to fetch guard stats: $e');
    }
  }

  // ─── Current Shift ──────────────────────────────────────
  Future<void> _fetchCurrentShift() async {
    try {
      final response = await ApiClient.get('guard/current-shift');
      if (response['success'] == true && response['data'] != null) {
        currentShift.value = Map<String, dynamic>.from(response['data']);
        isOnShift.value = response['data']['is_active'] == true;
      }
    } catch (e) {
      debugPrint('HomeController: Failed to fetch current shift: $e');
    }
  }

  // ─── Recent Activity ───────────────────────────────────
  Future<void> _fetchRecentActivity() async {
    try {
      final response = await ApiClient.get('guard/recent-activity');
      if (response['success'] == true && response['data'] != null) {
        final list = response['data'] is List
            ? response['data']
            : response['data']['activity'] ?? [];
        recentActivity.value = List<Map<String, dynamic>>.from(
          (list as List).map((e) => Map<String, dynamic>.from(e)),
        );
      }
    } catch (e) {
      debugPrint('HomeController: Failed to fetch recent activity: $e');
    }
  }

  // ─── Quick Actions ──────────────────────────────────────
  /// Quick check-in a pre-approved visitor by ID
  Future<bool> quickCheckInVisitor(int visitorId) async {
    try {
      final response = await ApiClient.post('guard/visitors/$visitorId/check-in');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Visitor checked in');
        // Refresh expected list and counts
        await Future.wait([
          _fetchExpectedVisitors(),
          _fetchDashboardStats(),
        ]);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Check-in failed');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Check-in failed');
      return false;
    }
  }
}
