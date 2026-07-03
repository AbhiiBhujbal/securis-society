import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import 'more_screen.dart';

class CommitteeHome extends StatefulWidget {
  const CommitteeHome({super.key});

  @override
  State<CommitteeHome> createState() => _CommitteeHomeState();
}

class _CommitteeHomeState extends State<CommitteeHome> {
  int _currentIndex = 0;
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};
  List<dynamic> _recentComplaints = [];
  List<dynamic> _upcomingMeetings = [];

  final _storage = GetStorage();
  String get _memberName =>
      _storage.read(AppConstants.keyUserName) ?? 'Committee Member';
  String get _societyName =>
      _storage.read(AppConstants.keySocietyName) ?? 'Society';

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient.get('committee/dashboard-stats'),
        ApiClient.get('committee/recent-complaints', params: {'limit': '5'}),
        ApiClient.get('committee/upcoming-meetings', params: {'limit': '3'}),
      ]);
      setState(() {
        _stats = results[0]['data'] ?? {};
        _recentComplaints = results[1]['data'] ?? [];
        _upcomingMeetings = results[2]['data'] ?? [];
      });
    } catch (e) {
      AppHelpers.showError('Failed to load dashboard');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeTab(),
          _buildResidentsTab(),
          _buildBillingTab(),
          _buildComplaintsTab(),
          const MoreScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.surface,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textHint,
          selectedFontSize: 12,
          unselectedFontSize: 11,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard),
                label: 'Home'),
            BottomNavigationBarItem(
                icon: Icon(Icons.people_outline),
                activeIcon: Icon(Icons.people),
                label: 'Residents'),
            BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                activeIcon: Icon(Icons.receipt_long),
                label: 'Billing'),
            BottomNavigationBarItem(
                icon: Icon(Icons.report_problem_outlined),
                activeIcon: Icon(Icons.report_problem),
                label: 'Complaints'),
            BottomNavigationBarItem(
                icon: Icon(Icons.menu),
                activeIcon: Icon(Icons.menu),
                label: 'More'),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab() {
    return RefreshIndicator(
      onRefresh: _loadDashboard,
      color: AppColors.accent,
      child: CustomScrollView(
        slivers: [
          // Header
          SliverToBoxAdapter(child: _buildHeader()),
          // Stats
          SliverToBoxAdapter(
            child: _isLoading
                ? const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : _buildDashboardContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        left: 20,
        right: 20,
        bottom: 20,
      ),
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.accent,
                child: Text(
                  _memberName.isNotEmpty ? _memberName[0].toUpperCase() : 'C',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome, $_memberName',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$_societyName  |  Committee Member',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Get.toNamed('/notifications'),
                icon: const Icon(Icons.notifications_outlined,
                    color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardContent() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stat cards - Row 1
          Row(
            children: [
              _buildStatCard('Total Residents',
                  '${_stats['total_residents'] ?? 0}', Icons.people, AppColors.info),
              const SizedBox(width: 12),
              _buildStatCard(
                  'Pending Approvals',
                  '${_stats['pending_approvals'] ?? 0}',
                  Icons.pending_actions,
                  AppColors.warning),
            ],
          ),
          const SizedBox(height: 12),
          // Stat cards - Row 2
          Row(
            children: [
              _buildStatCard(
                  'Revenue Collected',
                  AppHelpers.formatCurrency(_stats['revenue_collected'] ?? 0),
                  Icons.account_balance_wallet,
                  AppColors.success),
              const SizedBox(width: 12),
              _buildStatCard(
                  'Pending Dues',
                  AppHelpers.formatCurrency(_stats['pending_dues'] ?? 0),
                  Icons.money_off,
                  AppColors.error),
            ],
          ),
          const SizedBox(height: 12),
          // Stat cards - Row 3
          Row(
            children: [
              _buildStatCard(
                  'Open Complaints',
                  '${_stats['open_complaints'] ?? 0}',
                  Icons.report_problem,
                  AppColors.warning),
              const SizedBox(width: 12),
              _buildStatCard(
                  'Upcoming Meetings',
                  '${_stats['upcoming_meetings'] ?? 0}',
                  Icons.event,
                  AppColors.secondary),
            ],
          ),
          const SizedBox(height: 24),
          // Quick Actions
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildQuickAction(
                    'Generate\nBills', Icons.receipt, AppColors.success, () {
                  Get.toNamed('/generate-bills');
                }),
                _buildQuickAction(
                    'Create\nNotice', Icons.campaign, AppColors.info, () {
                  Get.toNamed('/create-notice');
                }),
                _buildQuickAction(
                    'Schedule\nMeeting', Icons.event_available, AppColors.secondary, () {
                  Get.toNamed('/schedule-meeting');
                }),
                _buildQuickAction(
                    'View\nReports', Icons.bar_chart, AppColors.warning, () {
                  Get.toNamed('/dashboard-report');
                }),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Recent Complaints
          _buildSectionHeader('Recent Complaints', () {
            setState(() => _currentIndex = 3);
          }),
          const SizedBox(height: 8),
          if (_recentComplaints.isEmpty)
            _buildEmptyState('No recent complaints')
          else
            ..._recentComplaints.map((c) => _buildComplaintTile(c)),
          const SizedBox(height: 24),
          // Upcoming Meetings
          _buildSectionHeader('Upcoming Meetings', () {
            Get.toNamed('/meetings');
          }),
          const SizedBox(height: 8),
          if (_upcomingMeetings.isEmpty)
            _buildEmptyState('No upcoming meetings')
          else
            ..._upcomingMeetings.map((m) => _buildMeetingTile(m)),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 90,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onViewAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        TextButton(
          onPressed: onViewAll,
          child: const Text(
            'View All',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComplaintTile(Map<String, dynamic> complaint) {
    final status = complaint['status'] ?? 'pending';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppHelpers.getStatusColor(status).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.report_problem_outlined,
                color: AppHelpers.getStatusColor(status), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  complaint['title'] ?? 'Untitled',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  'Flat ${complaint['flat_number'] ?? ''} - ${AppHelpers.timeAgo(complaint['created_at'])}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppHelpers.getStatusBgColor(status),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status.capitalizeFirst ?? status,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppHelpers.getStatusColor(status),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeetingTile(Map<String, dynamic> meeting) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.secondary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.event, color: AppColors.secondary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meeting['title'] ?? 'Meeting',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${AppHelpers.formatDate(meeting['date'])} - ${meeting['venue'] ?? ''}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.secondaryLight,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              meeting['type'] ?? 'General',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          message,
          style: const TextStyle(fontSize: 13, color: AppColors.textHint),
        ),
      ),
    );
  }

  Widget _buildResidentsTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.people_outline, size: 48, color: AppColors.textHint),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Get.toNamed('/residents'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('View Residents',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildBillingTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.receipt_long_outlined,
              size: 48, color: AppColors.textHint),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Get.toNamed('/billing-dashboard'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('View Billing',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildComplaintsTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.report_problem_outlined,
              size: 48, color: AppColors.textHint),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Get.toNamed('/complaints'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('View Complaints',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
