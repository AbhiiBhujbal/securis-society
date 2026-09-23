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

class RegisterStaffScreen extends StatefulWidget {
  const RegisterStaffScreen({super.key});

  @override
  State<RegisterStaffScreen> createState() => _RegisterStaffScreenState();
}

class _RegisterStaffScreenState extends State<RegisterStaffScreen> {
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

  Future<void> _submit() async {
    debugPrint('========== STAFF REGISTRATION START ==========');

    if (!formKey.currentState!.validate()) {
      debugPrint('Form validation failed');
      return;
    }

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

    final success = await controller.registerStaff(
      data,
      photo: selectedPhoto,
      idProofImage: selectedIdProofImage,
    );

    if (success && mounted) {
      formKey.currentState?.reset();
      nameController.clear();
      phoneController.clear();
      addressController.clear();
      idProofNumberController.clear();
      experienceController.clear();
      monthlyCostController.clear();
      scheduleController.clear();
      categoriesController.clear();

      setState(() {
        selectedPhoto = null;
        selectedIdProofImage = null;
        policeVerDoc = null;
        characterCert = null;
        selectedIdProofType = null;
        selectedStaffType = 'maid';
      });

      AppHelpers.showSuccess('Staff registered successfully!');

      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        Get.back(result: true);
      }
    } else if (mounted) {
      AppHelpers.showError('Registration failed. Please try again.');
    }
  }

  // ==================== UI Builders ====================

  Widget _buildPhotoPicker() {
    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: () => _showPhotoOptions(isProfile: true),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: CircleAvatar(
                radius: 50,
                backgroundColor: AppColors.primaryLight,
                backgroundImage: selectedPhoto != null ? FileImage(selectedPhoto!) : null,
                child: selectedPhoto == null
                    ? const Icon(Icons.camera_alt_outlined, size: 36, color: AppColors.primary)
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text('📷 Tap to add photo', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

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

  Widget _buildStaffTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '🧑‍💼 Staff Type *',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: selectedStaffType,
          decoration: _inputDecoration(),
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

  Widget _buildIdProofTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '🪪 ID Proof Type',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: selectedIdProofType,
          decoration: _inputDecoration(),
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

  Widget _buildIdProofImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '📄 ID Proof Image',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _showPhotoOptions(isProfile: false),
          child: Container(
            width: double.infinity,
            height: selectedIdProofImage != null ? 180 : 100,
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider),
            ),
            child: selectedIdProofImage != null
                ? Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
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
          borderRadius: BorderRadius.circular(12),
          color: file != null
              ? AppColors.success.withOpacity(0.05)
              : Colors.grey.shade50,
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

  InputDecoration _inputDecoration() {
    return InputDecoration(
      hintText: 'Select option',
      hintStyle: const TextStyle(color: AppColors.textHint),
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 15),
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  // ==================== Main Build ====================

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
                            'Register Staff',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '👤 Add new staff member',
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

          // ---- Form Content ----
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPhotoPicker(),
                    const SizedBox(height: 20),

                    // ---- Basic Details ----
                    _buildTextField(
                      label: '👤 Name *',
                      hint: 'Enter staff name',
                      controller: nameController,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter staff name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    _buildTextField(
                      label: '📞 Phone *',
                      hint: 'Enter phone number',
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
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

                    _buildTextField(
                      label: '🔢 ID Proof Number',
                      hint: 'Enter ID proof number',
                      controller: idProofNumberController,
                    ),
                    const SizedBox(height: 16),

                    _buildIdProofImagePicker(),
                    const SizedBox(height: 16),

                    _buildTextField(
                      label: '📍 Address',
                      hint: 'Enter address',
                      controller: addressController,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 20),

                    const Divider(),
                    const SizedBox(height: 8),
                    const Text(
                      '💼 Professional Details',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 12),

                    _buildTextField(
                      label: '⏳ Years of Experience',
                      hint: 'e.g. 5',
                      controller: experienceController,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),

                    _buildTextField(
                      label: '💰 Monthly Cost (INR)',
                      hint: 'e.g. 5000',
                      controller: monthlyCostController,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),

                    _buildTextField(
                      label: '📅 Available Schedule',
                      hint: 'e.g. Mon-Sat, 8AM-6PM',
                      controller: scheduleController,
                    ),
                    const SizedBox(height: 12),

                    _buildTextField(
                      label: '📂 Service Categories',
                      hint: 'e.g. cleaning, cooking, laundry',
                      controller: categoriesController,
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      '📎 Verification Documents',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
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

                    // ---- Register Button (now ORANGE) ----
                    Obx(
                          () => CustomButton(
                        text: '✅ Register Staff',
                        onPressed: _submit,
                        isLoading: controller.isSubmitting.value,
                        icon: Icons.person_add,
                        color: const Color(0xFFFF8F00), // Orange shade
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ========== CUSTOM CLIPPER FOR CURVED HEADER ==========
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






























