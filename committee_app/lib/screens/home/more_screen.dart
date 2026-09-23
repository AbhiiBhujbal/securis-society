
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';

// ─── LOCAL COLOUR PALETTE (consistent with dashboard) ──────────
class MoreColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);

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

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = GetStorage();
    final name = storage.read(AppConstants.keyUserName) ?? 'Committee Member';
    final society = storage.read(AppConstants.keySocietyName) ?? 'Society';

    return Scaffold(
      backgroundColor: MoreColors.background,
      body: CustomScrollView(
        slivers: [
          // ─── Header (glass‑morphic gradient) ────────────────────
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 16,
                left: 20,
                right: 20,
                bottom: 24,
              ),
              decoration: const BoxDecoration(
                gradient: MoreColors.headerGradient,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: Row(
                children: [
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
                        name.isNotEmpty ? name[0].toUpperCase() : 'C',
                        style: const TextStyle(
                          color: MoreColors.primary,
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
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          society,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // ─── Menu items (glass‑morphic, fade‑in) ──────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: AnimatedOpacity(
                opacity: 1.0, // we can add a delayed fade if needed, but it's simpler
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionLabel('Communication'),
                    _buildMenuItem(Icons.campaign, 'Notices', '/notices',
                        MoreColors.info),
                    _buildMenuItem(
                        Icons.poll, 'Polls & Surveys', '/polls', MoreColors.secondary),
                    _buildMenuItem(
                        Icons.event, 'Meetings', '/meetings', MoreColors.accent),
                    const SizedBox(height: 16),
                    _buildSectionLabel('Documents & Facilities'),
                    _buildMenuItem(Icons.folder_open, 'Documents', '/documents',
                        MoreColors.warning),
                    _buildMenuItem(Icons.meeting_room, 'Facilities',
                        '/facilities', MoreColors.success),
                    const SizedBox(height: 16),
                    _buildSectionLabel('Security & Access'),
                    _buildMenuItem(Icons.group, 'Visitors', '/visitor-overview',
                        MoreColors.info),
                    _buildMenuItem(Icons.local_parking, 'Parking',
                        '/parking-management', MoreColors.secondary),
                    const SizedBox(height: 16),
                    _buildSectionLabel('Finance'),
                    _buildMenuItem(
                        Icons.storefront, 'Vendors', '/vendors', MoreColors.accent),
                    _buildMenuItem(Icons.account_balance, 'Accounting',
                        '/expenses', MoreColors.success),
                    _buildMenuItem(Icons.bar_chart, 'Reports',
                        '/dashboard-report', MoreColors.warning),
                    const SizedBox(height: 16),
                    _buildSectionLabel('Account'),
                    _buildMenuItem(Icons.person, 'Profile', '/profile',
                        MoreColors.info),
                    _buildMenuItem(Icons.settings, 'Settings', '/settings',
                        MoreColors.textSecondary),
                    const SizedBox(height: 8),
                    _buildLogoutItem(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: MoreColors.textHint,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildMenuItem(
      IconData icon, String title, String route, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: MoreColors.textPrimary,
          ),
        ),
        trailing: const Icon(Icons.chevron_right,
            color: MoreColors.textHint, size: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        tileColor: MoreColors.surface,
        onTap: () => Get.toNamed(route),
      ),
    );
  }

  Widget _buildLogoutItem() {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: MoreColors.error.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.logout, color: MoreColors.error, size: 22),
        ),
        title: const Text(
          'Logout',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: MoreColors.error,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        tileColor: MoreColors.surface,
        onTap: () {
          Get.dialog(
            AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('Logout'),
              content: const Text('Are you sure you want to logout?'),
              actions: [
                TextButton(
                  onPressed: () => Get.back(),
                  child: const Text('Cancel', style: TextStyle(color: MoreColors.textSecondary)),
                ),
                ElevatedButton(
                  onPressed: () {
                    GetStorage().erase();
                    Get.offAllNamed('/login');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MoreColors.error,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text('Logout'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}













