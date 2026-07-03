import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class AddAssetScreen extends StatefulWidget {
  const AddAssetScreen({super.key});

  @override
  State<AddAssetScreen> createState() => _AddAssetScreenState();
}

class _AddAssetScreenState extends State<AddAssetScreen> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final locationController = TextEditingController();
  final serialController = TextEditingController();
  final purchaseDateController = TextEditingController();
  final purchaseCostController = TextEditingController();
  final warrantyEndController = TextEditingController();
  final notesController = TextEditingController();

  String selectedCategory = 'other';
  int? selectedVendorId;
  DateTime? purchaseDate;
  DateTime? warrantyEnd;
  final isSubmitting = false.obs;
  final vendors = <Map<String, dynamic>>[].obs;

  final List<Map<String, String>> categories = const [
    {'label': 'Lift', 'value': 'lift'},
    {'label': 'Generator', 'value': 'generator'},
    {'label': 'Pump', 'value': 'pump'},
    {'label': 'Transformer', 'value': 'transformer'},
    {'label': 'CCTV', 'value': 'cctv'},
    {'label': 'Fire Equipment', 'value': 'fire_equipment'},
    {'label': 'Other', 'value': 'other'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchVendors();
  }

  @override
  void dispose() {
    nameController.dispose();
    locationController.dispose();
    serialController.dispose();
    purchaseDateController.dispose();
    purchaseCostController.dispose();
    warrantyEndController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _fetchVendors() async {
    final response = await ApiClient.get('vendors');
    if (response['success'] == true && response['data'] is List) {
      vendors.value = (response['data'] as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
  }

  Future<void> _pickDate(
      {required TextEditingController controller,
      required void Function(DateTime) onPicked}) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2050),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (date != null) {
      onPicked(date);
      controller.text = DateFormat('dd MMM yyyy').format(date);
    }
  }

  Future<void> _submit() async {
    if (!formKey.currentState!.validate()) return;

    isSubmitting.value = true;

    final body = {
      'name': nameController.text.trim(),
      'category': selectedCategory,
      'location': locationController.text.trim(),
      'serial_number': serialController.text.trim(),
      'purchase_cost': purchaseCostController.text.trim(),
      'notes': notesController.text.trim(),
    };

    if (purchaseDate != null) {
      body['purchase_date'] = purchaseDate!.toIso8601String();
    }
    if (warrantyEnd != null) {
      body['warranty_end'] = warrantyEnd!.toIso8601String();
    }
    if (selectedVendorId != null) {
      body['vendor_id'] = selectedVendorId.toString();
    }

    final response = await ApiClient.post('assets', body: body);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Asset added successfully');
      Get.back(result: true);
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to add asset');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Add Asset'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomTextField(
                label: 'Name',
                hint: 'Asset name',
                controller: nameController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter asset name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _buildCategoryDropdown(),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Location',
                hint: 'e.g., Building A, Basement',
                controller: locationController,
                prefixIcon: const Icon(Icons.location_on_outlined,
                    color: AppColors.textSecondary, size: 20),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Serial Number',
                hint: 'Manufacturer serial number',
                controller: serialController,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Purchase Date',
                hint: 'Select date',
                controller: purchaseDateController,
                readOnly: true,
                onTap: () => _pickDate(
                  controller: purchaseDateController,
                  onPicked: (d) => purchaseDate = d,
                ),
                suffixIcon: const Icon(Icons.calendar_today,
                    color: AppColors.textSecondary, size: 20),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Purchase Cost',
                hint: 'Amount in INR',
                controller: purchaseCostController,
                keyboardType: TextInputType.number,
                prefixIcon: const Icon(Icons.currency_rupee,
                    color: AppColors.textSecondary, size: 20),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Warranty End Date',
                hint: 'Select date',
                controller: warrantyEndController,
                readOnly: true,
                onTap: () => _pickDate(
                  controller: warrantyEndController,
                  onPicked: (d) => warrantyEnd = d,
                ),
                suffixIcon: const Icon(Icons.calendar_today,
                    color: AppColors.textSecondary, size: 20),
              ),
              const SizedBox(height: 16),
              _buildVendorDropdown(),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Notes',
                hint: 'Additional notes (optional)',
                controller: notesController,
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              Obx(() => CustomButton(
                    text: 'Add Asset',
                    onPressed: _submit,
                    isLoading: isSubmitting.value,
                    icon: Icons.add_circle_outline,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
          decoration: InputDecoration(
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
          items: categories
              .map((c) => DropdownMenuItem<String>(
                    value: c['value'],
                    child: Text(c['label']!),
                  ))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => selectedCategory = value);
            }
          },
        ),
      ],
    );
  }

  Widget _buildVendorDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Vendor',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Obx(() => DropdownButtonFormField<int>(
              value: selectedVendorId,
              decoration: InputDecoration(
                hintText: 'Select vendor (optional)',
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
                  borderSide: const BorderSide(
                      color: AppColors.primary, width: 1.5),
                ),
              ),
              items: vendors
                  .map((v) => DropdownMenuItem<int>(
                        value: v['id'],
                        child: Text(v['name'] ?? 'Vendor'),
                      ))
                  .toList(),
              onChanged: (value) {
                setState(() => selectedVendorId = value);
              },
            )),
      ],
    );
  }
}
