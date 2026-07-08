import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../models/complaint_model.dart';
import '../models/notice_model.dart';
import '../utils/helpers.dart';

class HomeController extends GetxController {
  // Dashboard stats
  final totalResidents = 0.obs;
  final pendingApprovals = 0.obs;
  final totalRevenue = 0.0.obs;
  final pendingDues = 0.0.obs;
  final openComplaints = 0.obs;
  final upcomingMeetings = 0.obs;
  final totalFlats = 0.obs;
  final occupiedFlats = 0.obs;
  final activeStaff = 0.obs;
  final overduePayments = 0.obs;

  // Recent items
  final recentNotices = <NoticeModel>[].obs;
  final recentComplaints = <ComplaintModel>[].obs;

  // State
  final isLoading = false.obs;
  final isRefreshing = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchDashboardData();
  }

  Future<void> fetchDashboardData() async {
    isLoading.value = true;
    try {
      await Future.wait([
        _fetchStats(),
        _fetchRecentNotices(),
        _fetchRecentComplaints(),
      ]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshDashboard() async {
    isRefreshing.value = true;
    try {
      await Future.wait([
        _fetchStats(),
        _fetchRecentNotices(),
        _fetchRecentComplaints(),
      ]);
    } finally {
      isRefreshing.value = false;
    }
  }

  Future<void> _fetchStats() async {
    try {
      // API call: Fetch dashboard statistics (total residents, pending approvals,
      // revenue, pending dues, complaints, meetings, flats, staff, overdue payments, etc.)
      final response = await ApiClient.get('${ApiConfig.committee}/dashboard');

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];

        totalResidents.value = data['total_residents'] ?? 0;
        pendingApprovals.value = data['pending_approvals'] ?? 0;
        totalRevenue.value = (data['total_revenue'] ?? 0).toDouble();
        pendingDues.value = (data['pending_dues'] ?? 0).toDouble();
        openComplaints.value = data['open_complaints'] ?? 0;
        upcomingMeetings.value = data['upcoming_meetings'] ?? 0;
        totalFlats.value = data['total_flats'] ?? 0;
        occupiedFlats.value = data['occupied_flats'] ?? 0;
        activeStaff.value = data['active_staff'] ?? 0;
        overduePayments.value = data['overdue_payments'] ?? 0;
      }
    } catch (e) {
      // Silently fail for dashboard stats; the UI shows default 0 values
    }
  }

  Future<void> _fetchRecentNotices() async {
    try {
      // API call: Fetch the 5 most recent notices from the server to display on the home screen.
      final response = await ApiClient.get(
        '${ApiConfig.notices}/list',
        params: {'limit': '5'},
      );

      if (response['success'] == true && response['data'] != null) {
        final list = response['data'] is List ? response['data'] : response['data']['notices'] ?? [];
        recentNotices.value = (list as List)
            .map((e) => NoticeModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      // Silently fail
    }
  }

  Future<void> _fetchRecentComplaints() async {
    try {
      // API call: Fetch the 5 most recent complaints with status 'pending' or 'in_progress'
      // to show them in the "Recent Complaints" section.
      final response = await ApiClient.get(
        '${ApiConfig.complaints}/list',
        params: {'limit': '5', 'status': 'pending,in_progress'},
      );

      if (response['success'] == true && response['data'] != null) {
        final list = response['data'] is List ? response['data'] : response['data']['complaints'] ?? [];
        recentComplaints.value = (list as List)
            .map((e) => ComplaintModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      // Silently fail
    }
  }

  // Quick action helpers
  double get occupancyRate {
    if (totalFlats.value == 0) return 0;
    return (occupiedFlats.value / totalFlats.value) * 100;
  }

  double get collectionRate {
    if (totalRevenue.value + pendingDues.value == 0) return 0;
    return (totalRevenue.value / (totalRevenue.value + pendingDues.value)) * 100;
  }

  String get formattedRevenue => AppHelpers.formatCurrency(totalRevenue.value);
  String get formattedDues => AppHelpers.formatCurrency(pendingDues.value);
}