import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class CreateMoveRequestScreen extends StatefulWidget {
  const CreateMoveRequestScreen({super.key});

  @override
  State<CreateMoveRequestScreen> createState() =>
      _CreateMoveRequestScreenState();
}

class _CreateMoveRequestScreenState extends State<CreateMoveRequestScreen> {
  final formKey = GlobalKey<FormState>();
  final dateController = TextEditingController();
  final timeController = TextEditingController();
  final companyController = TextEditingController();
  final vehicleController = TextEditingController();
  final notesController = TextEditingController();

  String selectedType = 'move_in';
  bool elevatorRequired = false;
  DateTime? scheduledDate;
  TimeOfDay? scheduledTime;
  final isSubmitting = false.obs;

  @override
  void dispose() {
    dateController.dispose();
    timeController.dispose();
    companyController.dispose();
    vehicleController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (date != null) {
      setState(() {
        scheduledDate = date;
        dateController.text = DateFormat('dd MMM yyyy').format(date);
      });
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (time != null) {
      setState(() {
        scheduledTime = time;
        final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
        final period = time.period == DayPeriod.am ? 'AM' : 'PM';
        timeController.text =
            '$hour:${time.minute.toString().padLeft(2, '0')} $period';
      });
    }
  }

  Future<void> _submit() async {
    if (!formKey.currentState!.validate()) return;
    if (scheduledDate == null) {
      AppHelpers.showError('Please select a date');
      return;
    }

    isSubmitting.value = true;

    final body = <String, dynamic>{
      'type': selectedType,
      'scheduled_date': scheduledDate!.toIso8601String(),
      'elevator_required': elevatorRequired,
      'moving_company': companyController.text.trim(),
      'vehicle_number': vehicleController.text.trim(),
      'notes': notesController.text.trim(),
    };

    if (scheduledTime != null) {
      body['scheduled_time'] =
          '${scheduledTime!.hour.toString().padLeft(2, '0')}:${scheduledTime!.minute.toString().padLeft(2, '0')}';
    }

    final response = await ApiClient.post('move-requests', body: body);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Move request submitted');
      Get.back(result: true);
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to submit request');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Create Move Request'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTypeToggle(),
              const SizedBox(height: 20),
              CustomTextField(
                label: 'Scheduled Date',
                hint: 'Select date',
                controller: dateController,
                readOnly: true,
                onTap: _pickDate,
                suffixIcon: const Icon(Icons.calendar_today,
                    color: AppColors.textSecondary, size: 20),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a date';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Scheduled Time',
                hint: 'Select time (optional)',
                controller: timeController,
                readOnly: true,
                onTap: _pickTime,
                suffixIcon: const Icon(Icons.access_time,
                    color: AppColors.textSecondary, size: 20),
              ),
              const SizedBox(height: 16),
              _buildElevatorToggle(),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Moving Company',
                hint: 'Company name (optional)',
                controller: companyController,
                prefixIcon: const Icon(Icons.local_shipping_outlined,
                    color: AppColors.textSecondary, size: 20),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Vehicle Number',
                hint: 'e.g., MH-01-AB-1234',
                controller: vehicleController,
                prefixIcon: const Icon(Icons.directions_car_outlined,
                    color: AppColors.textSecondary, size: 20),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Notes',
                hint: 'Any additional information...',
                controller: notesController,
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              Obx(() => CustomButton(
                    text: 'Submit Request',
                    onPressed: _submit,
                    isLoading: isSubmitting.value,
                    icon: Icons.send,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeToggle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Move Type',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => selectedType = 'move_in'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: selectedType == 'move_in'
                        ? AppColors.primary
                        : AppColors.surface,
                    borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(12)),
                    border: Border.all(
                      color: selectedType == 'move_in'
                          ? AppColors.primary
                          : AppColors.divider,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.login,
                        size: 18,
                        color: selectedType == 'move_in'
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Move In',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: selectedType == 'move_in'
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => selectedType = 'move_out'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: selectedType == 'move_out'
                        ? AppColors.primary
                        : AppColors.surface,
                    borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(12)),
                    border: Border.all(
                      color: selectedType == 'move_out'
                          ? AppColors.primary
                          : AppColors.divider,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.logout,
                        size: 18,
                        color: selectedType == 'move_out'
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Move Out',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: selectedType == 'move_out'
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildElevatorToggle() {
    return Row(
      children: [
        const Icon(Icons.elevator_outlined,
            size: 20, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Elevator Required',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Switch(
          value: elevatorRequired,
          onChanged: (val) => setState(() => elevatorRequired = val),
          activeColor: AppColors.primary,
        ),
      ],
    );
  }
}
