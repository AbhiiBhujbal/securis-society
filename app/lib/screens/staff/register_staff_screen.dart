
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/staff_controller.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

// ✅ Import the staff list screen for navigation
import 'staff_list_screen.dart';

class RegisterStaffScreen extends StatefulWidget {
  const RegisterStaffScreen({super.key});

  @override
  State<RegisterStaffScreen> createState() => _RegisterStaffScreenState();
}

class _RegisterStaffScreenState extends State<RegisterStaffScreen> {
  // -------------------- Controllers --------------------
  final controller = Get.find<StaffController>();
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final idProofNumberController = TextEditingController();
  final experienceController = TextEditingController();
  final monthlyCostController = TextEditingController();
  final scheduleController = TextEditingController();
  final categoriesController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  // -------------------- State Variables --------------------
  String selectedStaffType = 'maid';
  String? selectedIdProofType;
  File? selectedPhoto;
  File? selectedIdProofImage;
  File? policeVerDoc;
  File? characterCert;

  final List<String> idProofTypes = [
    'aadhaar',
    'pan_card',
    'voter_id',
    'driving_license',
    'passport',
    'other',
  ];

  @override
  void dispose() {
    // Clean up controllers to prevent memory leaks
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    idProofNumberController.dispose();
    experienceController.dispose();
    monthlyCostController.dispose();
    scheduleController.dispose();
    categoriesController.dispose();
    super.dispose();
  }

  // ==================== Image Picker Methods ====================

  /// Opens camera to take a profile photo.
  Future<void> _pickPhoto() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 80,
    );
    if (image != null) {
      setState(() {
        selectedPhoto = File(image.path);
      });
    }
  }

  /// Opens gallery to choose a profile photo.
  Future<void> _pickPhotoFromGallery() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 80,
    );
    if (image != null) {
      setState(() {
        selectedPhoto = File(image.path);
      });
    }
  }

  /// Takes a photo for ID proof.
  Future<void> _pickIdProofImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );
    if (image != null) {
      setState(() {
        selectedIdProofImage = File(image.path);
      });
    }
  }

  /// Picks an ID proof image from gallery.
  Future<void> _pickIdProofFromGallery() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );
    if (image != null) {
      setState(() {
        selectedIdProofImage = File(image.path);
      });
    }
  }

  // ==================== Submit ====================

  /// Validates and submits the staff registration form.
  Future<void> _submit() async {
    debugPrint('========== STAFF REGISTRATION START ==========');

    if (!formKey.currentState!.validate()) {
      debugPrint('Form validation failed');
      return;
    }

    // Build the data map to send to the API
    final data = <String, String>{
      'name': nameController.text.trim(),
      'phone': phoneController.text.trim(),
      'staff_type': selectedStaffType,
      'address': addressController.text.trim(),
    };

    if (selectedIdProofType != null) {
      data['id_proof_type'] = selectedIdProofType!;
    }
    if (idProofNumberController.text.trim().isNotEmpty) {
      data['id_proof_number'] = idProofNumberController.text.trim();
    }
    if (experienceController.text.trim().isNotEmpty) {
      data['years_experience'] = experienceController.text.trim();
    }
    if (monthlyCostController.text.trim().isNotEmpty) {
      data['monthly_cost'] = monthlyCostController.text.trim();
    }
    if (scheduleController.text.trim().isNotEmpty) {
      data['available_schedule'] = scheduleController.text.trim();
    }
    if (categoriesController.text.trim().isNotEmpty) {
      data['service_categories'] = categoriesController.text.trim();
    }

    debugPrint('Request Data: $data');
    debugPrint('Photo: ${selectedPhoto?.path}');
    debugPrint('ID Proof: ${selectedIdProofImage?.path}');

    // Call the API via controller
    final success = await controller.registerStaff(
      data,
      photo: selectedPhoto,
      idProofImage: selectedIdProofImage,
    );

    debugPrint('API Success = $success');

    if (success && mounted) {
      debugPrint('Staff registered successfully');

      // Reset the form – clears all validation error messages
      formKey.currentState?.reset();

      // Clear all text controllers
      nameController.clear();
      phoneController.clear();
      addressController.clear();
      idProofNumberController.clear();
      experienceController.clear();
      monthlyCostController.clear();
      scheduleController.clear();
      categoriesController.clear();

      // Reset all selections and file picks
      setState(() {
        selectedPhoto = null;
        selectedIdProofImage = null;
        policeVerDoc = null;
        characterCert = null;
        selectedIdProofType = null;
        selectedStaffType = 'maid';
      });

      // Show success message
      AppHelpers.showSuccess('Staff registered successfully!');

      // ✅ NAVIGATION FIX: Go directly to StaffListScreen
      //    and remove all previous screens from the stack.
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        Get.offAll(() => StaffListScreen());
      }
    } else if (mounted) {
      AppHelpers.showError('Registration failed. Please try again.');
    }

    debugPrint('========== STAFF REGISTRATION END ==========');
  }

  // ==================== UI Builders ====================

  /// Builds the profile photo picker widget.
  Widget _buildPhotoPicker() {
    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: () => _showPhotoOptions(isProfile: true),
            child: CircleAvatar(
              radius: 50,
              backgroundColor: AppColors.primaryLight,
              backgroundImage: selectedPhoto != null ? FileImage(selectedPhoto!) : null,
              child: selectedPhoto == null
                  ? const Icon(Icons.camera_alt_outlined, size: 36, color: AppColors.primary)
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          const Text('Tap to add photo', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  /// Shows a bottom sheet with options to take/choose/remove photo.
  void _showPhotoOptions({required bool isProfile}) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppColors.primary),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(context);
                  if (isProfile) {
                    _pickPhoto();
                  } else {
                    _pickIdProofImage();
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: AppColors.primary),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  if (isProfile) {
                    _pickPhotoFromGallery();
                  } else {
                    _pickIdProofFromGallery();
                  }
                },
              ),
              if ((isProfile && selectedPhoto != null) ||
                  (!isProfile && selectedIdProofImage != null))
                ListTile(
                  leading: const Icon(Icons.delete, color: AppColors.error),
                  title: const Text('Remove'),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      if (isProfile) {
                        selectedPhoto = null;
                      } else {
                        selectedIdProofImage = null;
                      }
                    });
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  /// Builds the staff type dropdown.
  Widget _buildStaffTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Staff Type *',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: selectedStaffType, // ✅ Fixed deprecated 'value'
          decoration: InputDecoration(
            hintText: 'Select staff type',
            hintStyle: const TextStyle(color: AppColors.textHint),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
          items: AppConstants.staffTypes.map((type) {
            return DropdownMenuItem(
              value: type,
              child: Text(type[0].toUpperCase() + type.substring(1)),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() {
                selectedStaffType = value;
              });
            }
          },
        ),
      ],
    );
  }

  /// Builds the ID proof type dropdown.
  Widget _buildIdProofTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ID Proof Type',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: selectedIdProofType, // ✅ Fixed deprecated 'value'
          decoration: InputDecoration(
            hintText: 'Select ID proof type',
            hintStyle: const TextStyle(color: AppColors.textHint),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
          items: idProofTypes.map((type) {
            return DropdownMenuItem(
              value: type,
              child: Text(type.replaceAll('_', ' ').capitalizeFirst!),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              selectedIdProofType = value;
            });
          },
        ),
      ],
    );
  }

  /// Builds the ID proof image picker with preview.
  Widget _buildIdProofImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ID Proof Image',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _showPhotoOptions(isProfile: false),
          child: Container(
            width: double.infinity,
            height: selectedIdProofImage != null ? 180 : 100,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: selectedIdProofImage != null
                ? Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    selectedIdProofImage!,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedIdProofImage = null;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            )
                : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.add_photo_alternate_outlined, color: AppColors.textSecondary, size: 32),
                SizedBox(height: 4),
                Text(
                  'Tap to add ID proof image',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Builds a reusable document upload tile.
  Widget _buildDocUploadTile({
    required String label,
    required File? file,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(10),
          color: file != null
              ? AppColors.success.withAlpha((0.05 * 255).round()) // ✅ Fixed deprecated withOpacity
              : null,
        ),
        child: Row(
          children: [
            Icon(
              file != null ? Icons.check_circle : Icons.upload_file,
              color: file != null ? AppColors.success : AppColors.textHint,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                file != null ? '$label (uploaded)' : 'Upload $label',
                style: TextStyle(
                  fontSize: 14,
                  color: file != null ? AppColors.success : AppColors.textSecondary,
                ),
              ),
            ),
            if (file != null)
              GestureDetector(
                onTap: () {
                  setState(() {
                    if (label.contains('Police')) {
                      policeVerDoc = null;
                    }
                    if (label.contains('Character')) {
                      characterCert = null;
                    }
                  });
                },
                child: const Icon(Icons.close, size: 18, color: AppColors.textHint),
              ),
          ],
        ),
      ),
    );
  }

  // ==================== Main Build ====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Register Staff'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction, // Prevents showing errors on load
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPhotoPicker(),
              const SizedBox(height: 20),

              CustomTextField(
                label: 'Name *',
                hint: 'Enter staff name',
                controller: nameController,
                prefixIcon: const Icon(Icons.person_outline, color: AppColors.textHint),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter staff name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              CustomTextField(
                label: 'Phone *',
                hint: 'Enter phone number',
                controller: phoneController,
                keyboardType: TextInputType.phone,
                prefixIcon: const Icon(Icons.phone_outlined, color: AppColors.textHint),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter phone number';
                  }
                  if (value.trim().length < 10) {
                    return 'Enter a valid phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              _buildStaffTypeDropdown(),
              const SizedBox(height: 16),

              _buildIdProofTypeDropdown(),
              const SizedBox(height: 16),

              CustomTextField(
                label: 'ID Proof Number',
                hint: 'Enter ID proof number',
                controller: idProofNumberController,
                prefixIcon: const Icon(Icons.numbers, color: AppColors.textHint),
              ),
              const SizedBox(height: 16),

              _buildIdProofImagePicker(),
              const SizedBox(height: 16),

              CustomTextField(
                label: 'Address',
                hint: 'Enter address',
                controller: addressController,
                maxLines: 3,
                prefixIcon: const Icon(Icons.location_on_outlined, color: AppColors.textHint),
              ),
              const SizedBox(height: 16),

              const Divider(),
              const SizedBox(height: 8),
              const Text('Professional Details',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 12),

              CustomTextField(
                label: 'Years of Experience',
                hint: 'e.g. 5',
                controller: experienceController,
                keyboardType: TextInputType.number,
                prefixIcon: const Icon(Icons.work_history_outlined, color: AppColors.textHint),
              ),
              const SizedBox(height: 12),

              CustomTextField(
                label: 'Monthly Cost (INR)',
                hint: 'e.g. 5000',
                controller: monthlyCostController,
                keyboardType: TextInputType.number,
                prefixIcon: const Icon(Icons.currency_rupee, color: AppColors.textHint),
              ),
              const SizedBox(height: 12),

              CustomTextField(
                label: 'Available Schedule',
                hint: 'e.g. Mon-Sat, 8AM-6PM',
                controller: scheduleController,
                prefixIcon: const Icon(Icons.schedule_outlined, color: AppColors.textHint),
              ),
              const SizedBox(height: 12),

              CustomTextField(
                label: 'Service Categories',
                hint: 'e.g. cleaning, cooking, laundry',
                controller: categoriesController,
                prefixIcon: const Icon(Icons.category_outlined, color: AppColors.textHint),
              ),
              const SizedBox(height: 16),

              const Text('Verification Documents',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              _buildDocUploadTile(
                label: 'Police Verification',
                file: policeVerDoc,
                onTap: () async {
                  final img = await _picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 1024,
                    imageQuality: 80,
                  );
                  if (img != null) {
                    setState(() {
                      policeVerDoc = File(img.path);
                    });
                  }
                },
              ),
              const SizedBox(height: 8),
              _buildDocUploadTile(
                label: 'Character Certificate',
                file: characterCert,
                onTap: () async {
                  final img = await _picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 1024,
                    imageQuality: 80,
                  );
                  if (img != null) {
                    setState(() {
                      characterCert = File(img.path);
                    });
                  }
                },
              ),
              const SizedBox(height: 24),

              Obx(
                    () => CustomButton(
                  text: 'Register Staff',
                  onPressed: _submit,
                  isLoading: controller.isSubmitting.value,
                  icon: Icons.person_add,
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}