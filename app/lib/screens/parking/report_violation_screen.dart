import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/parking_controller.dart';
import '../../models/parking_model.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class ReportViolationScreen extends StatefulWidget {
  const ReportViolationScreen({super.key});

  @override
  State<ReportViolationScreen> createState() => _ReportViolationScreenState();
}

class _ReportViolationScreenState extends State<ReportViolationScreen> {
  final controller = Get.find<ParkingController>();
  final formKey = GlobalKey<FormState>();
  final vehicleNumberController = TextEditingController();
  final descriptionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  ParkingSlotModel? selectedSlot;
  String selectedViolationType = 'wrong_slot';
  File? selectedPhoto;

  final List<Map<String, String>> violationTypes = [
    {'value': 'wrong_slot', 'label': 'Wrong Slot'},
    {'value': 'double_parking', 'label': 'Double Parking'},
    {'value': 'blocking', 'label': 'Blocking'},
    {'value': 'unauthorized', 'label': 'Unauthorized'},
    {'value': 'other', 'label': 'Other'},
  ];

  @override
  void dispose() {
    vehicleNumberController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera,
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

  Future<void> _pickPhotoFromGallery() async {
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

  Future<void> _submit() async {
    if (!formKey.currentState!.validate()) return;

    final data = <String, String>{
      'vehicle_number': vehicleNumberController.text.trim(),
      'violation_type': selectedViolationType,
      'description': descriptionController.text.trim(),
    };

    if (selectedSlot != null) {
      data['slot_id'] = selectedSlot!.id.toString();
    }

    final success = await controller.reportViolation(
      data,
      photo: selectedPhoto,
    );

    if (success) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Report Violation'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Slot selector (optional)
              _buildSlotDropdown(),
              const SizedBox(height: 16),

              // Vehicle number
              CustomTextField(
                label: 'Vehicle Number *',
                hint: 'e.g., MH 01 AB 1234',
                controller: vehicleNumberController,
                prefixIcon: const Icon(Icons.directions_car_outlined,
                    color: AppColors.textHint),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter vehicle number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Violation type
              _buildViolationTypeSelector(),
              const SizedBox(height: 16),

              // Description
              CustomTextField(
                label: 'Description',
                hint: 'Describe the violation...',
                controller: descriptionController,
                maxLines: 4,
                prefixIcon: const Icon(Icons.description_outlined,
                    color: AppColors.textHint),
              ),
              const SizedBox(height: 16),

              // Photo picker
              _buildPhotoPicker(),
              const SizedBox(height: 24),

              // Submit
              Obx(() => CustomButton(
                    text: 'Report Violation',
                    onPressed: _submit,
                    isLoading: controller.isSubmitting.value,
                    icon: Icons.report,
                    color: AppColors.error,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlotDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Parking Slot (Optional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Obx(() {
          final slots = controller.slots;
          return DropdownButtonFormField<int>(
            value: selectedSlot?.id,
            decoration: InputDecoration(
              hintText: 'Select slot (if applicable)',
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
            items: [
              const DropdownMenuItem<int>(
                value: null,
                child: Text('None'),
              ),
              ...slots.map((slot) => DropdownMenuItem<int>(
                    value: slot.id,
                    child: Text(
                      '${slot.slotNumber}${slot.floor != null ? ' (${slot.floor})' : ''}',
                    ),
                  )),
            ],
            onChanged: (value) {
              setState(() {
                selectedSlot = value != null
                    ? slots.firstWhereOrNull((s) => s.id == value)
                    : null;
              });
            },
          );
        }),
      ],
    );
  }

  Widget _buildViolationTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Violation Type *',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: violationTypes.map((type) {
            final isSelected = selectedViolationType == type['value'];
            final color = _getViolationColor(type['value']!);

            return ChoiceChip(
              label: Text(type['label']!),
              selected: isSelected,
              onSelected: (_) {
                setState(() {
                  selectedViolationType = type['value']!;
                });
              },
              selectedColor: color.withOpacity(0.15),
              labelStyle: TextStyle(
                fontSize: 13,
                color: isSelected ? color : AppColors.textSecondary,
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? color : AppColors.divider,
                ),
              ),
              backgroundColor: AppColors.surface,
            );
          }).toList(),
        ),
      ],
    );
  }

  Color _getViolationColor(String type) {
    switch (type) {
      case 'wrong_slot':
        return AppColors.warning;
      case 'double_parking':
        return AppColors.error;
      case 'blocking':
        return Colors.red.shade700;
      case 'unauthorized':
        return Colors.deepOrange;
      default:
        return AppColors.textSecondary;
    }
  }

  Widget _buildPhotoPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Photo Evidence (Optional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        if (selectedPhoto != null)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  selectedPhoto!,
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedPhoto = null;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close,
                        size: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          )
        else
          GestureDetector(
            onTap: () => _showPhotoOptions(),
            child: Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.add_a_photo_outlined,
                      color: AppColors.textSecondary, size: 36),
                  SizedBox(height: 8),
                  Text(
                    'Tap to add photo evidence',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _showPhotoOptions() {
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
                leading:
                    const Icon(Icons.camera_alt, color: AppColors.primary),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickPhoto();
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.photo_library, color: AppColors.primary),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickPhotoFromGallery();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}



