import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/pet_controller.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class RegisterPetScreen extends StatefulWidget {
  const RegisterPetScreen({super.key});

  @override
  State<RegisterPetScreen> createState() => _RegisterPetScreenState();
}

class _RegisterPetScreenState extends State<RegisterPetScreen> {
  final controller = Get.find<PetController>();
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final breedController = TextEditingController();
  final ageController = TextEditingController();
  final colorController = TextEditingController();
  final registrationNumberController = TextEditingController();
  final notesController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String selectedSpecies = 'dog';
  File? selectedPhoto;
  bool isNeutered = false;
  // Phase 2 fields
  final weightController = TextEditingController();
  final vetNameController = TextEditingController();
  final vetPhoneController = TextEditingController();
  DateTime? lastVaccinationDate;
  DateTime? lastVetVisit;

  final List<Map<String, String>> speciesOptions = const [
    {'label': 'Dog', 'value': 'dog'},
    {'label': 'Cat', 'value': 'cat'},
    {'label': 'Bird', 'value': 'bird'},
    {'label': 'Fish', 'value': 'fish'},
    {'label': 'Rabbit', 'value': 'rabbit'},
    {'label': 'Other', 'value': 'other'},
  ];

  @override
  void dispose() {
    nameController.dispose();
    breedController.dispose();
    ageController.dispose();
    colorController.dispose();
    registrationNumberController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );

    if (image != null) {
      setState(() {
        selectedPhoto = File(image.path);
      });
    }
  }

  Future<void> _submitPet() async {
    if (!formKey.currentState!.validate()) return;

    final data = <String, String>{
      'name': nameController.text.trim(),
      'species': selectedSpecies,
      'breed': breedController.text.trim(),
      'age': ageController.text.trim(),
      'color': colorController.text.trim(),
      'registration_number': registrationNumberController.text.trim(),
      'is_neutered': isNeutered ? '1' : '0',
      'notes': notesController.text.trim(),
    };
    // Phase 2 fields
    if (weightController.text.trim().isNotEmpty) {
      data['weight_kg'] = weightController.text.trim();
    }
    if (vetNameController.text.trim().isNotEmpty) {
      data['vet_name'] = vetNameController.text.trim();
    }
    if (vetPhoneController.text.trim().isNotEmpty) {
      data['vet_phone'] = vetPhoneController.text.trim();
    }
    if (lastVaccinationDate != null) {
      data['last_vaccination_date'] = lastVaccinationDate.toString().split(' ').first;
    }
    if (lastVetVisit != null) {
      data['last_vet_visit'] = lastVetVisit.toString().split(' ').first;
    }

    final success = await controller.registerPet(data, selectedPhoto);
    if (success) {
      Navigator.of(context).pop();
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
                            'Register Pet',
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
                    const SizedBox(height: 6),
                    const Text(
                      '🐾 Add a new furry friend',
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
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Photo picker
                      _buildPhotoPicker(),
                      const SizedBox(height: 16),

                      // Name
                      CustomTextField(
                        label: '📛 Pet Name *',
                        hint: 'Enter pet name',
                        controller: nameController,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter pet name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Species dropdown
                      _buildSpeciesDropdown(),
                      const SizedBox(height: 16),

                      // Breed
                      CustomTextField(
                        label: '🐕 Breed',
                        hint: 'e.g. Labrador, Persian, Budgie',
                        controller: breedController,
                      ),
                      const SizedBox(height: 16),

                      // Age
                      CustomTextField(
                        label: '📅 Age',
                        hint: 'e.g. 2 years',
                        controller: ageController,
                      ),
                      const SizedBox(height: 16),

                      // Color
                      CustomTextField(
                        label: '🎨 Color',
                        hint: 'e.g. Golden, White, Black & White',
                        controller: colorController,
                      ),
                      const SizedBox(height: 16),

                      // Registration number
                      CustomTextField(
                        label: '🪪 Registration Number (Optional)',
                        hint: 'Municipal registration number',
                        controller: registrationNumberController,
                      ),
                      const SizedBox(height: 16),

                      // Neutered toggle
                      _buildNeuteredToggle(),
                      const SizedBox(height: 16),

                      // Notes
                      CustomTextField(
                        label: '📝 Notes (Optional)',
                        hint: 'Any additional information...',
                        controller: notesController,
                        maxLines: 3,
                      ),

                      // ---- Health & Vet Details ----
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 8),
                      const Text(
                        '🏥 Health & Vet Details',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Weight
                      _buildTextFieldWithIcon(
                        label: '⚖️ Weight (kg)',
                        hint: 'e.g. 12.5',
                        controller: weightController,
                        icon: Icons.monitor_weight_outlined,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),

                      // Vet Name
                      _buildTextFieldWithIcon(
                        label: '👨‍⚕️ Vet Name',
                        hint: 'Dr. Name',
                        controller: vetNameController,
                        icon: Icons.medical_services_outlined,
                      ),
                      const SizedBox(height: 12),

                      // Vet Phone
                      _buildTextFieldWithIcon(
                        label: '📞 Vet Phone',
                        hint: 'Vet contact number',
                        controller: vetPhoneController,
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 12),

                      // Last Vaccination Date
                      _buildDatePickerTile(
                        label: '💉 Last Vaccination Date',
                        date: lastVaccinationDate,
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) setState(() => lastVaccinationDate = picked);
                        },
                      ),
                      const SizedBox(height: 8),

                      // Last Vet Visit
                      _buildDatePickerTile(
                        label: '🩺 Last Vet Visit',
                        date: lastVetVisit,
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) setState(() => lastVetVisit = picked);
                        },
                      ),
                      const SizedBox(height: 24),

                      // Register button (orange)
                      Obx(() => CustomButton(
                        text: '✅ Register Pet',
                        onPressed: _submitPet,
                        isLoading: controller.isSubmitting.value,
                        icon: Icons.pets,
                        color: const Color(0xFFFF8F00),
                      )),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Photo Picker (avatar style) ----
  Widget _buildPhotoPicker() {
    return Center(
      child: GestureDetector(
        onTap: _pickPhoto,
        child: selectedPhoto != null
            ? Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(60),
              child: Image.file(
                selectedPhoto!,
                width: 120,
                height: 120,
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.edit,
                    size: 16, color: Colors.white),
              ),
            ),
          ],
        )
            : Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withOpacity(0.3),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_a_photo_outlined,
                  color: AppColors.primary, size: 32),
              SizedBox(height: 4),
              Text(
                'Add Photo',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- Species Dropdown ----
  Widget _buildSpeciesDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '🐾 Species',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: selectedSpecies,
          decoration: InputDecoration(
            hintText: 'Select species',
            hintStyle: const TextStyle(color: AppColors.textHint),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
              borderSide:
              const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
          items: speciesOptions
              .map((s) => DropdownMenuItem<String>(
            value: s['value'],
            child: Text(s['label']!),
          ))
              .toList(),
          onChanged: (value) {
            setState(() {
              selectedSpecies = value!;
            });
          },
        ),
      ],
    );
  }

  // ---- Neutered Toggle ----
  Widget _buildNeuteredToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '✂️ Neutered / Spayed',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Is the pet neutered or spayed?',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textHint,
              ),
            ),
          ],
        ),
        Switch(
          value: isNeutered,
          onChanged: (value) => setState(() => isNeutered = value),
          activeColor: AppColors.primary,
        ),
      ],
    );
  }

  // ---- Text Field with Icon (for health section) ----
  Widget _buildTextFieldWithIcon({
    required String label,
    required String hint,
    required TextEditingController controller,
    IconData? icon,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 15),
            prefixIcon: icon != null ? Icon(icon, color: AppColors.textSecondary) : null,
            filled: true,
            fillColor: Colors.grey.shade50,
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }

  // ---- Date Picker Tile ----
  Widget _buildDatePickerTile({
    required String label,
    DateTime? date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              size: 20,
              color: date != null ? AppColors.primary : AppColors.textHint,
            ),
            const SizedBox(width: 12),
            Text(
              date != null ? '$label: ${date.toString().split(' ').first}' : label,
              style: TextStyle(
                fontSize: 14,
                color: date != null ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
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











