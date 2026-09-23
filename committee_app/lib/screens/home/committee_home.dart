import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../api/api_client.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import 'more_screen.dart';
import '../../screens/guard/guard_screen.dart';

// ─── VIBRANT GRADIENT COLOR PALETTE ──────────────────────────────
class CommitteeColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color tertiary = Color(0xFFF27121);
  static const Color accent = Color(0xFF00D2FF);

  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white, Color(0xFFF8F9FE)],
  );
}

// ─── HELPERS ──────────────────────────────────────────────────────
Color _getStatusColor(String status) {
  switch (status.toLowerCase()) {
    case 'approved':
      return const Color(0xFF10B981);
    case 'pending':
      return const Color(0xFFF59E0B);
    case 'rejected':
      return const Color(0xFFEF4444);
    default:
      return CommitteeColors.textSecondary;
  }
}

String capitalizeStr(String? str) {
  if (str == null || str.isEmpty) return '';
  return str[0].toUpperCase() + str.substring(1);
}

// ─── STATUS BADGE ──────────────────────────────────────────────
class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final Color color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        capitalizeStr(status),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

// ─── MAIN WIDGET ──────────────────────────────────────────────────
class CommitteeHome extends StatefulWidget {
  const CommitteeHome({super.key});

  @override
  State<CommitteeHome> createState() => _CommitteeHomeState();
}

class _CommitteeHomeState extends State<CommitteeHome>
    with SingleTickerProviderStateMixin {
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

  // ─── ANIMATION ──────────────────────────────────────────────
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    _loadDashboard();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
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
        _isLoading = false;
      });
      _animationController.forward(from: 0.0);
    } catch (e) {
      AppHelpers.showError('Failed to load dashboard');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CommitteeColors.background,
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
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ─── BOTTOM NAVIGATION ──────────────────────────────────────
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) {
            setState(() => _currentIndex = i);
            _animationController.reset();
            _animationController.forward();
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          selectedItemColor: CommitteeColors.primary,
          unselectedItemColor: CommitteeColors.textHint,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_outline),
              activeIcon: Icon(Icons.people),
              label: 'Residents',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Billing',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.report_problem_outlined),
              activeIcon: Icon(Icons.report_problem),
              label: 'Complaints',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu),
              activeIcon: Icon(Icons.menu),
              label: 'More',
            ),
          ],
        ),
      ),
    );
  }

  // ─── HOME TAB ──────────────────────────────────────────────────
  Widget _buildHomeTab() {
    return RefreshIndicator(
      onRefresh: _loadDashboard,
      color: CommitteeColors.primary,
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

  // ─── HEADER (clean, no badge) ────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        left: 20,
        right: 20,
        bottom: 24,
      ),
      decoration: BoxDecoration(
        gradient: CommitteeColors.headerGradient,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: CommitteeColors.primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Gradient border avatar
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.amber, Colors.pink],
                  ),
                ),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white,
                  child: Text(
                    _memberName.isNotEmpty ? _memberName[0].toUpperCase() : 'C',
                    style: const TextStyle(
                      color: CommitteeColors.primary,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, $_memberName 👋',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$_societyName • Committee',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              // Notification bell
              Stack(
                children: [
                  IconButton(
                    onPressed: () => Get.toNamed('/notifications'),
                    icon: const Icon(Icons.notifications_none,
                        color: Colors.white),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── DASHBOARD CONTENT ──────────────────────────────────────
  Widget _buildDashboardContent() {
    final totalResidents = (_stats['total_residents'] ?? 0) as num;
    final pendingApprovals = (_stats['pending_approvals'] ?? 0) as num;
    final revenueCollected = (_stats['revenue_collected'] ?? 0) as num;
    final pendingDues = (_stats['pending_dues'] ?? 0) as num;
    final openComplaints = (_stats['open_complaints'] ?? 0) as num;
    final upcomingMeetings = (_stats['upcoming_meetings'] ?? 0) as num;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats with spring scale
            Row(
              children: [
                _buildStatCard('Total Residents', totalResidents.toString(),
                    Icons.people, CommitteeColors.primary, index: 0),
                const SizedBox(width: 12),
                _buildStatCard(
                    'Pending Approvals',
                    pendingApprovals.toString(),
                    Icons.pending_actions,
                    CommitteeColors.secondary,
                    onTap: pendingApprovals > 0 ? _showPendingRequests : null,
                    index: 1),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildStatCard(
                    'Revenue Collected',
                    AppHelpers.formatCurrency(revenueCollected),
                    Icons.account_balance_wallet,
                    CommitteeColors.tertiary,
                    index: 2),
                const SizedBox(width: 12),
                _buildStatCard(
                    'Pending Dues',
                    AppHelpers.formatCurrency(pendingDues),
                    Icons.money_off,
                    const Color(0xFFEF4444),
                    index: 3),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildStatCard('Open Complaints', openComplaints.toString(),
                    Icons.report_problem, CommitteeColors.accent, index: 4),
                const SizedBox(width: 12),
                _buildStatCard('Upcoming Meetings', upcomingMeetings.toString(),
                    Icons.event, CommitteeColors.primary, index: 5),
              ],
            ),
            const SizedBox(height: 24),
            // Quick Actions with gradient icons
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: CommitteeColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildQuickAction('Generate\nBills', Icons.receipt,
                      CommitteeColors.primary, () {
                        Get.toNamed('/generate-bills');
                      }),
                  _buildQuickAction('Create\nNotice', Icons.campaign,
                      CommitteeColors.secondary, () {
                        Get.toNamed('/notices/create');
                      }),
                  _buildQuickAction('Schedule\nMeeting', Icons.event_available,
                      CommitteeColors.tertiary, () {
                        Get.toNamed('/meetings/schedule');
                      }),
                  _buildQuickAction('View\nReports', Icons.bar_chart,
                      CommitteeColors.accent, () {
                        Get.toNamed('/reports');
                      }),
                  _buildQuickAction('Committee\nGuard', Icons.security,
                      const Color(0xFF10B981), () {
                        Get.to(() => const GuardScreen());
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
              ..._recentComplaints.asMap().entries.map((entry) =>
                  _buildComplaintTile(entry.value, entry.key)),
            const SizedBox(height: 24),
            // Upcoming Meetings
            _buildSectionHeader('Upcoming Meetings', () {
              Get.toNamed('/meetings');
            }),
            const SizedBox(height: 8),
            if (_upcomingMeetings.isEmpty)
              _buildEmptyState('No upcoming meetings')
            else
              ..._upcomingMeetings.asMap().entries
                  .map((entry) => _buildMeetingTile(entry.value, entry.key)),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ─── STAT CARD (with spring scale) ──────────────────────────
  Widget _buildStatCard(
      String title,
      String value,
      IconData icon,
      Color color, {
        VoidCallback? onTap,
        required int index,
      }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.8, end: 1.0),
          duration: const Duration(milliseconds: 600),
          curve: Curves.elasticOut,
          builder: (context, scale, child) {
            return Transform.scale(
              scale: scale,
              child: child,
            );
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: CommitteeColors.cardGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(height: 10),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: CommitteeColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: CommitteeColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── QUICK ACTION (gradient border) ────────────────────────
  Widget _buildQuickAction(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 12),
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withOpacity(0.1), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SECTION HEADER ──────────────────────────────────────────
  Widget _buildSectionHeader(String title, VoidCallback onViewAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: CommitteeColors.textPrimary,
          ),
        ),
        TextButton(
          onPressed: onViewAll,
          style: TextButton.styleFrom(
            foregroundColor: CommitteeColors.primary,
          ),
          child: const Text(
            'View All',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ─── COMPLAINT TILE (staggered) ──────────────────────────────
  Widget _buildComplaintTile(Map<String, dynamic> complaint, int index) {
    final String status = complaint['status'] as String? ?? 'pending';
    final Color statusColor = _getStatusColor(status);

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, 0.1),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: _animationController,
          curve: Interval(0.03 * (index + 1), 1.0,
              curve: Curves.easeOut),
        )),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: CommitteeColors.cardGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: CommitteeColors.textHint.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [statusColor.withOpacity(0.2), statusColor.withOpacity(0.05)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.report_problem_outlined,
                    color: statusColor, size: 18),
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
                        color: CommitteeColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Flat ${complaint['flat_number'] as String? ?? ''} - ${AppHelpers.timeAgo(complaint['created_at'] as String?)}',
                      style: const TextStyle(
                          fontSize: 12, color: CommitteeColors.textSecondary),
                    ),
                  ],
                ),
              ),
              StatusBadge(status: status),
            ],
          ),
        ),
      ),
    );
  }

  // ─── MEETING TILE ────────────────────────────────────────────
  Widget _buildMeetingTile(Map<String, dynamic> meeting, int index) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, 0.1),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: _animationController,
          curve: Interval(0.03 * (index + 1), 1.0,
              curve: Curves.easeOut),
        )),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: CommitteeColors.cardGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: CommitteeColors.textHint.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [CommitteeColors.secondary.withOpacity(0.2), CommitteeColors.secondary.withOpacity(0.05)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.event, color: CommitteeColors.secondary, size: 18),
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
                        color: CommitteeColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppHelpers.formatDate(meeting['date'] as String?)} - ${meeting['venue'] as String? ?? ''}',
                      style: const TextStyle(
                          fontSize: 12, color: CommitteeColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [CommitteeColors.secondary.withOpacity(0.2), CommitteeColors.secondary.withOpacity(0.05)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  meeting['type'] as String? ?? 'General',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: CommitteeColors.secondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: CommitteeColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: CommitteeColors.textHint.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          message,
          style: const TextStyle(fontSize: 13, color: CommitteeColors.textHint),
        ),
      ),
    );
  }

  // ─── TAB PLACEHOLDERS ──────────────────────────────────────────
  Widget _buildResidentsTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.people_outline, size: 48, color: CommitteeColors.textHint),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Get.toNamed('/residents'),
            style: ElevatedButton.styleFrom(
              backgroundColor: CommitteeColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text('View Residents'),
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
              size: 48, color: CommitteeColors.textHint),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Get.toNamed('/billing'),
            style: ElevatedButton.styleFrom(
              backgroundColor: CommitteeColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text('View Billing'),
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
              size: 48, color: CommitteeColors.textHint),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => Get.toNamed('/complaints'),
            style: ElevatedButton.styleFrom(
              backgroundColor: CommitteeColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text('View Complaints'),
          ),
        ],
      ),
    );
  }

  // ─── PENDING REQUESTS DIALOG ──────────────────────────────────
  Future<void> _showPendingRequests() async {
    try {
      final response = await ApiClient.get('move-requests', params: {'status': 'pending'});
      final List<dynamic> pendingList = response['data'] ?? [];

      if (pendingList.isEmpty) {
        AppHelpers.showInfo('No pending requests');
        return;
      }

      Get.dialog(
        Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            width: double.maxFinite,
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Pending Move Requests',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: CommitteeColors.textPrimary,
                  ),
                ),
                const Divider(),
                Expanded(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: pendingList.length,
                    itemBuilder: (ctx, index) =>
                        _buildPendingRequestTile(pendingList[index]),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Get.back(),
                  child: const Text('Close'),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.home, size: 16, color: CommitteeColors.textSecondary),
                const SizedBox(width: 6),
                Text('Flat $flat',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                StatusBadge(status: 'pending'),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Type: ${capitalizeStr(type)}',
              style: const TextStyle(
                  fontSize: 13, color: CommitteeColors.textSecondary),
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
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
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
                      backgroundColor: const Color(0xFFEF4444),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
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
      final response = await ApiClient.put(
          'move-requests/$requestId/status', body: {'status': status});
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











