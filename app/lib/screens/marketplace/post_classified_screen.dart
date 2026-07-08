import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/marketplace_controller.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';

class PostClassifiedScreen extends StatefulWidget {
  const PostClassifiedScreen({super.key});

  @override
  State<PostClassifiedScreen> createState() => _PostClassifiedScreenState();
}

class _PostClassifiedScreenState extends State<PostClassifiedScreen> {
  final controller = Get.find<MarketplaceController>();
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final priceController = TextEditingController();
  final phoneController = TextEditingController();

  String selectedType = 'sell';
  String selectedCategory = 'general';
  final List<File> selectedImages = [];

  final types = ['sell', 'buy', 'rent', 'free', 'lost', 'found'];
  final categories = [
    'general',
    'electronics',
    'furniture',
    'clothing',
    'vehicles',
    'books',
    'household',
    'sports',
    'other',
  ];

  bool get showPrice =>
      selectedType == 'sell' || selectedType == 'rent';

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Post Classified'),
      body: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            children: [
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Type dropdown
                    const Text(
                      'Type',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedType,
                      items: types
                          .map((t) => DropdownMenuItem(
                                value: t,
                                child:
                                    Text(t.capitalizeFirst ?? t),
                              ))
                          .toList(),
                      onChanged: (val) {
                        setState(
                            () => selectedType = val ?? 'sell');
                      },
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.divider),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.divider),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Category dropdown
                    const Text(
                      'Category',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      items: categories
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(
                                    c.capitalizeFirst ?? c),
                              ))
                          .toList(),
                      onChanged: (val) {
                        setState(() =>
                            selectedCategory = val ?? 'general');
                      },
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.divider),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.divider),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title
                    CustomTextField(
                      label: 'Title',
                      hint: 'What are you listing?',
                      controller: titleController,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Title is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Description
                    CustomTextField(
                      label: 'Description',
                      hint: 'Describe your item...',
                      controller: descriptionController,
                      maxLines: 4,
                    ),
                    const SizedBox(height: 16),

                    // Price (conditional)
                    if (showPrice) ...[
                      CustomTextField(
                        label: 'Price (INR)',
                        hint: 'Enter price',
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        prefixIcon: const Icon(Icons.currency_rupee,
                            size: 18),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Contact phone
                    CustomTextField(
                      label: 'Contact Phone',
                      hint: 'Your contact number',
                      controller: phoneController,
                      keyboardType: TextInputType.number,
                      prefixIcon: const Icon(Icons.phone, size: 18),

                      // Allow only digits and limit to 10 characters
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],

                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Phone number is required';
                        }

                        if (!RegExp(r'^\d{10}$').hasMatch(value.trim())) {
                          return 'Enter a valid 10-digit phone number';
                        }

                        return null;
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Image picker
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Images',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 100,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          // Add button
                          GestureDetector(
                            onTap: _pickImages,
                            child: Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: AppColors.divider,
                                    style: BorderStyle.solid),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo,
                                      color: AppColors.textSecondary),
                                  SizedBox(height: 4),
                                  Text(
                                    'Add Photo',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Selected images
                          ...selectedImages.asMap().entries.map((entry) {
                            return Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.file(
                                      entry.value,
                                      width: 100,
                                      height: 100,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          selectedImages
                                              .removeAt(entry.key);
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: AppColors.error,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.close,
                                            size: 14,
                                            color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Submit button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Obx(() => CustomButton(
                      text: 'Post Classified',
                      isLoading: controller.isSubmitting.value,
                      onPressed: _submit,
                    )),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _pickImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage(imageQuality: 75);

    if (picked.isNotEmpty) {
      setState(() {
        selectedImages.addAll(picked.map((x) => File(x.path)));
      });
    }
  }

  void _submit() async {
    if (!formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    if (controller.isSubmitting.value) return;

    final data = <String, String>{
      'type': selectedType,
      'category': selectedCategory,
      'title': titleController.text.trim(),
      'description': descriptionController.text.trim(),
      'contact_phone': phoneController.text.trim(),
    };

    if (showPrice && priceController.text.isNotEmpty) {
      data['price'] = priceController.text.trim();
    }

    final success =
    await controller.postClassified(data, selectedImages);

    if (success) {
      selectedImages.clear();

      Navigator.pop(context);
    }
  }

}
