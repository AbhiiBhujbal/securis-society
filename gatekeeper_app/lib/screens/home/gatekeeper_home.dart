import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';

import '../../api/api_client.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

// ================= NEW COLOR PALETTE (SUNSET THEME) =================
class NewColors {
  static const Color primary = Color(0xFF2C3E7A);      // Deep indigo-blue
  static const Color primaryDark = Color(0xFF1A235A);   // Darker navy
  static const Color accent = Color(0xFFFF6B35);        // Warm coral-orange
  static const Color accent2 = Color(0xFF38B2AC);       // Soft teal
  static const Color background = Color(0xFFF9FAFB);    // Light cream
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1A202C);
  static const Color textSecondary = Color(0xFF4A5568);
  static const Color textHint = Color(0xFFA0AEC0);
  static const Color error = Color(0xFFE53E3E);
}

class GatekeeperHome extends StatefulWidget {
  const GatekeeperHome({super.key});

  @override
  State<GatekeeperHome> createState() => _GatekeeperHomeState();
}

class _GatekeeperHomeState extends State<GatekeeperHome>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  bool _isLoading = true;
  late AnimationController _animationController;

  Map<String, dynamic> _stats = {};
  Map<String, dynamic> _dailyStats = {};
  List<dynamic> _expectedVisitors = [];
  List<dynamic> _recentActivity = [];

  final GetStorage storage = GetStorage();

  String get guardName => storage.read(AppConstants.keyUserName) ?? 'Guard';
  String get societyName => storage.read(AppConstants.keySocietyName) ?? 'Society';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _loadAllData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    await Future.wait([loadDashboard(), _loadDailyStats()]);
    if (mounted) _animationController.forward();
  }

  Future<void> loadDashboard() async {
    setState(() => _isLoading = true);
    try {
      final statsResponse = await ApiClient.get('guard/dashboard-stats');
      final visitorsResponse = await ApiClient.get(
        'guard/expected-visitors',
        params: {'date': 'today'},
      );
      final activityResponse = await ApiClient.get(
        'guard/recent-activity',
        params: {'limit': '10'},
      );
      setState(() {
        _stats = statsResponse['data'] ?? {};
        _expectedVisitors = visitorsResponse['data']?['expected_visitors'] ?? [];
        _recentActivity = activityResponse['data'] ?? [];
      });
    } catch (e) {
      AppHelpers.showError('Dashboard load failed');
    }
    setState(() => _isLoading = false);
  }

  Future<void> _loadDailyStats() async {
    try {
      final response = await ApiClient.get(
        'guard/daily-report',
        params: {'date': DateFormat('yyyy-MM-dd').format(DateTime.now())},
      );
      if (response['success'] == true) {
        setState(() => _dailyStats = response['data'] ?? {});
      } else {
        _setFallbackStats();
      }
    } catch (e) {
      _setFallbackStats();
    }
  }

  void _setFallbackStats() {
    setState(() {
      _dailyStats = {
        'total_visitors': _stats['total_today'] ?? 0,
        'staff_present': _stats['staff_in'] ?? 0,
        'packages_received': _stats['packages'] ?? 0,
        'incidents': _stats['alerts'] ?? 0,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NewColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeScreen(),
          const SizedBox.shrink(),
          _buildVisitorsScreen(),
          _buildReportsScreen(),
          _buildMoreScreen(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ---------- BOTTOM NAV ----------
  Widget _buildBottomNav() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          selectedItemColor: NewColors.accent,
          unselectedItemColor: NewColors.textHint,
          type: BottomNavigationBarType.fixed,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          onTap: (index) {
            if (index == 1) {
              Get.toNamed('/scanner');
              return;
            }
            setState(() => _currentIndex = index);
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.qr_code_scanner_outlined),
              activeIcon: Icon(Icons.qr_code_scanner),
              label: 'Scan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_outline),
              activeIcon: Icon(Icons.people),
              label: 'Visitors',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart),
              label: 'Reports',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_outlined),
              activeIcon: Icon(Icons.menu),
              label: 'More',
            ),
          ],
        ),
      ),
    );
  }

  // ================= HOME SCREEN =================
  Widget _buildHomeScreen() {
    return RefreshIndicator(
      onRefresh: () async {
        await loadDashboard();
        await _loadDailyStats();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWaveHeader(),
            const SizedBox(height: 24),

            // Stat cards
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.2,
                children: [
                  _buildGlassStatCard(
                    'Visitors',
                    _dailyStats['total_visitors'] ?? 0,
                    Icons.people,
                    NewColors.accent,
                  ),
                  _buildGlassStatCard(
                    'Staff',
                    _dailyStats['staff_present'] ?? 0,
                    Icons.badge,
                    NewColors.accent2,
                  ),
                  _buildGlassStatCard(
                    'Packages',
                    _dailyStats['packages_received'] ?? 0,
                    Icons.inventory_2,
                    Colors.orange,
                  ),
                  _buildGlassStatCard(
                    'Alerts',
                    _dailyStats['incidents'] ?? 0,
                    Icons.warning,
                    NewColors.error,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Scan button (updated gradient)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: () => Get.toNamed('/scanner'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [NewColors.accent, Colors.orangeAccent],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: NewColors.accent.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.qr_code_scanner, color: Colors.white, size: 30),
                      const SizedBox(width: 12),
                      const Text(
                        'Scan QR Code',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 28),

            // Expected visitors
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '📋 Expected Visitors',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: NewColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _currentIndex = 2),
                    child: Text(
                      'See All',
                      style: TextStyle(
                        color: NewColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_expectedVisitors.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 30),
                alignment: Alignment.center,
                child: Text(
                  '✨ No expected visitors today',
                  style: TextStyle(color: NewColors.textSecondary),
                ),
              )
            else
              ..._expectedVisitors.map((v) => _buildModernVisitorCard(v)),

            const SizedBox(height: 24),

            // Recent activity
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '⏳ Recent Activity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: NewColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_recentActivity.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 30),
                alignment: Alignment.center,
                child: Text(
                  'No recent activity yet',
                  style: TextStyle(color: NewColors.textSecondary),
                ),
              )
            else
              ..._recentActivity.map((a) => _buildModernActivityCard(a)),
          ],
        ),
      ),
    );
  }

  // ---------- WAVE HEADER (updated gradient) ----------
  Widget _buildWaveHeader() {
    return ClipPath(
      clipper: WaveClipper(),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 48, 20, 32),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [NewColors.primary, NewColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: Colors.white.withOpacity(0.2),
              child: Text(
                guardName.isNotEmpty ? guardName[0].toUpperCase() : 'G',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello,',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    guardName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      Icon(Icons.location_on, color: Colors.white70, size: 14),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          societyName,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- GLASS STAT CARD ----------
  Widget _buildGlassStatCard(String title, int value, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                const SizedBox(height: 8),
                TweenAnimationBuilder(
                  tween: Tween<int>(begin: 0, end: value),
                  duration: const Duration(milliseconds: 600),
                  builder: (context, int val, _) => Text(
                    val.toString(),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: NewColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: NewColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- VISITOR & ACTIVITY CARDS ----------
  Widget _buildModernVisitorCard(dynamic visitor) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: NewColors.accent.withOpacity(0.1),
          child: Text(
            (visitor['name'] ?? 'V')[0].toUpperCase(),
            style: TextStyle(
              color: NewColors.accent,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          visitor['name'] ?? 'Visitor',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(visitor['purpose'] ?? 'No purpose'),
        trailing: IconButton(
          icon: const Icon(Icons.check_circle, color: Colors.green),
          onPressed: () async {
            try {
              await ApiClient.post(
                'guard/approve-visitor',
                body: {'visitor_id': visitor['id']},
              );
              AppHelpers.showSuccess('Visitor Approved');
              await loadDashboard();
              await _loadDailyStats();
            } catch (e) {
              AppHelpers.showError('Approval Failed');
            }
          },
        ),
      ),
    );
  }

  Widget _buildModernActivityCard(dynamic item) {
    final name = item['person_name'] ?? item['name'] ?? 'Unknown';
    final purpose = item['description'] ?? item['purpose'] ?? '';
    final time = item['created_at'] ?? '';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: NewColors.accent2.withOpacity(0.1),
          child: Icon(Icons.history, color: NewColors.accent2, size: 20),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              purpose,
              style: TextStyle(fontSize: 12, color: NewColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 10, color: NewColors.textHint),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    AppHelpers.formatDate(time),
                    style: TextStyle(fontSize: 10, color: NewColors.textHint),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.access_time, size: 10, color: NewColors.textHint),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    AppHelpers.formatTime(time),
                    style: TextStyle(fontSize: 10, color: NewColors.textHint),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Text(
          AppHelpers.timeAgo(time),
          style: TextStyle(fontSize: 11, color: NewColors.textHint),
        ),
      ),
    );
  }

  // ================= VISITORS SCREEN =================
  Widget _buildVisitorsScreen() {
    return _buildTabScaffold(
      title: 'Visitors',
      children: [
        _buildMenuCard('Expected Visitors', Icons.people_outline, () => Get.toNamed('/visitors')),
        _buildMenuCard('Walk In Register', Icons.person_add_outlined, () => Get.toNamed('/visitors/walk-in')),
        _buildMenuCard('Visitor Log', Icons.list_alt_outlined, () => Get.toNamed('/visitors/log')),
      ],
    );
  }

  // ================= REPORTS SCREEN =================
  Widget _buildReportsScreen() {
    return _buildTabScaffold(
      title: 'Reports',
      children: [
        _buildMenuCard('Daily Report', Icons.today_outlined, () => Get.toNamed('/reports')),
        _buildMenuCard('Visitor Analytics', Icons.bar_chart_outlined, () => Get.toNamed('/reports/analytics')),
        _buildMenuCard('Activity Timeline', Icons.timeline_outlined, () => Get.toNamed('/reports/timeline')),
      ],
    );
  }

  // ================= MORE SCREEN =================
  Widget _buildMoreScreen() {
    return _buildTabScaffold(
      title: 'More',
      children: [
        _buildMenuCard('Staff Entry', Icons.badge_outlined, () => Get.toNamed('/staff')),
        _buildMenuCard('Staff Attendance', Icons.fact_check_outlined, () => Get.toNamed('/staff/attendance')),
        _buildMenuCard('Package Logging', Icons.inventory_2_outlined, () => Get.toNamed('/packages')),
        _buildMenuCard('Emergency', Icons.emergency_outlined, () => Get.toNamed('/emergency')),
        _buildMenuCard('My Shifts', Icons.schedule_outlined, () => Get.toNamed('/shifts')),
        _buildMenuCard('Vehicle Log', Icons.directions_car_outlined, () => Get.toNamed('/parking')),
        _buildMenuCard('Profile', Icons.person_outline, () => Get.toNamed('/profile')),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          onPressed: () async {
            await storage.erase();
            Get.offAllNamed('/login');
          },
          icon: const Icon(Icons.logout),
          label: const Text('Logout'),
          style: ElevatedButton.styleFrom(
            backgroundColor: NewColors.error,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            minimumSize: const Size(double.infinity, 48),
          ),
        ),
      ],
    );
  }

  // ================= HELPERS =================
  Widget _buildTabScaffold({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 40, 16, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [NewColors.primary, NewColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(28),
              bottomRight: Radius.circular(28),
            ),
          ),
          child: Row(
            children: [
              const BackButton(color: Colors.white),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuCard(String title, IconData icon, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: NewColors.accent.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: NewColors.accent, size: 22),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: NewColors.textPrimary,
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: NewColors.textHint),
        onTap: onTap,
      ),
    );
  }
}

// ================= WAVE CLIPPER =================
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 30);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height,
      size.width * 0.5,
      size.height - 20,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 30,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}








