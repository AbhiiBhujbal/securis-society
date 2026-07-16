import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('More', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMenuItem(
            icon: Icons.inventory_2,
            title: 'Package Logging',
            subtitle: 'Log incoming packages',
            onTap: () => Get.toNamed('/packages'),
            color: AppColors.warning,
          ),
          _buildMenuItem(
            icon: Icons.emergency,
            title: 'Emergency',
            subtitle: 'SOS and emergency alerts',
            onTap: () => Get.toNamed('/emergency'),
            color: AppColors.error,
          ),
          _buildMenuItem(
            icon: Icons.schedule,
            title: 'My Shifts',
            subtitle: 'View your duty schedule',
            onTap: () => Get.toNamed('/shifts'),
            color: AppColors.info,
          ),
          _buildMenuItem(
            icon: Icons.directions_car,
            title: 'Vehicle Log',
            subtitle: 'Vehicle entry/exit records',
            onTap: () => Get.toNamed('/parking'),
            color: AppColors.secondary,
          ),
          _buildMenuItem(
            icon: Icons.person,
            title: 'Profile',
            subtitle: 'View and edit profile',
            onTap: () => Get.toNamed('/profile'),
            color: AppColors.accent,
          ),
          const SizedBox(height: 20),
          _buildLogoutButton(),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
      ),
      child: ListTile(
        leading: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.textHint),
        onTap: onTap,
      ),
    );
  }

  Widget _buildLogoutButton() {
    final storage = GetStorage(); // Moved inside function

    return Container(
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: AppColors.error.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.logout, color: AppColors.error, size: 24),
        ),
        title: const Text(
          'Logout',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.error),
        ),
        subtitle: const Text(
          'Sign out from your account',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.error),
        onTap: () async {
          final confirm = await Get.dialog<bool>(
            AlertDialog(
              title: const Text('Logout'),
              content: const Text('Are you sure you want to logout?'),
              actions: [
                TextButton(
                  onPressed: () => Get.back(result: false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Get.back(result: true),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                  child: const Text('Logout'),
                ),
              ],
            ),
          );
          if (confirm == true) {
            await storage.erase();
            Get.offAllNamed('/login');
          }
        },
      ),
    );
  }
}