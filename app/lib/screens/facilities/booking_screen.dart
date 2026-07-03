import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/facility_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/loading_widget.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final controller = Get.find<FacilityController>();
  final purposeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final facility = controller.selectedFacility.value;
    if (facility != null) {
      controller.getSlots(facility['id'], controller.selectedDate.value);
    }
  }

  @override
  void dispose() {
    purposeController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.selectedDate.value,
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

    if (picked != null) {
      controller.selectDate(picked);
    }
  }

  Future<void> _bookFacility() async {
    final facility = controller.selectedFacility.value;
    final slotIndex = controller.selectedSlotIndex; // ✅ Now .value not needed

    if (facility == null) return;
    if (slotIndex < 0 || slotIndex >= controller.slots.length) {
      AppHelpers.showError('Please select a time slot');
      return;
    }

    final slot = controller.slots[slotIndex];
    final date = controller.selectedDate.value;
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final data = <String, dynamic>{
      'facility_id': facility['id'],
      'booking_date': dateStr,
      'start_time': slot['start_time'],
      'end_time': slot['end_time'],
      'purpose': purposeController.text.trim(),
    };

    final success = await controller.bookFacility(data);
    if (success) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final facility = controller.selectedFacility.value;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Book ${facility?['name'] ?? 'Facility'}',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFacilityInfo(facility),
            const SizedBox(height: 16),
            _buildDatePicker(),
            const SizedBox(height: 16),
            _buildSlotsSection(), // ✅ uses GetBuilder now
            const SizedBox(height: 16),
            CustomTextField(
              label: 'Purpose (Optional)',
              hint: 'Enter purpose of booking',
              controller: purposeController,
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            Obx(() => CustomButton(
              text: 'Book Now',
              onPressed: _bookFacility,
              isLoading: controller.isBooking.value,
              icon: Icons.check_circle_outline,
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildFacilityInfo(Map<String, dynamic>? facility) {
    if (facility == null) return const SizedBox();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.domain,
                  color: AppColors.primary, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    facility['name'] ?? '',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (facility['capacity'] != null)
                    Text(
                      'Capacity: ${facility['capacity']}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Date',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Obx(() => InkWell(
          onTap: _selectDate,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today,
                    size: 20, color: AppColors.primary),
                const SizedBox(width: 10),
                Text(
                  AppHelpers.formatDate(
                      controller.selectedDate.value.toIso8601String()),
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.arrow_drop_down,
                    color: AppColors.textSecondary),
              ],
            ),
          ),
        )),
      ],
    );
  }

  // ✅ Slots section – now with GetBuilder
  Widget _buildSlotsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Available Slots',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        GetBuilder<FacilityController>(
          builder: (controller) {
            if (controller.isSlotsLoading.value) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }

            if (controller.slots.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: const Text(
                  'No slots available for selected date',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              );
            }

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 2.2,
              ),
              itemCount: controller.slots.length,
              itemBuilder: (context, index) {
                final slot = controller.slots[index];
                final isAvailable = slot['is_available'] ?? true;
                final isSelected = controller.selectedSlotIndex == index; // value not needed
                final startTime = slot['start_time'] ?? '';
                final endTime = slot['end_time'] ?? '';

                return GestureDetector(
                  onTap: isAvailable
                      ? () {
                    print('Slot $index tapped!');
                    controller.selectSlot(index);
                  }
                      : null,
                  child: Container(
                    decoration: BoxDecoration(
                      color: !isAvailable
                          ? Colors.grey.shade200
                          : isSelected
                          ? AppColors.primary
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: !isAvailable
                            ? Colors.grey.shade300
                            : isSelected
                            ? AppColors.primary
                            : AppColors.divider,
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${AppHelpers.formatTime(startTime)}\n${AppHelpers.formatTime(endTime)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: !isAvailable
                              ? AppColors.textHint
                              : isSelected
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}