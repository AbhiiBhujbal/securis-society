import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/setting_controller.dart';


class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final SettingsController settingsController = Get.find<SettingsController>();
    final AuthController authController = Get.find<AuthController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('Account'),
          _buildCard(
            children: [
              ListTile(
                leading: const Icon(Icons.person_outline, color: Colors.blue),
                title: const Text('Profile'),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () => Get.toNamed('/profile'),
              ),
              const Divider(height: 1, indent: 60),
              ListTile(
                leading: const Icon(Icons.lock_outline, color: Colors.orange),
                title: const Text('Change Password'),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () => Get.snackbar('Coming Soon', 'Change Password is under development'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('Preferences'),
          _buildCard(
            children: [
              Obx(
                    () => SwitchListTile(
                  secondary: const Icon(Icons.dark_mode, color: Colors.purple),
                  title: const Text('Dark Mode'),
                  value: settingsController.isDarkMode.value,
                  onChanged: (_) => settingsController.toggleTheme(),
                  activeThumbColor: Colors.blue,
                  activeTrackColor: Colors.blue.shade100,
                ),
              ),
              const Divider(height: 1, indent: 60),
              ListTile(
                leading: const Icon(Icons.language, color: Colors.green),
                title: const Text('Language'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text('English', style: TextStyle(color: Colors.grey)),
                    Icon(Icons.chevron_right, size: 20),
                  ],
                ),
                onTap: () => Get.snackbar('Coming Soon', 'Language settings is under development'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('App'),
          _buildCard(
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline, color: Colors.teal),
                title: const Text('About'),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () {
                  Get.defaultDialog(
                    title: 'About App',
                    middleText: 'Securis Committee App\nVersion 1.0.0\n\nDeveloped with Flutter ❤️',
                    textConfirm: 'OK',
                    confirmTextColor: Colors.white,
                    onConfirm: () => Get.back(),
                  );
                },
              ),
              const Divider(height: 1, indent: 60),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined, color: Colors.indigo),
                title: const Text('Privacy Policy'),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () => Get.snackbar('Privacy', 'Privacy policy page coming soon'),
              ),
            ],
          ),
          const SizedBox(height: 40),

          // ✅ COMPLETE FIX: Logout Button - TextStyle error resolved
          // Wrap with Theme to fix TextStyle interpolation issue
          Theme(
            data: Theme.of(context).copyWith(
              textTheme: Theme.of(context).textTheme.copyWith(
                labelLarge: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Get.defaultDialog(
                    title: 'Logout',
                    middleText: 'Are you sure you want to logout?',
                    textConfirm: 'Yes, Logout',
                    textCancel: 'Cancel',
                    confirmTextColor: Colors.white,
                    buttonColor: Colors.red,
                    onConfirm: () {
                      authController.logout();
                      Get.offAllNamed('/login');
                    },
                    onCancel: () => Get.back(),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: const Text('LOGOUT'),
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
          color: Colors.grey.shade600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildCard({required List<Widget> children}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Column(children: children),
    );
  }
}