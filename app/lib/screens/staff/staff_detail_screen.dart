import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:xrda3_society/api/api_config.dart';
import '../../api/api_client.dart';
import '../../controllers/staff_controller.dart';
import '../../models/staff_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';
import 'staff_attendance_screen.dart';

class StaffDetailScreen extends StatelessWidget {
  final StaffModel staff;

  const StaffDetailScreen({super.key, required this.staff});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<StaffController>();
    final bool isAdmin = ApiClient.isPrimary;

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
                            'Staff Details',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.calendar_month, color: Colors.white),
                          onPressed: () => Get.to(() => StaffAttendanceScreen(staff: staff)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '👤 Staff profile',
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

          // ---- Content (scrollable) ----
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderCard(),
                  const SizedBox(height: 20),
                  _buildInfoSection(),
                  const SizedBox(height: 20),
                  _buildIdProofSection(),
                  const SizedBox(height: 20),
                  _buildAssignedFlatsSection(),
                  const SizedBox(height: 20),
                  _buildAttendanceSection(controller),
                  const SizedBox(height: 24),
                  _buildActionButtons(controller, isAdmin, context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ========== Header Card ==========
  Widget _buildHeaderCard() {
    String photo = (staff.photo ?? '').trim();
    photo = photo.replaceAll(r'\/', '/');
    if (photo.startsWith('/community/')) {
      photo = photo.replaceFirst('/community', '');
    }
    if (photo.isNotEmpty && !photo.startsWith('http')) {
      photo = "${ApiConfig.imageBaseUrl}$photo";
    }

    final hasImage = photo.isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D47A1), Color(0xFF42A5F5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 44,
            backgroundColor: Colors.white.withOpacity(0.2),
            backgroundImage: hasImage ? NetworkImage(photo) : null,
            child: !hasImage
                ? Text(
              staff.name.isNotEmpty ? staff.name[0].toUpperCase() : '?',
              style: const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            )
                : null,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  staff.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (staff.isVerified) ...[
                const SizedBox(width: 8),
                const Icon(Icons.verified, color: Colors.white, size: 22),
              ],
            ],
          ),
          if (staff.phone != null && staff.phone!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              staff.phone!,
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withOpacity(0.85),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  (staff.staffType ?? 'other')
                      .replaceAll('_', ' ')
                      .capitalizeFirst!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: staff.status),
            ],
          ),
        ],
      ),
    );
  }

  // ========== Info Section ==========
  Widget _buildInfoSection() {
    return _buildCard(
      title: '📋 Staff Information',
      children: [
        _buildInfoRow(Icons.person_outline, 'Name', staff.name),
        if (staff.phone != null)
          _buildInfoRow(Icons.phone_outlined, 'Phone', staff.phone!),
        _buildInfoRow(
          Icons.badge_outlined,
          'Type',
          (staff.staffType ?? 'other').replaceAll('_', ' ').capitalizeFirst!,
        ),
        _buildInfoRow(
          Icons.verified_user_outlined,
          'Verified',
          staff.isVerified ? 'Yes' : 'No',
        ),
        _buildInfoRow(
          Icons.circle,
          'Status',
          staff.status.capitalizeFirst!,
        ),
        if (staff.address != null && staff.address!.isNotEmpty)
          _buildInfoRow(Icons.location_on_outlined, 'Address', staff.address!),
        if (staff.createdAt != null)
          _buildInfoRow(Icons.calendar_today_outlined, 'Registered',
              AppHelpers.formatDate(staff.createdAt)),
      ],
    );
  }

  // ========== ID Proof Section ==========
  Widget _buildIdProofSection() {
    if (staff.idProofType == null && staff.idProofNumber == null) {
      return const SizedBox.shrink();
    }
    return _buildCard(
      title: '🪪 ID Proof Details',
      children: [
        if (staff.idProofType != null)
          _buildInfoRow(Icons.credit_card_outlined, 'ID Type',
              staff.idProofType!.replaceAll('_', ' ').capitalizeFirst!),
        if (staff.idProofNumber != null)
          _buildInfoRow(Icons.numbers, 'ID Number', staff.idProofNumber!),
        if (staff.idProofImage != null) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              staff.idProofImage!,
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 100,
                color: Colors.grey.shade200,
                child: const Center(
                  child: Icon(Icons.broken_image_outlined,
                      color: AppColors.textHint),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ========== Assigned Flats ==========
  Widget _buildAssignedFlatsSection() {
    if (staff.assignments.isEmpty) {
      return _buildCard(
        title: '🏢 Assigned Flats',
        children: [
          Center(
            child: Text(
              'Not assigned to any flat',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textHint,
              ),
            ),
          ),
        ],
      );
    }

    return _buildCard(
      title: '🏢 Assigned Flats',
      children: staff.assignments.map((assignment) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.apartment,
                    color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        if (assignment.towerName != null)
                          assignment.towerName,
                        if (assignment.flatNumber != null)
                          assignment.flatNumber,
                      ].join(' - '),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (assignment.scheduleJson != null &&
                        assignment.scheduleJson!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Schedule: ${assignment.scheduleJson}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (assignment.startDate != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'From: ${AppHelpers.formatDate(assignment.startDate)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: assignment.isActive
                      ? AppColors.approvedBg
                      : AppColors.rejectedBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  assignment.isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: assignment.isActive
                        ? AppColors.approvedText
                        : AppColors.rejectedText,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ========== Attendance Section ==========
  Widget _buildAttendanceSection(StaffController controller) {
    return _buildCard(
      title: '📊 Attendance (Last 30 Days)',
      action: TextButton(
        onPressed: () => Get.to(() => StaffAttendanceScreen(staff: staff)),
        child: const Text('View All'),
      ),
      children: [
        Obx(() {
          if (controller.isAttendanceLoading.value) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            );
          }

          final records = controller.attendanceList;
          if (records.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'No attendance records',
                  style: TextStyle(
                    color: AppColors.textHint,
                    fontSize: 14,
                  ),
                ),
              ),
            );
          }

          final present = records.where((r) => r.status == 'present').length;
          final absent = records.where((r) => r.status == 'absent').length;
          final halfDay = records.where((r) => r.status == 'half_day').length;

          return Column(
            children: [
              Row(
                children: [
                  _buildStatCard('Present', present, AppColors.success),
                  const SizedBox(width: 8),
                  _buildStatCard('Absent', absent, AppColors.error),
                  const SizedBox(width: 8),
                  _buildStatCard('Half Day', halfDay, AppColors.warning),
                ],
              ),
              const SizedBox(height: 12),
              ...records.take(5).map((record) => _buildAttendanceRow(record)),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildStatCard(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Attendance Row (unchanged logic) ----
  Widget _buildAttendanceRow(StaffAttendanceModel record) {
    Color statusColor;
    IconData statusIcon;
    switch (record.status.toLowerCase()) {
      case 'present':
        statusColor = AppColors.success;
        statusIcon = Icons.check_circle;
        break;
      case 'absent':
        statusColor = AppColors.error;
        statusIcon = Icons.cancel;
        break;
      case 'half_day':
        statusColor = AppColors.warning;
        statusIcon = Icons.timelapse;
        break;
      case 'leave':
        statusColor = AppColors.info;
        statusIcon = Icons.event_busy;
        break;
      default:
        statusColor = AppColors.textSecondary;
        statusIcon = Icons.help_outline;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 24,
            child: Icon(statusIcon, size: 18, color: statusColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              _formatDateOnly(record.attendanceDate),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 55,
            child: Text(
              _isValidDateTime(record.checkInTime)
                  ? _formatTimeOnly(record.checkInTime!)
                  : '--:--',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 4),
          const Text(
            '-',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 55,
            child: Text(
              _isValidDateTime(record.checkOutTime)
                  ? _formatTimeOnly(record.checkOutTime!)
                  : '--:--',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            constraints: const BoxConstraints(minWidth: 70),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              record.status.replaceAll('_', ' ').capitalizeFirst!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isValidDateTime(String? dateTime) {
    if (dateTime == null || dateTime.isEmpty) return false;
    if (dateTime.contains('0000-00-00')) return false;
    return true;
  }

  String _formatDateOnly(String? dateTime) {
    if (dateTime == null || dateTime.isEmpty) return 'N/A';
    if (dateTime.contains('0000-00-00')) return 'Invalid';
    try {
      final parts = dateTime.split(' ');
      if (parts.isNotEmpty && parts[0].contains('-')) {
        final dateParts = parts[0].split('-');
        if (dateParts.length >= 3) {
          return '${dateParts[2]}/${dateParts[1]}/${dateParts[0]}';
        }
      }
      return parts[0];
    } catch (e) {
      return dateTime;
    }
  }

  String _formatTimeOnly(String? dateTime) {
    if (dateTime == null || dateTime.isEmpty) return '--:--';
    if (dateTime.contains('0000-00-00')) return '--:--';
    try {
      final parts = dateTime.split(' ');
      if (parts.length > 1 && parts[1].contains(':')) {
        final timeParts = parts[1].split(':');
        if (timeParts.length >= 2) {
          final hour = int.parse(timeParts[0]);
          final minute = timeParts[1];
          final period = hour >= 12 ? 'PM' : 'AM';
          final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
          return '$displayHour:$minute $period';
        }
      }
      return '--:--';
    } catch (e) {
      return '--:--';
    }
  }

  // ========== Action Buttons ==========
  Widget _buildActionButtons(
      StaffController controller, bool isAdmin, BuildContext context) {
    return Obx(() {
      final isSubmitting = controller.isSubmitting.value;

      return Column(
        children: [
          // ✅ Mark Attendance button – now in ORANGE (hardcoded)
          CustomButton(
            text: 'Mark Attendance',
            icon: Icons.how_to_reg,
            color: const Color(0xFFFF8F00), // Orange
            onPressed: () => _showAttendanceDialog(controller, context),
            isLoading: isSubmitting,
          ),
          const SizedBox(height: 12),
          if (isAdmin) ...[
            Row(
              children: [
                if (!staff.isVerified)
                  Expanded(
                    child: CustomButton(
                      text: 'Verify',
                      icon: Icons.verified_outlined,
                      color: AppColors.success,
                      onPressed: isSubmitting
                          ? null
                          : () async {
                        final success =
                        await controller.verifyStaff(staff.id);
                        if (success) Get.back();
                      },
                    ),
                  ),
                if (!staff.isVerified) const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    text: 'Blacklist',
                    icon: Icons.block,
                    color: AppColors.error,
                    onPressed: isSubmitting
                        ? null
                        : () => _showBlacklistDialog(controller, context),
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    });
  }

  // ========== Dialogs ==========
  void _showAttendanceDialog(
      StaffController controller, BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF8F00), // Orange handle
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.how_to_reg, color: Color(0xFFFF8F00), size: 28),
                  const SizedBox(width: 8),
                  const Text(
                    'Mark Attendance',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Mark attendance for ${staff.name}',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              _AttendanceOption(
                label: 'Present',
                icon: Icons.check_circle,
                color: AppColors.success,
                onTap: () async {
                  Navigator.pop(context);
                  await controller.markAttendance({
                    'staff_id': staff.id,
                    'status': 'present',
                  });
                },
              ),
              _AttendanceOption(
                label: 'Absent',
                icon: Icons.cancel,
                color: AppColors.error,
                onTap: () async {
                  Navigator.pop(context);
                  await controller.markAttendance({
                    'staff_id': staff.id,
                    'status': 'absent',
                  });
                },
              ),
              _AttendanceOption(
                label: 'Half Day',
                icon: Icons.timelapse,
                color: AppColors.warning,
                onTap: () async {
                  Navigator.pop(context);
                  await controller.markAttendance({
                    'staff_id': staff.id,
                    'status': 'half_day',
                  });
                },
              ),
              _AttendanceOption(
                label: 'Leave',
                icon: Icons.event_busy,
                color: AppColors.info,
                onTap: () async {
                  Navigator.pop(context);
                  await controller.markAttendance({
                    'staff_id': staff.id,
                    'status': 'leave',
                  });
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  void _showAssignDialog(StaffController controller, BuildContext context) {
    final scheduleController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Assign to My Flat',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: scheduleController,
                decoration: InputDecoration(
                  labelText: 'Schedule (Optional)',
                  hintText: 'e.g., Mon-Sat, 8 AM - 12 PM',
                  prefixIcon: const Icon(Icons.schedule_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    final success = await controller.assignStaff({
                      'staff_id': staff.id,
                      'schedule_json': scheduleController.text.trim(),
                    });
                    if (success) {
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Assign',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showBlacklistDialog(
      StaffController controller, BuildContext context) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Blacklist Staff'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Are you sure you want to blacklist ${staff.name}?',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Reason',
                  hintText: 'Enter reason for blacklisting',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                final success = await controller.blacklistStaff(
                  staff.id,
                  reason: reasonController.text.trim(),
                );
                if (success) Get.back();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Blacklist'),
            ),
          ],
        );
      },
    );
  }

  // ========== Helper ==========
  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Reusable card widget for consistent styling
  Widget _buildCard({
    required String title,
    required List<Widget> children,
    Widget? action,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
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
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (action != null) action,
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

// ========== Attendance Option ==========
class _AttendanceOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _AttendanceOption({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color, size: 28),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: onTap,
    );
  }
}

// ========== Curved Header Clipper ==========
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












