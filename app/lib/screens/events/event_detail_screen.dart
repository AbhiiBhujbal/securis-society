import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:xrda3_society/api/api_config.dart';
import '../../controllers/event_controller.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/loading_widget.dart';

class EventDetailScreen extends StatelessWidget {
  final int eventId;

  EventDetailScreen({super.key, required this.eventId});

  final controller = Get.find<EventController>();
  final guestCountController = TextEditingController(text: '0');

  @override
  Widget build(BuildContext context) {
    controller.getEventDetail(eventId);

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
                            'Event Details',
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
                      '📅 Event information',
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

          // ---- Main Content ----
          Expanded(
            child: Obx(() {
              if (controller.isDetailLoading.value) {
                return const LoadingWidget(message: 'Loading event...');
              }

              final event = controller.selectedEvent.value;
              if (event == null) {
                return const Center(
                  child: Text('Event not found',
                      style: TextStyle(color: AppColors.textSecondary)),
                );
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroImage(event),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeaderSection(event),
                          const SizedBox(height: 16),
                          _buildDetailsCard(event),
                          const SizedBox(height: 16),
                          _buildDescriptionCard(event),
                          const SizedBox(height: 16),
                          _buildRsvpSummaryCard(event),
                          const SizedBox(height: 16),
                          _buildRsvpButtons(event),
                          const SizedBox(height: 16),
                          _buildAttendeeList(event),
                          if (ApiClient.isPrimary &&
                              event.status != 'cancelled') ...[
                            const SizedBox(height: 24),
                            _buildCancelButton(event),
                          ],
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ---- Hero Image ----
  Widget _buildHeroImage(dynamic event) {
    return SizedBox(
      height: 220,
      width: double.infinity,
      child: event.image != null && event.image!.isNotEmpty
          ? Image.network(
        '${ApiConfig.imageBaseUrl}${event.image!}',
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildPlaceholderImage(),
      )
          : _buildPlaceholderImage(),
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      color: AppColors.primaryLight,
      child: const Center(
        child: Icon(Icons.event, size: 64, color: AppColors.primary),
      ),
    );
  }

  // ---- Header Section ----
  Widget _buildHeaderSection(dynamic event) {
    // Determine border color from event type
    Color borderColor;
    switch (event.eventType?.toLowerCase()) {
      case 'festival':
        borderColor = const Color(0xFFE65100);
        break;
      case 'agm':
        borderColor = const Color(0xFF283593);
        break;
      case 'sports':
        borderColor = const Color(0xFF2E7D32);
        break;
      case 'cultural':
        borderColor = const Color(0xFFC62828);
        break;
      case 'workshop':
        borderColor = const Color(0xFF1565C0);
        break;
      default:
        borderColor = AppColors.primary;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: borderColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              event.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(status: event.status ?? 'upcoming', fontSize: 12),
        ],
      ),
    );
  }

  // ---- Details Card ----
  Widget _buildDetailsCard(dynamic event) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.primary, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _detailRow(Icons.category_outlined, '🎭 Type',
              event.eventType?.toString().capitalizeFirst ?? 'General'),
          const Divider(height: 20),
          _detailRow(Icons.location_on_outlined, '📍 Venue',
              event.venue ?? 'TBA'),
          const Divider(height: 20),
          _detailRow(Icons.calendar_today_outlined, '📅 Starts',
              AppHelpers.formatDateTime(event.startDatetime)),
          const Divider(height: 20),
          _detailRow(Icons.event_available_outlined, '⏰ Ends',
              AppHelpers.formatDateTime(event.endDatetime)),
          if (event.maxParticipants != null) ...[
            const Divider(height: 20),
            _detailRow(Icons.people_outline, '👥 Max Participants',
                '${event.maxParticipants}'),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---- Description Card ----
  Widget _buildDescriptionCard(dynamic event) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.primary, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📝 Description',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            event.description ?? 'No description provided',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ---- RSVP Summary Card ----
  Widget _buildRsvpSummaryCard(dynamic event) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.success, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📊 RSVP Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _rsvpCountTile(
                  'Going',
                  event.goingCount,
                  AppColors.success,
                  Icons.check_circle_outline,
                ),
              ),
              Expanded(
                child: _rsvpCountTile(
                  'Maybe',
                  event.maybeCount,
                  AppColors.warning,
                  Icons.help_outline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rsvpCountTile(
      String label, int count, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // ---- RSVP Buttons ----
  Widget _buildRsvpButtons(dynamic event) {
    if (event.status == 'cancelled') {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.primary, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '✍️ Your RSVP',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Guest Count:',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 80,
                child: TextField(
                  controller: guestCountController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                      const BorderSide(color: AppColors.divider),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                      const BorderSide(color: AppColors.divider),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Obx(() {
            final currentRsvp = controller.userRsvpStatus.value;
            return Row(
              children: [
                Expanded(
                  child: _rsvpButton(
                    'Going',
                    Icons.check_circle,
                    AppColors.success,
                    currentRsvp == 'going',
                        () => _submitRsvp('going'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _rsvpButton(
                    'Maybe',
                    Icons.help,
                    AppColors.warning,
                    currentRsvp == 'maybe',
                        () => _submitRsvp('maybe'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _rsvpButton(
                    'Not Going',
                    Icons.cancel,
                    AppColors.error,
                    currentRsvp == 'not_going',
                        () => _submitRsvp('not_going'),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _rsvpButton(String label, IconData icon, Color color,
      bool isSelected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : AppColors.divider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? color : AppColors.textHint,
                size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight:
                isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? color : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submitRsvp(String status) {
    final guestCount =
        int.tryParse(guestCountController.text.trim()) ?? 0;
    controller.submitRsvp(eventId, status, guestCount);
  }

  // ---- Attendee List ----
  Widget _buildAttendeeList(dynamic event) {
    final attendees = controller.attendees;
    if (attendees.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.info, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '👥 Attendees (${attendees.length})',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: attendees.length > 10 ? 10 : attendees.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final attendee = attendees[index];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    (attendee.name ?? 'U')[0].toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                title: Text(
                  attendee.name ?? 'Unknown',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  attendee.flatNumber ?? '',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: _rsvpStatusIcon(attendee.status),
              );
            },
          ),
          if (attendees.length > 10) ...[
            const SizedBox(height: 8),
            Center(
              child: Text(
                '+${attendees.length - 10} more',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _rsvpStatusIcon(String? status) {
    switch (status) {
      case 'going':
        return const Icon(Icons.check_circle,
            color: AppColors.success, size: 20);
      case 'maybe':
        return const Icon(Icons.help, color: AppColors.warning, size: 20);
      case 'not_going':
        return const Icon(Icons.cancel, color: AppColors.error, size: 20);
      default:
        return const SizedBox.shrink();
    }
  }

  // ---- Cancel Button ----
  Widget _buildCancelButton(dynamic event) {
    return Obx(() => CustomButton(
      text: '❌ Cancel Event',
      onPressed: () => _confirmCancel(),
      isLoading: controller.isSubmitting.value,
      color: AppColors.error,
      icon: Icons.cancel_outlined,
    ));
  }

  void _confirmCancel() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Cancel Event'),
        content:
        const Text('Are you sure you want to cancel this event?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.cancelEvent(eventId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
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


