import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../controllers/accounting_controller.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

// ✅ Import the list screen (adjust path if needed)
import 'expense_list_screen.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  // ----------------------- CONTROLLERS & DEPENDENCIES -----------------------
  final controller = Get.find<AccountingController>(); // Main accounting logic
  final formKey = GlobalKey<FormState>(); // Form validation key
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final amountController = TextEditingController();
  final vendorNameController = TextEditingController();
  final ImagePicker _picker = ImagePicker(); // For picking receipt images

  // ----------------------- STATE VARIABLES -----------------------
  int? selectedCategoryId;       // ID of the selected expense category
  String selectedPaymentMode = 'cash'; // Default payment mode
  DateTime? expenseDate;         // Date of the expense (defaults to today)
  File? receiptImage;            // Image file if user attaches a receipt

  // ----------------------- LIFECYCLE METHODS -----------------------
  @override
  void initState() {
    super.initState();
    // Load expense categories from the server when screen opens
    controller.fetchExpenseCategories();
    // Default expense date to today
    expenseDate = DateTime.now();
  }

  @override
  void dispose() {
    // Clean up controllers to prevent memory leaks
    titleController.dispose();
    descriptionController.dispose();
    amountController.dispose();
    vendorNameController.dispose();
    super.dispose();
  }

  // ----------------------- HELPER FUNCTIONS -----------------------

  // Opens a date picker to select the expense date
  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: expenseDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primary),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      setState(() {
        expenseDate = date;
      });
    }
  }

  // Opens the gallery to pick a receipt image
  Future<void> _pickReceipt() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );

    if (image != null) {
      setState(() {
        receiptImage = File(image.path);
      });
    }
  }

  // ----------------------- MAIN SUBMIT FUNCTION -----------------------
  // Called when the user taps the "Add Expense" button
  Future<void> _submitExpense() async {
    // 1. Validate the form
    if (!formKey.currentState!.validate()) return;

    // 2. Ensure a category is selected
    if (selectedCategoryId == null) {
      Get.snackbar(
        'Error',
        'Please select a category',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(12),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
      return;
    }

    // 3. Prepare the data to send to the API
    // ✅ IMPORTANT: The API expects the field name 'category' (not 'category_id')
    //    as per the backend specification.
    final data = <String, String>{
      'category': selectedCategoryId.toString(),
      'title': titleController.text.trim(),
      'description': descriptionController.text.trim(),
      'amount': amountController.text.trim(),
      'payment_mode': selectedPaymentMode,
      'vendor_name': vendorNameController.text.trim(),
      'expense_date': expenseDate?.toIso8601String() ?? '',
    };

    // (Old commented code kept for reference – shows previous incorrect field name)
    // final data = <String, String>{
    //   'category_id': selectedCategoryId.toString(),
    //   'title': titleController.text.trim(),
    //   ...
    // };

    // 4. Call the controller's addExpense method (which uses multipart/form-data for image)
    final success = await controller.addExpense(data, receiptImage);

    // 5. If successful, show a success message and navigate to the expense list
    if (success) {
      Get.snackbar(
        'Success',
        'Expense added successfully!',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(12),
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );

      // ✅ Navigation: Use Get.offAll() to clear the navigation stack
      //    and always go to ExpenseListScreen, regardless of how we got here.
      //    This ensures the user cannot press back and return to the add screen.
      Get.offAll(() => ExpenseListScreen());
    }
  }

  // ----------------------- UI BUILD METHOD -----------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Add Expense'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category dropdown (fetched from API)
              _buildCategoryDropdown(),
              const SizedBox(height: 16),

              // Title field (required)
              CustomTextField(
                label: 'Title',
                hint: 'Expense title',
                controller: titleController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Description (optional)
              CustomTextField(
                label: 'Description (Optional)',
                hint: 'Expense details...',
                controller: descriptionController,
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Amount field with ₹ prefix and number format restrictions
              CustomTextField(
                label: 'Amount',
                hint: 'Enter amount',
                controller: amountController,
                keyboardType: TextInputType.number,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(left: 16, right: 4),
                  child: Text(
                    '\u20B9',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                ],
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter amount';
                  }
                  if (double.tryParse(value.trim()) == null) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Payment Mode dropdown
              _buildPaymentModeDropdown(),
              const SizedBox(height: 16),

              // Vendor Name (optional)
              CustomTextField(
                label: 'Vendor Name (Optional)',
                hint: 'e.g. ABC Services',
                controller: vendorNameController,
              ),
              const SizedBox(height: 16),

              // Date picker
              _buildDatePicker(),
              const SizedBox(height: 16),

              // Receipt image picker (optional)
              _buildReceiptPicker(),
              const SizedBox(height: 24),

              // Submit button – shows loading indicator while submitting
              Obx(() => CustomButton(
                text: 'Add Expense',
                onPressed: _submitExpense,
                isLoading: controller.isSubmitting.value,
                icon: Icons.save,
              )),
            ],
          ),
        ),
      ),
    );
  }

  // ----------------------- WIDGET BUILDERS -----------------------

  // Builds the category dropdown – fetches categories from controller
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
        Obx(() {
          // Show loading spinner while categories are being fetched
          if (controller.isCategoriesLoading.value) {
            return Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              ),
            );
          }

          // DropdownButtonFormField with 'initialValue' (replaces deprecated 'value')
          return DropdownButtonFormField<int>(
            initialValue: selectedCategoryId, // ✅ Fix: use initialValue
            decoration: InputDecoration(
              hintText: 'Select category',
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
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
            items: controller.expenseCategories
                .map((cat) => DropdownMenuItem<int>(
              value: cat.id,
              child: Text(cat.name),
            ))
                .toList(),
            onChanged: (value) {
              setState(() {
                selectedCategoryId = value;
              });
            },
          );
        }),
      ],
    );
  }

  // Builds the payment mode dropdown – options from AppConstants
  Widget _buildPaymentModeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment Mode',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: selectedPaymentMode, // ✅ Fix: use initialValue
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
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
          items: AppConstants.paymentModes
              .map((mode) => DropdownMenuItem<String>(
            value: mode,
            child: Text(
                mode.replaceAll('_', ' ').capitalizeFirst ?? mode),
          ))
              .toList(),
          onChanged: (value) {
            setState(() {
              selectedPaymentMode = value!;
            });
          },
        ),
      ],
    );
  }

  // Builds the date picker widget
  Widget _buildDatePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Expense Date',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today,
                    size: 18, color: AppColors.textSecondary),
                const SizedBox(width: 10),
                Text(
                  expenseDate != null
                      ? DateFormat('dd MMM yyyy').format(expenseDate!)
                      : 'Select date',
                  style: TextStyle(
                    fontSize: 14,
                    color: expenseDate != null
                        ? AppColors.textPrimary
                        : AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Builds the receipt image picker (shows preview if image selected)
  Widget _buildReceiptPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Receipt Image (Optional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        if (receiptImage != null)
        // Show preview with a close button to remove image
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  receiptImage!,
                  width: double.infinity,
                  height: 160,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: () => setState(() => receiptImage = null),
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
        // Show a placeholder to tap and pick image
          GestureDetector(
            onTap: _pickReceipt,
            child: Container(
              width: double.infinity,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined,
                      color: AppColors.textSecondary, size: 32),
                  SizedBox(height: 4),
                  Text(
                    'Attach Receipt',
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
}