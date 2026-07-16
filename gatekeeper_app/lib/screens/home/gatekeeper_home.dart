import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';

import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

class GatekeeperHome extends StatefulWidget {
  const GatekeeperHome({super.key});

  @override
  State<GatekeeperHome> createState() => _GatekeeperHomeState();
}

class _GatekeeperHomeState extends State<GatekeeperHome> {
  int _currentIndex = 0;  // 0=Home, 1=Scan, 2=Visitors, 3=Reports, 4=More
  bool _isLoading = true;

  Map<String, dynamic> _stats = {};
  Map<String, dynamic> _dailyStats = {};
  List<dynamic> _expectedVisitors = [];
  List<dynamic> _recentActivity = [];

  final GetStorage storage = GetStorage();

  String get guardName =>
      storage.read(AppConstants.keyUserName) ?? 'Guard';

  String get societyName =>
      storage.read(AppConstants.keySocietyName) ?? 'Society';

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    await Future.wait([
      loadDashboard(),
      _loadDailyStats(),
    ]);
  }

  Future<void> loadDashboard() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final statsResponse =
      await ApiClient.get('guard/dashboard-stats');

      final visitorsResponse = await ApiClient.get(
        'guard/expected-visitors',
        params: {
          'date': 'today',
        },
      );

      final activityResponse = await ApiClient.get(
        'guard/recent-activity',
        params: {
          'limit': '10',
        },
      );

      setState(() {
        _stats = statsResponse['data'] ?? {};
        _expectedVisitors = visitorsResponse['data']?['expected_visitors'] ?? [];
        _recentActivity = activityResponse['data'] ?? [];
      });
    } catch (e) {
      AppHelpers.showError('Dashboard load failed');
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _loadDailyStats() async {
    try {
      final response = await ApiClient.get('guard/daily-report', params: {
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      });
      print('=== DAILY REPORT RESPONSE ===');
      print(response);

      if (response['success'] == true) {
        final data = response['data'] ?? {};
        setState(() {
          _dailyStats = data;
        });
      } else {
        setState(() {
          _dailyStats = {
            'total_visitors': _stats['total_today'] ?? 0,
            'staff_present': _stats['staff_in'] ?? 0,
            'packages_received': _stats['packages'] ?? 0,
            'incidents': _stats['alerts'] ?? 0,
          };
        });
      }
    } catch (e) {
      setState(() {
        _dailyStats = {
          'total_visitors': _stats['total_today'] ?? 0,
          'staff_present': _stats['staff_in'] ?? 0,
          'packages_received': _stats['packages'] ?? 0,
          'incidents': _stats['alerts'] ?? 0,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          buildHomeScreen(),      // Index 0
          const SizedBox(),       // Index 1 - Scan (placeholder, will navigate)
          buildVisitorsScreen(),  // Index 2
          buildReportsScreen(),   // Index 3
          buildMoreScreen(),      // Index 4
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: AppColors.accent,  // ✅ Green color when selected
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        onTap: (index) {
          // ✅ Handle Scan button separately (Index 1)
          if (index == 1) {
            Get.toNamed('/scanner');
            return;
          }
          // ✅ Update index for all other tabs
          setState(() {
            _currentIndex = index;
          });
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
    );
  }

  // ================= HOME (Index 0) =================

  Widget buildHomeScreen() {
    return RefreshIndicator(
      onRefresh: () async {
        await loadDashboard();
        await _loadDailyStats();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Welcome Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.headerGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  guardName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on,
                      color: Colors.white70,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        societyName,
                        style: const TextStyle(
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Stats Row 1: Visitors + Staff
          Row(
            children: [
              buildStatCard(
                'Visitors',
                '${_dailyStats['total_visitors'] ?? 0}',
                Icons.people,
                AppColors.accent,
              ),
              const SizedBox(width: 10),
              buildStatCard(
                'Staff',
                '${_dailyStats['staff_present'] ?? 0}',
                Icons.badge,
                AppColors.info,
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Stats Row 2: Packages + Alerts
          Row(
            children: [
              buildStatCard(
                'Packages',
                '${_dailyStats['packages_received'] ?? 0}',
                Icons.inventory_2,
                AppColors.warning,
              ),
              const SizedBox(width: 10),
              buildStatCard(
                'Alerts',
                '${_dailyStats['incidents'] ?? 0}',
                Icons.warning,
                AppColors.error,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Scan QR Button
          GestureDetector(
            onTap: () {
              Get.toNamed('/scanner');
            },
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppColors.accentGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.qr_code_scanner,
                    color: Colors.white,
                    size: 28,
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Scan QR Code',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Expected Visitors Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Expected Visitors',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  Get.toNamed('/visitors');
                },
                child: const Text('See All'),
              ),
            ],
          ),

          const SizedBox(height: 10),

          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(),
            ),
          if (!_isLoading && _expectedVisitors.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: Text('No visitors today'),
              ),
            ),
          if (!_isLoading)
            ..._expectedVisitors.map(
                  (visitor) => buildVisitorCard(visitor),
            ),

          const SizedBox(height: 24),

          // Recent Activity Section
          const Text(
            'Recent Activity',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          if (!_isLoading)
            ..._recentActivity.map(
                  (activity) => _buildActivityCard(activity),
            ),
        ],
      ),
    );
  }

  Widget buildStatCard(
      String title,
      String value,
      IconData icon,
      Color color,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: color,
              size: 28,
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildVisitorCard(dynamic visitor) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.accent.withOpacity(0.1),
          child: Text(
            '${visitor['name'] ?? 'V'}'[0],
            style: const TextStyle(
              color: AppColors.accent,
            ),
          ),
        ),
        title: Text(visitor['name'] ?? 'Visitor'),
        subtitle: Text(visitor['purpose'] ?? ''),
        trailing: IconButton(
          icon: const Icon(
            Icons.check_circle,
            color: Colors.green,
          ),
          onPressed: () async {
            try {
              await ApiClient.post(
                'guard/approve-visitor',
                body: {
                  'visitor_id': visitor['id'],
                },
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

  Widget _buildActivityCard(dynamic item) {
    final name = item['person_name'] ?? item['name'] ?? 'Unknown';
    final purpose = item['description'] ?? item['purpose'] ?? '';
    final time = item['created_at'] ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: const Icon(Icons.history, color: AppColors.accent),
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
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 10, color: AppColors.textHint),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    AppHelpers.formatDate(time),
                    style: const TextStyle(fontSize: 10, color: AppColors.textHint),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.access_time, size: 10, color: AppColors.textHint),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    AppHelpers.formatTime(time),
                    style: const TextStyle(fontSize: 10, color: AppColors.textHint),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Text(
          AppHelpers.timeAgo(time),
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ),
    );
  }

  // ================= VISITORS (Index 2) =================

  Widget buildVisitorsScreen() {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Visitors'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          buildMenuCard(
            'Expected Visitors',
            Icons.people_outline,
                () {
              Get.toNamed('/visitors');
            },
          ),
          buildMenuCard(
            'Walk In Register',
            Icons.person_add_outlined,
                () {
              Get.toNamed('/visitors/walk-in');
            },
          ),
          buildMenuCard(
            'Visitor Log',
            Icons.list_alt_outlined,
                () {
              Get.toNamed('/visitors/log');
            },
          ),
        ],
      ),
    );
  }

  // ================= REPORTS (Index 3) =================

  Widget buildReportsScreen() {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Reports'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          buildMenuCard(
            'Daily Report',
            Icons.today_outlined,
                () {
              Get.toNamed('/reports');
            },
          ),
          buildMenuCard(
            'Visitor Analytics',
            Icons.bar_chart_outlined,
                () {
              Get.toNamed('/reports/analytics');
            },
          ),
          buildMenuCard(
            'Activity Timeline',
            Icons.timeline_outlined,
                () {
              Get.toNamed('/reports/timeline');
            },
          ),
        ],
      ),
    );
  }

  // ================= MORE (Index 4) =================

  Widget buildMoreScreen() {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('More'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          buildMenuCard(
            'Staff Entry',
            Icons.badge_outlined,
                () {
              Get.toNamed('/staff');
            },
          ),
          buildMenuCard(
            'Staff Attendance',
            Icons.fact_check_outlined,
                () {
              Get.toNamed('/staff/attendance');
            },
          ),
          buildMenuCard(
            'Package Logging',
            Icons.inventory_2_outlined,
                () {
              Get.toNamed('/packages');
            },
          ),
          buildMenuCard(
            'Emergency',
            Icons.emergency_outlined,
                () {
              Get.toNamed('/emergency');
            },
          ),
          buildMenuCard(
            'My Shifts',
            Icons.schedule_outlined,
                () {
              Get.toNamed('/shifts');
            },
          ),
          buildMenuCard(
            'Vehicle Log',
            Icons.directions_car_outlined,
                () {
              Get.toNamed('/parking');
            },
          ),
          buildMenuCard(
            'Profile',
            Icons.person_outline,
                () {
              Get.toNamed('/profile');
            },
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () async {
              await storage.erase();
              Get.offAllNamed('/login');
            },
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildMenuCard(
      String title,
      IconData icon,
      VoidCallback onTap,
      ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 2,
      child: ListTile(
        leading: Icon(
          icon,
          color: AppColors.accent,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: AppColors.textHint,
        ),
        onTap: onTap,
      ),
    );
  }
}