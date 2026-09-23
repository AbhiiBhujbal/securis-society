import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/setting_controller.dart';
import '../../utils/colors.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final SettingsController settingsController = Get.find<SettingsController>();
    final AuthController authController = Get.find<AuthController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.headerGradient, // Purple → Pink
          ),
        ),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('Account'),
          _buildCard(
            children: [
              ListTile(
                leading: Icon(Icons.person_outline, color: AppColors.primary),
                title: const Text('Profile'),
                trailing: Icon(Icons.chevron_right, color: AppColors.textHint, size: 20),
                onTap: () => Get.toNamed('/profile'),
              ),
              Divider(height: 1, indent: 60, color: AppColors.divider),
              ListTile(
                leading: Icon(Icons.lock_outline, color: AppColors.secondary),
                title: const Text('Change Password'),
                trailing: Icon(Icons.chevron_right, color: AppColors.textHint, size: 20),
                onTap: () => Get.snackbar(
                  'Coming Soon',
                  'Change Password is under development',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: AppColors.info,
                  colorText: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('Preferences'),
          _buildCard(
            children: [
              Obx(
                    () => SwitchListTile(
                  secondary: Icon(Icons.dark_mode, color: AppColors.primary),
                  title: const Text('Dark Mode'),
                  value: settingsController.isDarkMode.value,
                  onChanged: (_) => settingsController.toggleTheme(),
                  activeColor: AppColors.primary,
                  activeTrackColor: AppColors.primary.withOpacity(0.3),
                  inactiveThumbColor: AppColors.textHint,
                ),
              ),
              Divider(height: 1, indent: 60, color: AppColors.divider),
              ListTile(
                leading: Icon(Icons.language, color: AppColors.accent),
                title: const Text('Language'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('English', style: TextStyle(color: AppColors.textSecondary)),
                    Icon(Icons.chevron_right, color: AppColors.textHint, size: 20),
                  ],
                ),
                onTap: () => Get.snackbar(
                  'Coming Soon',
                  'Language settings is under development',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: AppColors.info,
                  colorText: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('App'),
          _buildCard(
            children: [
              ListTile(
                leading: Icon(Icons.info_outline, color: AppColors.info),
                title: const Text('About'),
                trailing: Icon(Icons.chevron_right, color: AppColors.textHint, size: 20),
                onTap: () {
                  Get.defaultDialog(
                    title: 'About App',
                    middleText: 'Securis Committee App\nVersion 1.0.0\n\nDeveloped with Flutter ❤️',
                    textConfirm: 'OK',
                    confirmTextColor: Colors.white,
                    buttonColor: AppColors.primary,
                    onConfirm: () => Get.back(),
                  );
                },
              ),
              Divider(height: 1, indent: 60, color: AppColors.divider),
              ListTile(
                leading: Icon(Icons.privacy_tip_outlined, color: AppColors.secondary),
                title: const Text('Privacy Policy'),
                trailing: Icon(Icons.chevron_right, color: AppColors.textHint, size: 20),
                onTap: () => Get.snackbar(
                  'Privacy',
                  'Privacy policy page coming soon',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: AppColors.info,
                  colorText: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 40),
          // ─── LOGOUT BUTTON – Purple‑Pink Gradient ────────────────
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Get.defaultDialog(
                  title: 'Logout',
                  middleText: 'Are you sure you want to logout?',
                  textConfirm: 'Yes, Logout',
                  textCancel: 'Cancel',
                  confirmTextColor: Colors.white,
                  buttonColor: AppColors.primary,
                  onConfirm: () {
                    authController.logout();
                    Get.offAllNamed('/login');
                  },
                  onCancel: () => Get.back(),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 0,
              ),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.secondary],
                  ),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: const Text(
                    'LOGOUT',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppColors.primary, // Purple header
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildCard({required List<Widget> children}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: AppColors.surface,
      shadowColor: AppColors.textHint.withOpacity(0.08),
      child: Column(children: children),
    );
  }
}








