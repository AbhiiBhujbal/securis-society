import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../controllers/parking_controller.dart';
import '../../models/parking_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class BookParkingScreen extends StatefulWidget {
  const BookParkingScreen({super.key});

  @override
  State<BookParkingScreen> createState() => _BookParkingScreenState();
}

class _BookParkingScreenState extends State<BookParkingScreen> {
  final controller = Get.find<ParkingController>();
  final formKey = GlobalKey<FormState>();
  final vehicleNumberController = TextEditingController();
  final purposeController = TextEditingController();

  // ✅ Use slot ID instead of the whole object
  int? selectedSlotId;
  DateTime selectedDate = DateTime.now();
  TimeOfDay startTime = TimeOfDay.now();
  TimeOfDay endTime =
  TimeOfDay.fromDateTime(DateTime.now().add(const Duration(hours: 2)));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSlots();
    });
  }

  Future<void> _loadSlots() async {
    await controller.fetchVisitorSlots();
    // Reset selection when slots change
    setState(() {
      selectedSlotId = null;
    });
  }

  @override
  void dispose() {
    vehicleNumberController.dispose();
    purposeController.dispose();
    super.dispose();
  }

  // All slots
  List<ParkingSlotModel> get availableSlots {
    return controller.slots;
  }

  // ─── Date & Time Pickers ────────────────────────────────────────
  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => selectedDate = picked);
  }

  Future<void> _selectStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: startTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => startTime = picked);
  }

  Future<void> _selectEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: endTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => endTime = picked);
  }

  String _formatTimeOfDay(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  String _formatTimeOfDayDisplay(TimeOfDay time) {
    final period = time.hour >= 12 ? 'PM' : 'AM';
    final displayHour = time.hour > 12 ? time.hour - 12 : (time.hour == 0 ? 12 : time.hour);
    return '$displayHour:${time.minute.toString().padLeft(2, '0')} $period';
  }

  Future<void> _submit() async {
    if (!formKey.currentState!.validate()) return;
    if (selectedSlotId == null) {
      AppHelpers.showError('Please select a parking slot');
      return;
    }

    // Find the selected slot from the list
    final selectedSlot = controller.slots.firstWhere(
          (slot) => slot.id == selectedSlotId,
      orElse: () => throw Exception('Selected slot not found'),
    );

    final dateStr =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final data = <String, dynamic>{
      'slot_id': selectedSlot.id,
      'vehicle_number': vehicleNumberController.text.trim(),
      'booking_date': dateStr,
      'start_time': _formatTimeOfDay(startTime),
      'end_time': _formatTimeOfDay(endTime),
      'purpose': purposeController.text.trim(),
    };

    final success = await controller.bookSlot(data);
    if (success) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Book Parking Slot'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSlotDropdown(),
              const SizedBox(height: 16),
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
              _buildDatePicker(),
              const SizedBox(height: 16),
              _buildTimePicker(
                label: 'Start Time',
                time: startTime,
                onTap: _selectStartTime,
              ),
              const SizedBox(height: 16),
              _buildTimePicker(
                label: 'End Time',
                time: endTime,
                onTap: _selectEndTime,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Purpose (Optional)',
                hint: 'Enter purpose of booking',
                controller: purposeController,
                maxLines: 2,
                prefixIcon: const Icon(Icons.description_outlined,
                    color: AppColors.textHint),
              ),
              const SizedBox(height: 24),
              Obx(() => CustomButton(
                text: 'Book Slot',
                onPressed: _submit,
                isLoading: controller.isSubmitting.value,
                icon: Icons.check_circle_outline,
              )),
            ],
          ),
        ),
      ),
    );
  }

  // ─── SLOT DROPDOWN ────────────────────────────────────────────────
  Widget _buildSlotDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Parking Slot *',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Obx(() {
          if (controller.isLoading.value) {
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

          final slots = availableSlots;
          if (slots.isEmpty) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.pendingBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.warning.withAlpha((0.3 * 255).round()),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.pendingText,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No slots available',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.pendingText,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // ✅ Use slot id as value – unique and comparable
          return DropdownButtonFormField<int>(
            value: selectedSlotId,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: 'Select a slot',
              hintStyle: const TextStyle(color: AppColors.textHint),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            items: slots.map((slot) {
              return DropdownMenuItem<int>(
                value: slot.id, // ✅ use id
                child: Text(
                  '${slot.slotNumber}${slot.floor != null ? ' (${slot.floor})' : ''}',
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedSlotId = value;
              });
            },
            validator: (value) {
              if (value == null) return 'Please select a parking slot';
              return null;
            },
          );
        }),
      ],
    );
  }

  // ─── DATE PICKER ──────────────────────────────────────────────────
  Widget _buildDatePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Booking Date',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _selectDate,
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
                const Icon(Icons.calendar_today, size: 20, color: AppColors.primary),
                const SizedBox(width: 10),
                Text(
                  AppHelpers.formatDate(selectedDate.toIso8601String()),
                  style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
                ),
                const Spacer(),
                const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── TIME PICKER ──────────────────────────────────────────────────
  Widget _buildTimePicker({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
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
                const Icon(Icons.access_time, size: 20, color: AppColors.primary),
                const SizedBox(width: 10),
                Text(
                  _formatTimeOfDayDisplay(time),
                  style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
                ),
                const Spacer(),
                const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }
}