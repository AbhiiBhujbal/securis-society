import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = GetStorage();
    final name = storage.read(AppConstants.keyUserName) ?? 'Committee Member';
    final society = storage.read(AppConstants.keySocietyName) ?? 'Society';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 16,
                left: 20,
                right: 20,
                bottom: 24,
              ),
              decoration: const BoxDecoration(
                gradient: AppColors.headerGradient,
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.accent,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'C',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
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
                            color: Colors.white.withOpacity(0.7),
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
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionLabel('Communication'),
                  _buildMenuItem(Icons.campaign, 'Notices', '/notices',
                      AppColors.info),
                  _buildMenuItem(
                      Icons.poll, 'Polls & Surveys', '/polls', AppColors.secondary),
                  _buildMenuItem(
                      Icons.event, 'Meetings', '/meetings', AppColors.accent),
                  const SizedBox(height: 16),
                  _buildSectionLabel('Documents & Facilities'),
                  _buildMenuItem(Icons.folder_open, 'Documents', '/documents',
                      AppColors.warning),
                  _buildMenuItem(Icons.meeting_room, 'Facilities',
                      '/facilities', AppColors.success),
                  const SizedBox(height: 16),
                  _buildSectionLabel('Security & Access'),
                  _buildMenuItem(Icons.group, 'Visitors', '/visitor-overview',
                      AppColors.info),
                  _buildMenuItem(Icons.local_parking, 'Parking',
                      '/parking-management', AppColors.secondary),
                  const SizedBox(height: 16),
                  _buildSectionLabel('Finance'),
                  _buildMenuItem(
                      Icons.storefront, 'Vendors', '/vendors', AppColors.accent),
                  _buildMenuItem(Icons.account_balance, 'Accounting',
                      '/expenses', AppColors.success),
                  _buildMenuItem(Icons.bar_chart, 'Reports',
                      '/dashboard-report', AppColors.warning),
                  const SizedBox(height: 16),
                  _buildSectionLabel('Account'),
                  _buildMenuItem(Icons.person, 'Profile', '/profile',
                      AppColors.info),
                  _buildMenuItem(Icons.settings, 'Settings', '/settings',
                      AppColors.textSecondary),
                  const SizedBox(height: 8),
                  _buildLogoutItem(),
                  const SizedBox(height: 30),
                ],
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
          color: AppColors.textHint,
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
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        trailing: const Icon(Icons.chevron_right,
            color: AppColors.textHint, size: 20),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        tileColor: AppColors.surface,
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
            color: AppColors.error.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.logout, color: AppColors.error, size: 22),
        ),
        title: const Text(
          'Logout',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.error,
          ),
        ),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        tileColor: AppColors.surface,
        onTap: () {
          Get.dialog(
            AlertDialog(
              title: const Text('Logout'),
              content: const Text('Are you sure you want to logout?'),
              actions: [
                TextButton(
                    onPressed: () => Get.back(), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    GetStorage().erase();
                    Get.offAllNamed('/login');
                  },
                  style:
                      ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                  child: const Text('Logout',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
