import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';

class MeetingDetailScreen extends StatefulWidget {
  final dynamic meetingId;

  const MeetingDetailScreen({super.key, required this.meetingId});

  @override
  State<MeetingDetailScreen> createState() => _MeetingDetailScreenState();
}

class _MeetingDetailScreenState extends State<MeetingDetailScreen> {
  final isLoading = true.obs;
  final meeting = Rxn<Map<String, dynamic>>();

  @override
  void initState() {
    super.initState();
    _fetchMeetingDetail();
  }

  Future<void> _fetchMeetingDetail() async {
    isLoading.value = true;
    final response =
    await ApiClient.get('committee/meetings/${widget.meetingId}');
    if (response['success'] == true && response['data'] != null) {
      meeting.value = Map<String, dynamic>.from(response['data']);
    }
    isLoading.value = false;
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
                            'Meeting Details',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        if (ApiClient.isPrimary)
                          PopupMenuButton<String>(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            onSelected: (value) {
                              if (value == 'edit') {
                                AppHelpers.showInfo('Edit meeting coming soon');
                              } else if (value == 'minutes') {
                                _showAddMinutesDialog();
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, size: 18, color: AppColors.textPrimary),
                                    SizedBox(width: 8),
                                    Text('Edit Meeting'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'minutes',
                                child: Row(
                                  children: [
                                    Icon(Icons.note_add,
                                        size: 18, color: AppColors.textPrimary),
                                    SizedBox(width: 8),
                                    Text('Add Minutes'),
                                  ],
                                ),
                              ),
                            ],
                            child: const Icon(Icons.more_vert, color: Colors.white),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '📋 Meeting details',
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
              if (isLoading.value) {
                return const LoadingWidget(message: 'Loading meeting details...');
              }

              final data = meeting.value;
              if (data == null) {
                return const Center(
                  child: Text('Meeting not found',
                      style: TextStyle(color: AppColors.textSecondary)),
                );
              }

              return RefreshIndicator(
                onRefresh: _fetchMeetingDetail,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(data),
                      const SizedBox(height: 16),
                      _buildInfoSection(data),
                      const SizedBox(height: 16),
                      _buildAgendaSection(data),
                      if (data['minutes'] != null &&
                          data['minutes'].toString().isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildMinutesSection(data),
                      ],
                      const SizedBox(height: 16),
                      _buildAttendeesSection(data),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ---- Header Card (with left border based on type) ----
  Widget _buildHeader(Map<String, dynamic> data) {
    final title = data['title'] ?? 'Meeting';
    final type = data['meeting_type'] ?? '';
    final status = data['status'] ?? 'scheduled';

    // Border color based on type
    Color borderColor;
    switch (type.toLowerCase()) {
      case 'agm':
        borderColor = const Color(0xFF283593);
        break;
      case 'sgm':
        borderColor = const Color(0xFF2E7D32);
        break;
      case 'emergency':
        borderColor = AppColors.error;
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildTypeBadge(type),
              const Spacer(),
              StatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ---- Info Card (left border primary) ----
  Widget _buildInfoSection(Map<String, dynamic> data) {
    final date =
    AppHelpers.formatDateTime(data['meeting_date']?.toString());
    final venue = data['venue'] ?? 'Not specified';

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
          _buildInfoRow(Icons.calendar_today, '📅 Date & Time', date),
          const Divider(height: 20),
          _buildInfoRow(Icons.location_on_outlined, '📍 Venue', venue),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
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

  // ---- Agenda Card (left border warning) ----
  Widget _buildAgendaSection(Map<String, dynamic> data) {
    final agenda = data['agenda'] ?? 'No agenda provided';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.warning, width: 6),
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
          const Row(
            children: [
              Icon(Icons.list_alt, size: 18, color: AppColors.warning),
              SizedBox(width: 8),
              Text(
                '📋 Agenda',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            agenda.toString(),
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

  // ---- Minutes Card (left border success) ----
  Widget _buildMinutesSection(Map<String, dynamic> data) {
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
          const Row(
            children: [
              Icon(Icons.note_alt, size: 18, color: AppColors.success),
              SizedBox(width: 8),
              Text(
                '📝 Minutes',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            data['minutes'].toString(),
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

  // ---- Attendees Card (left border info) ----
  Widget _buildAttendeesSection(Map<String, dynamic> data) {
    final attendees = data['attendees'];
    final List<Map<String, dynamic>> attendeeList = attendees is List
        ? attendees
        .map((e) => Map<String, dynamic>.from(e))
        .toList()
        : [];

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
          Row(
            children: [
              const Icon(Icons.people_outline,
                  size: 18, color: AppColors.info),
              const SizedBox(width: 8),
              const Text(
                '👥 Attendees',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${attendeeList.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (attendeeList.isEmpty)
            const Text(
              'No attendees recorded',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            )
          else
            ...attendeeList.map((attendee) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primaryLight,
                    child: Text(
                      (attendee['name'] ?? '?')[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          attendee['name'] ?? 'Unknown',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (attendee['flat_number'] != null)
                          Text(
                            attendee['flat_number'],
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            )),
        ],
      ),
    );
  }

  // ---- Type Badge (pill) ----
  Widget _buildTypeBadge(String type) {
    Color bgColor;
    Color textColor;
    switch (type.toLowerCase()) {
      case 'agm':
        bgColor = AppColors.primaryLight;
        textColor = AppColors.primaryDark;
        break;
      case 'sgm':
        bgColor = const Color(0xFFE8F5E9);
        textColor = const Color(0xFF2E7D32);
        break;
      case 'emergency':
        bgColor = AppColors.rejectedBg;
        textColor = AppColors.rejectedText;
        break;
      default:
        bgColor = const Color(0xFFFFF3E0);
        textColor = const Color(0xFFE65100);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        type.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  // ---- Add Minutes Dialog ----
  void _showAddMinutesDialog() {
    final minutesController = TextEditingController();

    Get.defaultDialog(
      title: 'Add Meeting Minutes',
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: TextField(
          controller: minutesController,
          maxLines: 6,
          decoration: InputDecoration(
            hintText: 'Enter meeting minutes...',
            hintStyle: const TextStyle(color: AppColors.textHint),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      textConfirm: 'Save',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.primary,
      onConfirm: () async {
        if (minutesController.text.trim().isEmpty) {
          AppHelpers.showError('Please enter minutes');
          return;
        }
        Get.back();
        final response = await ApiClient.put(
          'committee/meetings/${widget.meetingId}/minutes',
          body: {'minutes': minutesController.text.trim()},
        );
        if (response['success'] == true) {
          AppHelpers.showSuccess('Minutes saved');
          _fetchMeetingDetail();
        } else {
          AppHelpers.showError(
              response['message'] ?? 'Failed to save minutes');
        }
        minutesController.dispose();
      },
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














