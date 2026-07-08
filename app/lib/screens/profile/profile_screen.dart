import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/loading_widget.dart';
import 'family_screen.dart';
import 'vehicles_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _storage = GetStorage();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  bool isLoading = true;
  bool isSaving = false;
  bool isEditing = false;
  Map<String, dynamic> profileData = {};

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> _fetchProfile() async {

    setState(() => isLoading = true);


    final response = await ApiClient.get('auth/profile');



    if (response['success'] == true && response['data'] != null) {

      final userData = response['data']['user'] as Map<String, dynamic>?;

      if (userData != null) {
        profileData = Map<String, dynamic>.from(userData);

        nameController.text = userData['name'] ?? '';
        emailController.text = userData['email'] ?? '';
        phoneController.text = userData['phone'] ?? '';
      }
    } else {
      // Fallback – storage

      nameController.text = ApiClient.userName;
      phoneController.text = _storage.read(AppConstants.keyUserPhone) ?? '';
    }

    setState(() => isLoading = false);

  }

  // Future<void> _fetchProfile() async {
  //   setState(() => isLoading = true);
  //
  //   print('debug: Fetching profile from auth/profile');
  //   final response = await ApiClient.get('auth/profile');  // ✅ FIXED endpoint
  //
  //   print('debug: Profile response = $response');
  //
  //   if (response['success'] == true && response['data'] != null) {
  //     profileData = Map<String, dynamic>.from(response['data']);
  //     nameController.text = profileData['name'] ?? '';
  //     emailController.text = profileData['email'] ?? '';
  //     phoneController.text = profileData['phone'] ?? '';
  //     print('debug');
  //   } else {
  //     // Fallback – storage
  //     print('debug');
  //     nameController.text = ApiClient.userName;
  //     phoneController.text = _storage.read(AppConstants.keyUserPhone) ?? '';
  //   }
  //
  //   setState(() => isLoading = false);
  // }

  Future<void> _saveProfile() async {
    setState(() => isSaving = true);
    print('debug');

    final response = await ApiClient.put('auth/profile', body: {
      'name': nameController.text.trim(),
      'email': emailController.text.trim(),
      'phone': phoneController.text.trim(),
    });

    print('debug');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Profile updated successfully');
      // ✅ Storage भी update करें
      _storage.write(AppConstants.keyUserName, nameController.text.trim());
      _storage.write(AppConstants.keyUserPhone, phoneController.text.trim());
      setState(() => isEditing = false);
      print('debug');
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to update profile');
      print('debug');
    }

    setState(() => isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Profile',
        showBack: true,
        actions: [
          if (!isLoading)
            IconButton(
              icon: Icon(isEditing ? Icons.close : Icons.edit),
                onPressed: () {
                  setState(() {
                    if (!isEditing) {
                      // Entering edit mode
                      nameController.text = profileData['name'] ?? '';
                      emailController.text = profileData['email'] ?? '';
                      phoneController.text = profileData['phone'] ?? '';
                    } else {
                      // Cancel edit
                      nameController.text = profileData['name'] ?? '';
                      emailController.text = profileData['email'] ?? '';
                      phoneController.text = profileData['phone'] ?? '';
                    }

                    isEditing = !isEditing;
                  });
                }
            ),
        ],
      ),
      body: isLoading
          ? const LoadingWidget(message: 'Loading profile...')
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildAvatarSection(),
            const SizedBox(height: 24),
            _buildProfileForm(),
            if (isEditing) ...[
              const SizedBox(height: 20),
              CustomButton(
                text: 'Save Changes',
                onPressed: _saveProfile,
                isLoading: isSaving,
                icon: Icons.check,
              ),
            ],
            if (!isEditing) ...[
              const SizedBox(height: 24),
              _buildMenuSection(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarSection() {
    final name = nameController.text.isNotEmpty
        ? nameController.text
        : ApiClient.userName;
    final initials = name.isNotEmpty
        ? name
        .split(' ')
        .take(2)
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
        .join()
        : 'U';

    return Column(
      children: [
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2),
          ),
          child: Center(
            child: Text(
              initials,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          name,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${ApiClient.towerName} - ${ApiClient.flatNumber}',
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileForm() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            CustomTextField(
              label: 'Full Name',
              controller: nameController,
              readOnly: !isEditing,
              prefixIcon:
              const Icon(Icons.person_outline, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: 'Email',
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              readOnly: !isEditing,
              prefixIcon:
              const Icon(Icons.email_outlined, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            // ✅ Phone field – now editable when in edit mode
            CustomTextField(
              label: 'Phone',
              controller: phoneController,
              keyboardType: TextInputType.phone,
              readOnly: !isEditing,
              prefixIcon:
              const Icon(Icons.phone_outlined, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuSection() {
    return Column(
      children: [
        _buildMenuItem(
          icon: Icons.family_restroom,
          title: 'Family Members',
          subtitle: 'Manage your family members',
          onTap: () => Get.to(() => FamilyScreen()),
        ),
        _buildMenuItem(
          icon: Icons.directions_car_outlined,
          title: 'Vehicles',
          subtitle: 'Manage your vehicles',
          onTap: () => Get.to(() => VehiclesScreen()),
        ),
        _buildMenuItem(
          icon: Icons.settings_outlined,
          title: 'Settings',
          subtitle: 'App settings and preferences',
          onTap: () => Get.to(() => const SettingsScreen()),
        ),
      ],
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withOpacity(0.5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        onTap: onTap,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}