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
    final guardName = storage.read(AppConstants.keyUserName) ?? 'Guard';
    final society = storage.read(AppConstants.keySocietyName) ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: AppColors.headerGradient),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.accent.withOpacity(0.2),
                          child: Text(
                            guardName.isNotEmpty ? guardName[0].toUpperCase() : 'G',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                guardName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                society,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader('Gate Operations'),
                  _MenuItem(
                    icon: Icons.badge,
                    title: 'Staff Management',
                    subtitle: 'Check in/out domestic staff',
                    onTap: () => Get.toNamed('/staff-entry'),
                  ),
                  _MenuItem(
                    icon: Icons.inventory_2,
                    title: 'Package Logging',
                    subtitle: 'Log and track deliveries',
                    onTap: () => Get.toNamed('/log-package'),
                  ),
                  _MenuItem(
                    icon: Icons.directions_car,
                    title: 'Parking & Vehicles',
                    subtitle: 'Vehicle entry/exit log',
                    onTap: () => Get.toNamed('/vehicle-log'),
                  ),
                  const SizedBox(height: 20),
                  const _SectionHeader('Safety'),
                  _MenuItem(
                    icon: Icons.emergency,
                    iconColor: AppColors.error,
                    title: 'Emergency',
                    subtitle: 'SOS and emergency contacts',
                    onTap: () => Get.toNamed('/emergency'),
                  ),
                  const SizedBox(height: 20),
                  const _SectionHeader('Shift & Reports'),
                  _MenuItem(
                    icon: Icons.schedule,
                    title: 'My Shifts',
                    subtitle: 'View and manage shifts',
                    onTap: () => Get.toNamed('/my-shifts'),
                  ),
                  _MenuItem(
                    icon: Icons.handshake,
                    title: 'Handover',
                    subtitle: 'Shift handover notes',
                    onTap: () => Get.toNamed('/handover'),
                  ),
                  _MenuItem(
                    icon: Icons.fact_check,
                    title: 'Staff Attendance',
                    subtitle: 'Daily attendance records',
                    onTap: () => Get.toNamed('/staff-attendance'),
                  ),
                  _MenuItem(
                    icon: Icons.bar_chart,
                    title: 'Daily Report',
                    subtitle: 'Summary and statistics',
                    onTap: () => Get.toNamed('/daily-report'),
                  ),
                  _MenuItem(
                    icon: Icons.insights,
                    title: 'Visitor Analytics',
                    subtitle: 'Trends and charts',
                    onTap: () => Get.toNamed('/visitor-analytics'),
                  ),
                  const SizedBox(height: 20),
                  const _SectionHeader('Account'),
                  _MenuItem(
                    icon: Icons.person,
                    title: 'Profile',
                    subtitle: 'Your profile details',
                    onTap: () => Get.toNamed('/profile'),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Get.dialog(
                          AlertDialog(
                            title: const Text('Logout'),
                            content: const Text('Are you sure you want to logout?'),
                            actions: [
                              TextButton(
                                onPressed: () => Get.back(),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () {
                                  GetStorage().erase();
                                  Get.offAllNamed('/login');
                                },
                                child: const Text('Logout', style: TextStyle(color: AppColors.error)),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.logout, color: AppColors.error),
                      label: const Text('Logout', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? AppColors.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 0,
      color: AppColors.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textHint, size: 20),
        onTap: onTap,
      ),
    );
  }
}
