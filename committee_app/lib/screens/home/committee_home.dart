import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import 'more_screen.dart';
import '../../screens/guard/guard_screen.dart';


// Helper for safe capitalize (if needed)
String capitalizeStr(String? str) {
  if (str == null || str.isEmpty) return '';
  return str[0].toUpperCase() + str.substring(1);
}

class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bgColor, textColor;
    switch (status.toLowerCase()) {
      case 'approved':
        bgColor = AppColors.approvedBg;
        textColor = AppColors.approvedText;
        break;
      case 'pending':
        bgColor = AppColors.pendingBg;
        textColor = AppColors.pendingText;
        break;
      case 'rejected':
        bgColor = AppColors.rejectedBg;
        textColor = AppColors.rejectedText;
        break;
      default:
        bgColor = AppColors.textHint.withOpacity(0.2);
        textColor = AppColors.textSecondary;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        capitalizeStr(status),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: textColor),
      ),
    );
  }
}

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
      // API calls: Fetch dashboard statistics (total residents, pending approvals,
      // revenue, pending dues, complaints, upcoming meetings, etc.)
      // Also fetch the 5 most recent complaints and the next 3 upcoming meetings.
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
          SliverToBoxAdapter(child: _buildHeader()),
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
    final totalResidents = (_stats['total_residents'] ?? 0) as num;
    final pendingApprovals = (_stats['pending_approvals'] ?? 0) as num;
    final revenueCollected = (_stats['revenue_collected'] ?? 0) as num;
    final pendingDues = (_stats['pending_dues'] ?? 0) as num;
    final openComplaints = (_stats['open_complaints'] ?? 0) as num;
    final upcomingMeetings = (_stats['upcoming_meetings'] ?? 0) as num;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1
          Row(
            children: [
              _buildStatCard('Total Residents',
                  totalResidents.toString(), Icons.people, AppColors.info),
              const SizedBox(width: 12),
              _buildStatCard(
                  'Pending Approvals',
                  pendingApprovals.toString(),
                  Icons.pending_actions,
                  AppColors.warning,
                  onTap: pendingApprovals > 0 ? _showPendingRequests : null),
            ],
          ),
          const SizedBox(height: 12),
          // Row 2
          Row(
            children: [
              _buildStatCard(
                  'Revenue Collected',
                  AppHelpers.formatCurrency(revenueCollected),
                  Icons.account_balance_wallet,
                  AppColors.success),
              const SizedBox(width: 12),
              _buildStatCard(
                  'Pending Dues',
                  AppHelpers.formatCurrency(pendingDues),
                  Icons.money_off,
                  AppColors.error),
            ],
          ),
          const SizedBox(height: 12),
          // Row 3
          Row(
            children: [
              _buildStatCard(
                  'Open Complaints',
                  openComplaints.toString(),
                  Icons.report_problem,
                  AppColors.warning),
              const SizedBox(width: 12),
              _buildStatCard(
                  'Upcoming Meetings',
                  upcomingMeetings.toString(),
                  Icons.event,
                  AppColors.secondary),
            ],
          ),
          const SizedBox(height: 24),
          // Quick Actions – with the new "Guard" action added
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
                  Get.toNamed('/notices/create');
                }),
                _buildQuickAction(
                    'Schedule\nMeeting', Icons.event_available, AppColors.secondary, () {
                  Get.toNamed('/meetings/schedule');
                }),
                _buildQuickAction(
                    'View\nReports', Icons.bar_chart, AppColors.warning, () {
                  Get.toNamed('/reports');
                }),
                // ─── NEW GUARD QUICK ACTION ────────────────────────────
                _buildQuickAction(
                    'Committee\nGuard', Icons.security, AppColors.primary, () {
                  Get.to(() => const GuardScreen()); // ✅ Direct navigation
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

  // ─── Stat Card ──────────────────────────────────────────
  Widget _buildStatCard(
      String title, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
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
      ),
    );
  }

  // ─── Quick Action ──────────────────────────────────────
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

  // ─── Section Header ────────────────────────────────────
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

  // ─── Complaint Tile ─────────────────────────────────────
  Widget _buildComplaintTile(Map<String, dynamic> complaint) {
    final String status = complaint['status'] as String? ?? 'pending';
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
                  complaint['title'] as String? ?? 'Untitled',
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
                  'Flat ${complaint['flat_number'] as String? ?? ''} - ${AppHelpers.timeAgo(complaint['created_at'] as String?)}',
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
              capitalizeStr(status),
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

  // ─── Meeting Tile ──────────────────────────────────────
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
                  meeting['title'] as String? ?? 'Meeting',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${AppHelpers.formatDate(meeting['date'] as String?)} - ${meeting['venue'] as String? ?? ''}',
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
              meeting['type'] as String? ?? 'General',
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

  // ─── Empty State ────────────────────────────────────────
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

  // ─── Tabs ──────────────────────────────────────────────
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
            onPressed: () => Get.toNamed('/billing'),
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

  // ─── Pending Approvals Dialog ──────────────────────────
  Future<void> _showPendingRequests() async {
    try {
      // API call: Fetch all pending move requests from the server
      // to display in a dialog for approval/rejection.
      final response = await ApiClient.get('move-requests', params: {'status': 'pending'});
      final List<dynamic> pendingList = response['data'] ?? [];

      if (pendingList.isEmpty) {
        AppHelpers.showInfo('No pending requests');
        return;
      }

      Get.dialog(
        Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            width: double.maxFinite,
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Pending Move Requests',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const Divider(),
                Expanded(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: pendingList.length,
                    itemBuilder: (ctx, index) => _buildPendingRequestTile(pendingList[index]),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      AppHelpers.showError('Failed to load pending requests');
    }
  }

  Widget _buildPendingRequestTile(Map<String, dynamic> request) {
    final String flat = request['flat_number'] as String? ?? '';
    final String type = request['resident_type'] as String? ?? '';
    final int id = request['id'] as int? ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.home, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text('Flat $flat', style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                StatusBadge(status: 'pending'),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Type: ${capitalizeStr(type)}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _approveRejectRequest(id, 'approved'),
                    icon: const Icon(Icons.check_circle, size: 16),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _approveRejectRequest(id, 'rejected'),
                    icon: const Icon(Icons.cancel, size: 16),
                    label: const Text('Reject'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _approveRejectRequest(int requestId, String status) async {
    try {
      // API call: Send the approval or rejection decision for a specific move request.
      final response = await ApiClient.put('move-requests/$requestId/status', body: {'status': status});
      if (response['success'] == true) {
        AppHelpers.showSuccess('Request $status');
        Get.back();
        _loadDashboard();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to update');
      }
    } catch (e) {
      AppHelpers.showError('Failed to update request');
    }
  }
}