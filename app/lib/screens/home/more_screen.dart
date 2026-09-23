import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ---- Curved Header ----
          ClipPath(
            clipper: _CurvedHeaderClipper(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A237E),
                    Color(0xFF0D47A1),
                    Color(0xFF1976D2),
                    Color(0xFF42A5F5),
                  ],
                  stops: [0.0, 0.3, 0.6, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        SizedBox(width: 4),
                        Text(
                          'More',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '📱 Explore all features',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---- Main Content ----
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildProfileCard(),
                const SizedBox(height: 20),
                _buildMenuSection('👤 Account', [
                  _MenuItem(
                    icon: Icons.person_outline,
                    label: 'My Profile',
                    onTap: () => Get.toNamed('/profile'),
                  ),
                  _MenuItem(
                    icon: Icons.family_restroom,
                    label: 'Family Members',
                    onTap: () => Get.toNamed('/family'),
                  ),
                  _MenuItem(
                    icon: Icons.directions_car_outlined,
                    label: 'My Vehicles',
                    onTap: () => Get.toNamed('/vehicles'),
                  ),
                ]),
                const SizedBox(height: 16),
                _buildMenuSection('🏛️ Society', [
                  _MenuItem(
                    icon: Icons.campaign_outlined,
                    label: 'Notices & Polls',
                    onTap: () => Get.toNamed('/notices'),
                  ),
                  _MenuItem(
                    icon: Icons.fitness_center_outlined,
                    label: 'Facilities',
                    onTap: () => Get.toNamed('/facilities'),
                  ),
                  _MenuItem(
                    icon: Icons.report_problem_outlined,
                    label: 'Complaints',
                    onTap: () => Get.toNamed('/complaints'),
                  ),
                  _MenuItem(
                    icon: Icons.event_outlined,
                    label: 'Events & Calendar',
                    onTap: () => Get.toNamed('/events'),
                  ),
                  _MenuItem(
                    icon: Icons.groups_outlined,
                    label: 'Committee & Documents',
                    onTap: () => Get.toNamed('/committee'),
                  ),
                ]),
                const SizedBox(height: 16),
                _buildMenuSection('💬 Community', [
                  _MenuItem(
                    icon: Icons.chat_outlined,
                    label: 'Community Chat',
                    onTap: () => Get.toNamed('/chat'),
                  ),
                  _MenuItem(
                    icon: Icons.store_outlined,
                    label: 'Marketplace',
                    onTap: () => Get.toNamed('/classifieds'),
                  ),
                  _MenuItem(
                    icon: Icons.home_repair_service_outlined,
                    label: 'Service Providers',
                    onTap: () => Get.toNamed('/services'),
                  ),
                  _MenuItem(
                    icon: Icons.directions_car_outlined,
                    label: 'Carpool',
                    onTap: () => Get.toNamed('/carpool'),
                  ),
                ]),
                const SizedBox(height: 16),
                _buildMenuSection('🛠️ Services', [
                  _MenuItem(
                    icon: Icons.cleaning_services_outlined,
                    label: 'Domestic Staff',
                    onTap: () => Get.toNamed('/staff'),
                  ),
                  _MenuItem(
                    icon: Icons.local_parking_outlined,
                    label: 'Parking',
                    onTap: () => Get.toNamed('/parking'),
                  ),
                  _MenuItem(
                    icon: Icons.inventory_2_outlined,
                    label: 'Packages & Couriers',
                    onTap: () => Get.toNamed('/packages'),
                  ),
                  _MenuItem(
                    icon: Icons.pets_outlined,
                    label: 'Pets',
                    onTap: () => Get.toNamed('/pets'),
                  ),
                  _MenuItem(
                    icon: Icons.swap_horiz_outlined,
                    label: 'Move In/Out',
                    onTap: () => Get.toNamed('/move'),
                  ),
                ]),
                const SizedBox(height: 16),
                if (ApiClient.isPrimary && !ApiClient.isTenant)
                  _buildMenuSection('⚙️ Administration', [
                    _MenuItem(
                      icon: Icons.lock_outlined,
                      label: 'Lock Management',
                      onTap: () => Get.toNamed('/lock-management'),
                    ),
                    _MenuItem(
                      icon: Icons.link_outlined,
                      label: 'Link Facility Locks',
                      onTap: () => Get.toNamed('/link-lock'),
                    ),
                    _MenuItem(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Accounting',
                      onTap: () => Get.toNamed('/expenses'),
                    ),
                    _MenuItem(
                      icon: Icons.menu_book_outlined,
                      label: 'Ledger',
                      onTap: () => Get.toNamed('/ledger'),
                    ),
                    _MenuItem(
                      icon: Icons.precision_manufacturing_outlined,
                      label: 'Assets & AMC',
                      onTap: () => Get.toNamed('/assets'),
                    ),
                    _MenuItem(
                      icon: Icons.description_outlined,
                      label: 'Tenant Management',
                      onTap: () => Get.toNamed('/tenant'),
                    ),
                  ]),
                if (ApiClient.isPrimary) const SizedBox(height: 16),
                if (ApiClient.isGuard || ApiClient.isPrimary)
                  _buildMenuSection('🔐 Access Control', [
                    _MenuItem(
                      icon: Icons.edit_note_outlined,
                      label: 'Log Manual Access',
                      onTap: () => Get.toNamed('/manual-log'),
                    ),
                  ]),
                if (ApiClient.isGuard || ApiClient.isPrimary) const SizedBox(height: 16),
                _buildMenuSection('🆘 Safety', [
                  _MenuItem(
                    icon: Icons.emergency_outlined,
                    label: 'Emergency & SOS',
                    onTap: () => Get.toNamed('/emergency'),
                  ),
                ]),
                const SizedBox(height: 16),
                _buildMenuSection('⚙️ App', [
                  _MenuItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: () => Get.toNamed('/settings'),
                  ),
                ]),
                const SizedBox(height: 24),
                _buildLogoutButton(),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    '${AppConstants.appName} v${AppConstants.appVersion}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Profile Card (modernised) ----
  Widget _buildProfileCard() {
    final storage = GetStorage();
    final userName = ApiClient.userName;
    final userPhone = storage.read(AppConstants.keyUserPhone) ?? '';
    final avatar = storage.read(AppConstants.keyUserAvatar) ?? '';
    final towerName = ApiClient.towerName;
    final flatNumber = ApiClient.flatNumber;
    final isGuard = ApiClient.isGuard;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.primary, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.primaryLight,
            backgroundImage:
            avatar.isNotEmpty ? NetworkImage(avatar) : null,
            child: avatar.isEmpty
                ? Text(
              userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDark,
              ),
            )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (userPhone.isNotEmpty)
                  Text(
                    userPhone,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  isGuard
                      ? 'Security Guard'
                      : '$towerName - $flatNumber',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (ApiClient.isTenant) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Text(
                      'Tenant${ApiClient.leaseEnd != null ? ' - until ${ApiClient.leaseEnd}' : ''}',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.orange.shade800),
                    ),
                  ),
                ],
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Get.toNamed('/profile'),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.edit_outlined,
                color: AppColors.primary,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Menu Section with left border and emoji title ----
  Widget _buildMenuSection(String title, List<_MenuItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border(
              left: BorderSide(color: AppColors.primary, width: 6),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: List.generate(items.length, (index) {
              final item = items[index];
              return Column(
                children: [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        item.icon,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    title: Text(
                      item.label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.textHint,
                    ),
                    onTap: item.onTap,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 2,
                    ),
                  ),
                  if (index < items.length - 1)
                    const Padding(
                      padding: EdgeInsets.only(left: 64),
                      child: Divider(height: 1, color: AppColors.divider),
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  // ---- Logout Button (red accent) ----
  Widget _buildLogoutButton() {
    return GestureDetector(
      onTap: () => _showLogoutDialog(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.error.withOpacity(0.2)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout, color: AppColors.error, size: 20),
            SizedBox(width: 8),
            Text(
              'Logout',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Logout',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        content: const Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              ApiClient.clearAll();
              Get.offAllNamed('/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

// ---- Curved Header Clipper ----
class _CurvedHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 30);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height + 10,
      size.width * 0.5,
      size.height - 15,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 20,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}












