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
    print("SUCCESS = $success");
    if (success) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Register Pet'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPhotoPicker(),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Pet Name',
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
              _buildSpeciesDropdown(),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Breed',
                hint: 'e.g. Labrador, Persian, Budgie',
                controller: breedController,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Age',
                hint: 'e.g. 2 years',
                controller: ageController,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Color',
                hint: 'e.g. Golden, White, Black & White',
                controller: colorController,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Registration Number (Optional)',
                hint: 'Municipal registration number',
                controller: registrationNumberController,
              ),
              const SizedBox(height: 16),
              _buildNeuteredToggle(),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Notes (Optional)',
                hint: 'Any additional information...',
                controller: notesController,
                maxLines: 3,
              ),

              // Phase 2: Health & Vet Details
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              const Text('Health & Vet Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              CustomTextField(
                label: 'Weight (kg)',
                hint: 'e.g. 12.5',
                controller: weightController,
                keyboardType: TextInputType.number,
                prefixIcon: const Icon(Icons.monitor_weight_outlined, color: AppColors.textHint),
              ),
              const SizedBox(height: 12),
              CustomTextField(
                label: 'Vet Name',
                hint: 'Dr. Name',
                controller: vetNameController,
                prefixIcon: const Icon(Icons.medical_services_outlined, color: AppColors.textHint),
              ),
              const SizedBox(height: 12),
              CustomTextField(
                label: 'Vet Phone',
                hint: 'Vet contact number',
                controller: vetPhoneController,
                keyboardType: TextInputType.phone,
                prefixIcon: const Icon(Icons.phone_outlined, color: AppColors.textHint),
              ),
              const SizedBox(height: 12),
              _buildDatePickerTile(
                label: 'Last Vaccination Date',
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
              _buildDatePickerTile(
                label: 'Last Vet Visit',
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
              Obx(() => CustomButton(
                    text: 'Register Pet',
                    onPressed: _submitPet,
                    isLoading: controller.isSubmitting.value,
                    icon: Icons.pets,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpeciesDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Species',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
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
                  color: AppColors.primaryLight.withOpacity(0.5),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.divider, width: 2),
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
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildNeuteredToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Neutered / Spayed',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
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

  Widget _buildDatePickerTile({required String label, DateTime? date, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, size: 20, color: date != null ? AppColors.primary : AppColors.textHint),
            const SizedBox(width: 12),
            Text(
              date != null ? '$label: ${date.toString().split(' ').first}' : label,
              style: TextStyle(fontSize: 14, color: date != null ? AppColors.textPrimary : AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
