import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../../api/api_client.dart';
import '../../api/api_config.dart';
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
  File? _profileImage;
  String? avatarUrl;
  final ImagePicker _picker = ImagePicker();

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
        avatarUrl = userData['avatar'];
      }
    } else {
      // Fallback – storage
      nameController.text = ApiClient.userName;
      phoneController.text = _storage.read(AppConstants.keyUserPhone) ?? '';
    }
    setState(() => isLoading = false);
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null) {
      setState(() {
        _profileImage = File(image.path);
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() => isSaving = true);
    final response = await ApiClient.uploadFiles(
      'auth/profile',
      fields: {
        'name': nameController.text.trim(),
        'email': emailController.text.trim(),
        'phone': phoneController.text.trim(),
      },
      files: _profileImage != null
          ? {
        'avatar': _profileImage!,
      }
          : null,
    );

    if (response['success'] == true) {
      AppHelpers.showSuccess("Profile updated");

      _storage.write(
        AppConstants.keyUserName,
        nameController.text.trim(),
      );

      _storage.write(
        AppConstants.keyUserPhone,
        phoneController.text.trim(),
      );

      await _fetchProfile();

      setState(() {
        isEditing = false;
        isSaving = false;
      });
    } else {
      setState(() => isSaving = false);

      AppHelpers.showError(
        response['message'] ?? "Update failed",
      );
    }
  }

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
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Get.back(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Profile',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    if (!isLoading)
                      IconButton(
                        icon: Icon(
                          isEditing ? Icons.close : Icons.edit,
                          color: Colors.white,
                        ),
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
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ---- Main Content ----
          Expanded(
            child: isLoading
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
                      text: '✅ Save Changes',
                      onPressed: _saveProfile,
                      isLoading: isSaving,
                      icon: Icons.check,
                      color: const Color(0xFFFF8F00),
                    ),
                  ],
                  if (!isEditing) ...[
                    const SizedBox(height: 24),
                    _buildMenuSection(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Avatar Section (with edit icon on tap) ----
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
      child: Column(
        children: [
          GestureDetector(
            onTap: isEditing ? _pickImage : null,
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 45,
                  backgroundColor: AppColors.primaryLight,
                  backgroundImage: _profileImage != null
                      ? FileImage(_profileImage!)
                      : (avatarUrl != null && avatarUrl!.isNotEmpty)
                      ? NetworkImage(
                    "${ApiConfig.imageBaseUrl}$avatarUrl",
                  )
                      : null,
                  child: (_profileImage == null &&
                      (avatarUrl == null || avatarUrl!.isEmpty))
                      ? Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  )
                      : null,
                ),
                if (isEditing)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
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
      ),
    );
  }

  // ---- Profile Form Card (with left border) ----
  Widget _buildProfileForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.info, width: 6),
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
        children: [
          CustomTextField(
            label: '👤 Full Name',
            controller: nameController,
            readOnly: !isEditing,
            prefixIcon:
            const Icon(Icons.person_outline, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          CustomTextField(
            label: '📧 Email',
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            readOnly: !isEditing,
            prefixIcon:
            const Icon(Icons.email_outlined, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          CustomTextField(
            label: '📞 Phone',
            controller: phoneController,
            keyboardType: TextInputType.phone,
            readOnly: !isEditing,
            prefixIcon:
            const Icon(Icons.phone_outlined, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---- Menu Section (with left border) ----
  Widget _buildMenuSection() {
    return Column(
      children: [
        _buildMenuItem(
          icon: Icons.family_restroom,
          title: '👨‍👩‍👧‍👦 Family Members',
          subtitle: 'Manage your family members',
          onTap: () => Get.to(() => FamilyScreen()),
        ),
        _buildMenuItem(
          icon: Icons.directions_car_outlined,
          title: '🚗 Vehicles',
          subtitle: 'Manage your vehicles',
          onTap: () => Get.to(() => VehiclesScreen()),
        ),
        _buildMenuItem(
          icon: Icons.settings_outlined,
          title: '⚙️ Settings',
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
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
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
















