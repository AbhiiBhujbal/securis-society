import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../controllers/event_controller.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final controller = Get.find<EventController>();
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final venueController = TextEditingController();
  final maxParticipantsController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String selectedEventType = 'festival';
  DateTime? startDateTime;
  DateTime? endDateTime;
  File? selectedImage;
  bool isRsvpRequired = true;
  String locationType = 'personal_space';

  final List<Map<String, String>> eventTypes = const [
    {'label': 'Festival', 'value': 'festival'},
    {'label': 'AGM', 'value': 'agm'},
    {'label': 'Sports', 'value': 'sports'},
    {'label': 'Cultural', 'value': 'cultural'},
    {'label': 'Workshop', 'value': 'workshop'},
  ];

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    venueController.dispose();
    maxParticipantsController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime(bool isStart) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primary),
          ),
          child: child!,
        );
      },
    );

    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.primary),
          ),
          child: child!,
        );
      },
    );

    if (time == null) return;

    final dateTime = DateTime(
        date.year, date.month, date.day, time.hour, time.minute);

    setState(() {
      if (isStart) {
        startDateTime = dateTime;
      } else {
        endDateTime = dateTime;
      }
    });
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );

    if (image != null) {
      setState(() {
        selectedImage = File(image.path);
      });
    }
  }

  Future<void> _submitEvent() async {
    if (!formKey.currentState!.validate()) return;

    if (startDateTime == null) {
      Get.snackbar('Error', 'Please select start date & time',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(12),
          backgroundColor: AppColors.error,
          colorText: Colors.white);
      return;
    }

    if (endDateTime == null) {
      Get.snackbar('Error', 'Please select end date & time',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(12),
          backgroundColor: AppColors.error,
          colorText: Colors.white);
      return;
    }

    if (endDateTime!.isBefore(startDateTime!)) {
      Get.snackbar('Error', 'End time must be after start time',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(12),
          backgroundColor: AppColors.error,
          colorText: Colors.white);
      return;
    }

    final data = <String, String>{
      'title': titleController.text.trim(),
      'description': descriptionController.text.trim(),
      'event_type': selectedEventType,
      'venue': venueController.text.trim(),
      'start_datetime': startDateTime!.toIso8601String(),
      'end_datetime': endDateTime!.toIso8601String(),
      'is_rsvp_required': isRsvpRequired ? '1' : '0',
      'location_type': locationType,
    };

    if (maxParticipantsController.text.trim().isNotEmpty) {
      data['max_participants'] = maxParticipantsController.text.trim();
    }

    final success = await controller.createEvent(data, selectedImage);
    if (success) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ---- Curved Header ----
          ClipPath(
            clipper: _CurvedHeaderClipper(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A237E),
                    Color(0xFF0D47A1),
                    Color(0xFF1976D2),
                    Color(0xFF42A5F5),
                  ],
                  stops: [0.0, 0.3, 0.6, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Get.back(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Create Event',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '📅 Plan a community event',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---- Form Content ----
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      CustomTextField(
                        label: '📌 Title *',
                        hint: 'Event title',
                        controller: titleController,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a title';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Description
                      CustomTextField(
                        label: '📄 Description *',
                        hint: 'Describe the event...',
                        controller: descriptionController,
                        maxLines: 4,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a description';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Event Type
                      _buildEventTypeDropdown(),
                      const SizedBox(height: 16),

                      // Venue
                      CustomTextField(
                        label: '📍 Venue *',
                        hint: 'Event venue / location',
                        controller: venueController,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a venue';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Start Date & Time
                      _buildDateTimePicker('⏰ Start Date & Time', startDateTime, true),
                      const SizedBox(height: 16),

                      // End Date & Time
                      _buildDateTimePicker('⏰ End Date & Time', endDateTime, false),
                      const SizedBox(height: 16),

                      // Event Image
                      _buildImagePicker(),
                      const SizedBox(height: 16),

                      // Max Participants
                      CustomTextField(
                        label: '👥 Max Participants (Optional)',
                        hint: 'Leave empty for unlimited',
                        controller: maxParticipantsController,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 16),

                      // RSVP Toggle
                      _buildRsvpToggle(),
                      const SizedBox(height: 24),

                      // Submit Button (orange)
                      Obx(() => CustomButton(
                        text: '✅ Create Event',
                        onPressed: _submitEvent,
                        isLoading: controller.isSubmitting.value,
                        icon: Icons.event_available,
                        color: const Color(0xFFFF8F00),
                      )),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Event Type Dropdown ----
  Widget _buildEventTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '🎭 Event Type',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: selectedEventType,
          decoration: InputDecoration(
            hintText: 'Select event type',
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
          items: eventTypes
              .map((type) => DropdownMenuItem<String>(
            value: type['value'],
            child: Text(type['label']!),
          ))
              .toList(),
          onChanged: (value) {
            setState(() {
              selectedEventType = value!;
            });
          },
        ),
      ],
    );
  }

  // ---- Date/Time Picker ----
  Widget _buildDateTimePicker(
      String label, DateTime? dateTime, bool isStart) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _pickDateTime(isStart),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Text(
                  dateTime != null
                      ? DateFormat('dd MMM yyyy, hh:mm a')
                      .format(dateTime)
                      : 'Select date & time',
                  style: TextStyle(
                    fontSize: 14,
                    color: dateTime != null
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

  // ---- Image Picker ----
  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '🖼️ Event Image (Optional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (selectedImage != null)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  selectedImage!,
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: () => setState(() => selectedImage = null),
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
            onTap: _pickImage,
            child: Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_outlined,
                      color: AppColors.textSecondary, size: 36),
                  SizedBox(height: 8),
                  Text(
                    'Tap to add image',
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

  // ---- RSVP Toggle ----
  Widget _buildRsvpToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📋 RSVP Required',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Require residents to RSVP',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textHint,
              ),
            ),
          ],
        ),
        Switch(
          value: isRsvpRequired,
          onChanged: (value) => setState(() => isRsvpRequired = value),
          activeColor: AppColors.primary,
        ),
      ],
    );
  }
}

// ---- Curved Header Clipper ----
class _CurvedHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 30);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height + 10,
      size.width * 0.5,
      size.height - 15,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 20,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

