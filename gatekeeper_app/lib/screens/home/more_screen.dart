
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../utils/helpers.dart';

// ========== Consistent color palette (sunset theme) ==========
class NewColors {
  static const Color primary = Color(0xFF2C3E7A);
  static const Color primaryDark = Color(0xFF1A235A);
  static const Color accent = Color(0xFFFF6B35);
  static const Color accent2 = Color(0xFF38B2AC);
  static const Color background = Color(0xFFF9FAFB);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1A202C);
  static const Color textSecondary = Color(0xFF4A5568);
  static const Color textHint = Color(0xFFA0AEC0);
  static const Color divider = Color(0xFFE2E8F0);
  static const Color error = Color(0xFFE53E3E);
  static const Color success = Color(0xFF38A169);
  static const Color info = Color(0xFF3182CE);
  static const Color warning = Color(0xFFD69E2E);
  static const Color shadow = Color(0x1A000000);
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMenuItem(
            icon: Icons.inventory_2,
            title: 'Package Logging',
            subtitle: 'Log incoming packages',
            onTap: () => Get.toNamed('/packages'),
            color: NewColors.warning,
          ),
          _buildMenuItem(
            icon: Icons.emergency,
            title: 'Emergency',
            subtitle: 'SOS and emergency alerts',
            onTap: () => Get.toNamed('/emergency'),
            color: NewColors.error,
          ),
          _buildMenuItem(
            icon: Icons.schedule,
            title: 'My Shifts',
            subtitle: 'View your duty schedule',
            onTap: () => Get.toNamed('/shifts'),
            color: NewColors.info,
          ),
          _buildMenuItem(
            icon: Icons.directions_car,
            title: 'Vehicle Log',
            subtitle: 'Vehicle entry/exit records',
            onTap: () => Get.toNamed('/parking'),
            color: NewColors.accent2,
          ),
          _buildMenuItem(
            icon: Icons.person,
            title: 'Profile',
            subtitle: 'View and edit profile',
            onTap: () => Get.toNamed('/profile'),
            color: NewColors.accent,
          ),
          const SizedBox(height: 20),
          _buildLogoutButton(),
        ],
      ),
    );
  }

  // ---------- APP BAR (gradient) ----------
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [NewColors.primary, NewColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      title: const Text(
        'More',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
    );
  }

  // ---------- MENU ITEM (glass‑morphism) ----------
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
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: NewColors.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: NewColors.textSecondary,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: NewColors.textHint,
        ),
        onTap: onTap,
      ),
    );
  }

  // ---------- LOGOUT BUTTON (elevated, with glass effect) ----------
  Widget _buildLogoutButton() {
    final storage = GetStorage();

    return Container(
      decoration: BoxDecoration(
        color: NewColors.error.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: NewColors.error.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: NewColors.error.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.logout, color: NewColors.error, size: 24),
        ),
        title: const Text(
          'Logout',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: NewColors.error,
          ),
        ),
        subtitle: const Text(
          'Sign out from your account',
          style: TextStyle(fontSize: 12, color: NewColors.textSecondary),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: NewColors.error,
        ),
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: NewColors.error,
                    foregroundColor: Colors.white,
                  ),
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










