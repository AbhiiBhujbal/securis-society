import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/visitor_model.dart';
import '../utils/helpers.dart';

class HomeController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxList<Map<String, dynamic>> notices = <Map<String, dynamic>>[].obs;

  // ✅ CHANGE: Use VisitorModel instead of Map
  final RxList<VisitorModel> pendingVisitors = <VisitorModel>[].obs;

  final RxInt unpaidBillsCount = 0.obs;
  final RxInt openComplaintsCount = 0.obs;
  final RxInt selectedTabIndex = 0.obs;

  // Atmosphere
  final RxString atmosphereType = 'auto'.obs;
  final RxString atmosphereIntensity = 'normal'.obs;
  final RxString atmosphereMessage = ''.obs;

  // Guard-specific
  final RxList<Map<String, dynamic>> expectedVisitorsToday =
      <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> recentStaffEntries =
      <Map<String, dynamic>>[].obs;
  final RxInt visitorsToday = 0.obs;
  final RxInt staffCheckedIn = 0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchDashboardData();
    fetchAtmosphere();
  }

  Future<void> fetchDashboardData() async {
    isLoading.value = true;
    try {
      if (ApiClient.isGuard) {
        await _fetchGuardDashboard();
      } else {
        await _fetchResidentDashboard();
      }
    } catch (e) {
      AppHelpers.showError('Failed to load dashboard data');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _fetchResidentDashboard() async {
    final results = await Future.wait([
      ApiClient.get('notices', params: {'limit': '5'}),
      ApiClient.get('visitors', params: {'status': 'pending'}),
      ApiClient.get('maintenance/bills', params: {'status': 'pending', 'limit': '1'}),
      ApiClient.get('complaints', params: {'status': 'open', 'limit': '1'}),
    ]);

    // Recent notices
    final noticesResult = results[0];
    if (noticesResult['success'] == true) {
      final data = noticesResult['data'];
      if (data is List) {
        notices.value = data.map((e) => Map<String, dynamic>.from(e)).toList();
      }
    }

    // ✅ FIX: Pending visitors - Convert to VisitorModel
    final visitorsResult = results[1];
    if (visitorsResult['success'] == true) {
      final data = visitorsResult['data'];
      if (data is List) {
        pendingVisitors.value = data.map((json) => VisitorModel.fromJson(json)).toList();
      }
    }

    // Unpaid bills count
    final billsResult = results[2];
    if (billsResult['success'] == true) {
      final data = billsResult['data'];
      if (data is List) {
        unpaidBillsCount.value = data.length;
      } else {
        unpaidBillsCount.value = billsResult['pagination']?['total'] ?? 0;
      }
    }

    // Open complaints count
    final complaintsResult = results[3];
    if (complaintsResult['success'] == true) {
      final data = complaintsResult['data'];
      if (data is List) {
        openComplaintsCount.value = data.length;
      } else {
        openComplaintsCount.value = complaintsResult['pagination']?['total'] ?? 0;
      }
    }
  }

  Future<void> _fetchGuardDashboard() async {
    final results = await Future.wait([
      ApiClient.get('guard/expected-visitors'),
      ApiClient.get('guard/recent-staff'),
      ApiClient.get('guard/stats'),
    ]);

    // Expected visitors today
    final visitorsResult = results[0];
    if (visitorsResult['success'] == true) {
      final data = visitorsResult['data'];
      final visitors = data is Map ? (data['visitors'] ?? []) : (data is List ? data : []);
      expectedVisitorsToday.value = (visitors as List).map((e) => Map<String, dynamic>.from(e)).toList();
    }

    // Recent staff entries
    final staffResult = results[1];
    if (staffResult['success'] == true) {
      final data = staffResult['data'];
      final entries = data is Map ? (data['staff_entries'] ?? []) : (data is List ? data : []);
      recentStaffEntries.value = (entries as List).map((e) => Map<String, dynamic>.from(e)).toList();
    }

    // Stats
    final statsResult = results[2];
    if (statsResult['success'] == true) {
      final data = statsResult['data'] ?? {};
      visitorsToday.value = data['visitors_today'] ?? 0;
      staffCheckedIn.value = data['staff_checked_in'] ?? 0;
    }
  }

  Future<void> fetchAtmosphere() async {
    try {
      final response = await ApiClient.get('auth/atmosphere');
      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        atmosphereType.value = data['type'] ?? 'auto';
        atmosphereIntensity.value = data['intensity'] ?? 'normal';
        atmosphereMessage.value = data['message'] ?? '';
      }
    } catch (_) {}
  }

  Future<void> refreshData() async {
    await fetchDashboardData();
    fetchAtmosphere(); // non-blocking
  }

  void changeTab(int index) {
    selectedTabIndex.value = index;
  }

  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }
}