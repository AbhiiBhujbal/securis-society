import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class ScheduleMeetingScreen extends StatefulWidget {
  const ScheduleMeetingScreen({super.key});

  @override
  State<ScheduleMeetingScreen> createState() => _ScheduleMeetingScreenState();
}

class _ScheduleMeetingScreenState extends State<ScheduleMeetingScreen> {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final venueController = TextEditingController();
  final agendaController = TextEditingController();
  final dateController = TextEditingController();

  String selectedType = 'committee';
  DateTime? selectedDateTime;
  final isSubmitting = false.obs;

  final List<Map<String, String>> meetingTypes = const [
    {'label': 'AGM', 'value': 'agm'},
    {'label': 'SGM', 'value': 'sgm'},
    {'label': 'Committee', 'value': 'committee'},
    {'label': 'Emergency', 'value': 'emergency'},
  ];

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    venueController.dispose();
    agendaController.dispose();
    dateController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );

    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );

    if (time == null) return;

    setState(() {
      selectedDateTime = DateTime(
        date.year, date.month, date.day, time.hour, time.minute);
      dateController.text =
          DateFormat('dd MMM yyyy, hh:mm a').format(selectedDateTime!);
    });
  }

  Future<void> _submit() async {
    if (!formKey.currentState!.validate()) return;
    if (selectedDateTime == null) {
      AppHelpers.showError('Please select date and time');
      return;
    }

    isSubmitting.value = true;

    final response = await ApiClient.post('committee/meetings', body: {
      'title': titleController.text.trim(),
      'description': descriptionController.text.trim(),
      'meeting_type': selectedType,
      'meeting_date': selectedDateTime!.toIso8601String(),
      'venue': venueController.text.trim(),
      'agenda': agendaController.text.trim(),
    });

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Meeting scheduled successfully');
      Get.back();
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to schedule meeting');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Schedule Meeting'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomTextField(
                label: 'Title',
                hint: 'Meeting title',
                controller: titleController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Description',
                hint: 'Brief description (optional)',
                controller: descriptionController,
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              _buildMeetingTypeDropdown(),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Date & Time',
                hint: 'Select date and time',
                controller: dateController,
                readOnly: true,
                onTap: _pickDateTime,
                suffixIcon: const Icon(Icons.calendar_today,
                    color: AppColors.textSecondary, size: 20),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select date and time';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Venue',
                hint: 'Meeting venue / location',
                controller: venueController,
                prefixIcon: const Icon(Icons.location_on_outlined,
                    color: AppColors.textSecondary, size: 20),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a venue';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Agenda',
                hint: 'List meeting agenda items...',
                controller: agendaController,
                maxLines: 5,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter the agenda';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              Obx(() => CustomButton(
                    text: 'Schedule Meeting',
                    onPressed: _submit,
                    isLoading: isSubmitting.value,
                    icon: Icons.event_available,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeetingTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Meeting Type',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: selectedType,
          decoration: InputDecoration(
            hintText: 'Select meeting type',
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
          items: meetingTypes
              .map((t) => DropdownMenuItem<String>(
                    value: t['value'],
                    child: Text(t['label']!),
                  ))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => selectedType = value);
            }
          },
        ),
      ],
    );
  }
}
