import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class PostCarpoolScreen extends StatefulWidget {
  const PostCarpoolScreen({super.key});

  @override
  State<PostCarpoolScreen> createState() => _PostCarpoolScreenState();
}

class _PostCarpoolScreenState extends State<PostCarpoolScreen> {
  final formKey = GlobalKey<FormState>();
  final fromController = TextEditingController();
  final toController = TextEditingController();
  final timeController = TextEditingController();
  final seatsController = TextEditingController();
  final vehicleTypeController = TextEditingController();
  final notesController = TextEditingController();

  String selectedType = 'offer';
  TimeOfDay? departureTime;
  final isSubmitting = false.obs;

  final List<String> allDays = const [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  final selectedDays = <String>[].obs;

  @override
  void dispose() {
    fromController.dispose();
    toController.dispose();
    timeController.dispose();
    seatsController.dispose();
    vehicleTypeController.dispose();
    notesController.dispose();
    super.dispose();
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
        departureTime = time;
        final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
        final period = time.period == DayPeriod.am ? 'AM' : 'PM';
        timeController.text =
        '$hour:${time.minute.toString().padLeft(2, '0')} $period';
      });
    }
  }

  void _toggleDay(String day) {
    if (selectedDays.contains(day)) {
      selectedDays.remove(day);
    } else {
      selectedDays.add(day);
    }
  }

  Future<void> _submit() async {
    debugPrint("========== CARPOOL SUBMIT START ==========");

    debugPrint("Checking form validation...");
    if (!formKey.currentState!.validate()) {
      debugPrint("Form validation FAILED");
      return;
    }
    debugPrint("Form validation PASSED");

    debugPrint("Selected Days: $selectedDays");
    if (selectedDays.isEmpty) {
      debugPrint("No days selected");
      AppHelpers.showError('Please select at least one day');
      return;
    }

    debugPrint("Setting loading = true");
    isSubmitting.value = true;

    debugPrint("Preparing request body...");

    final body = <String, dynamic>{
      'type': selectedType,
      'from_location': fromController.text.trim(),
      'to_location': toController.text.trim(),
      'seats_available': int.tryParse(seatsController.text.trim()) ?? 1,
      'vehicle_type': vehicleTypeController.text.trim(),
      'days': selectedDays.toList(),
      'notes': notesController.text.trim(),
    };

    debugPrint("Body after creation:");
    debugPrint(body.toString());

    debugPrint("Checking departure time...");

    if (departureTime != null) {
      final formattedTime =
          '${departureTime!.hour.toString().padLeft(2, '0')}:${departureTime!.minute.toString().padLeft(2, '0')}';

      body['departure_time'] = formattedTime;

      debugPrint("Departure Time Added: $formattedTime");
    } else {
      debugPrint("Departure Time is NULL");
    }

    debugPrint("Final Request Body:");
    debugPrint(body.toString());

    debugPrint("Calling API...");
    debugPrint("Endpoint: carpools");

    final response = await ApiClient.post(
      'marketplace/carpool',
      body: body,
    );

    debugPrint("API call completed");

    debugPrint("Raw Response:");
    debugPrint(response.toString());

    debugPrint("Setting loading = false");
    isSubmitting.value = false;

    debugPrint("Checking response success...");

    if (response['success'] == true) {
      debugPrint("SUCCESS received from API");

      // Instead of just showing a snackbar and popping, navigate to success screen
      // Replace the current route with the success screen
      Get.off(() => CarpoolSuccessScreen(data: body));

      debugPrint("Navigated to success screen");
    } else {
      debugPrint("FAILED received from API");

      debugPrint("Message: ${response['message']}");

      AppHelpers.showError(
        response['message'] ?? 'Failed to post carpool',
      );
    }

    debugPrint("========== CARPOOL SUBMIT END ==========");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Post Carpool'),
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
                label: 'From',
                hint: 'Starting location',
                controller: fromController,
                prefixIcon: const Icon(Icons.trip_origin,
                    color: AppColors.success, size: 20),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter starting location';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'To',
                hint: 'Destination',
                controller: toController,
                prefixIcon: const Icon(Icons.location_on,
                    color: AppColors.error, size: 20),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter destination';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Departure Time',
                hint: 'Select time',
                controller: timeController,
                readOnly: true,
                onTap: _pickTime,
                suffixIcon: const Icon(Icons.access_time,
                    color: AppColors.textSecondary, size: 20),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select departure time';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _buildDaysSelector(),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Seats Available',
                hint: 'Number of seats',
                controller: seatsController,
                keyboardType: TextInputType.number,
                prefixIcon: const Icon(Icons.event_seat,
                    color: AppColors.textSecondary, size: 20),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter number of seats';
                  }
                  if (int.tryParse(value.trim()) == null ||
                      int.parse(value.trim()) < 1) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Vehicle Type',
                hint: 'e.g., Car, SUV, Hatchback',
                controller: vehicleTypeController,
                prefixIcon: const Icon(Icons.directions_car,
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
                text: 'Post Carpool',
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
          'Type',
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
                onTap: () => setState(() => selectedType = 'offer'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: selectedType == 'offer'
                        ? AppColors.primary
                        : AppColors.surface,
                    borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(12)),
                    border: Border.all(
                      color: selectedType == 'offer'
                          ? AppColors.primary
                          : AppColors.divider,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.directions_car,
                        size: 18,
                        color: selectedType == 'offer'
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Offer',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: selectedType == 'offer'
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
                onTap: () => setState(() => selectedType = 'request'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: selectedType == 'request'
                        ? AppColors.primary
                        : AppColors.surface,
                    borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(12)),
                    border: Border.all(
                      color: selectedType == 'request'
                          ? AppColors.primary
                          : AppColors.divider,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.hail,
                        size: 18,
                        color: selectedType == 'request'
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Request',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: selectedType == 'request'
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

  Widget _buildDaysSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Days',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Obx(() => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: allDays.map((day) {
            final isSelected = selectedDays.contains(day);
            return GestureDetector(
              onTap: () => _toggleDay(day),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.divider,
                  ),
                ),
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        )),
      ],
    );
  }
}

// ==================== SUCCESS SCREEN (FIXED) ====================
class CarpoolSuccessScreen extends StatelessWidget {
  final Map<String, dynamic> data;

  const CarpoolSuccessScreen({super.key, required this.data});

  String _formatType(String type) {
    return type == 'offer' ? 'Offering a ride' : 'Requesting a ride';
  }

  String _formatDays(List<String> days) {
    return days.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Carpool Posted!',
        // automaticallyImplyLeading: false, // No back button
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(   // ✅ Wrap with scroll to prevent overflow
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Success icon
              Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: AppColors.success,
                    size: 80,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'Your carpool has been posted successfully!',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 32),
              // Details card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow('Type', _formatType(data['type'])),
                      const Divider(),
                      _buildDetailRow('From', data['from_location']),
                      const Divider(),
                      _buildDetailRow('To', data['to_location']),
                      const Divider(),
                      _buildDetailRow(
                        'Departure Time',
                        data['departure_time'] ?? 'Not specified',
                      ),
                      const Divider(),
                      _buildDetailRow(
                        'Days',
                        _formatDays(data['days'] as List<String>),
                      ),
                      const Divider(),
                      _buildDetailRow(
                        'Seats',
                        data['seats_available'].toString(),
                      ),
                      const Divider(),
                      _buildDetailRow('Vehicle', data['vehicle_type']),
                      if (data['notes'] != null && data['notes'].isNotEmpty) ...[
                        const Divider(),
                        _buildDetailRow('Notes', data['notes']),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24), // Spacing before button
              // Done button
              CustomButton(
                text: 'Done',
                onPressed: () {
                  // Pop the success screen, which goes back to the previous screen (marketplace)
                  Get.back();
                },
                icon: Icons.check,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}