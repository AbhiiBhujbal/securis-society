import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/facility_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';

class MyBookingsScreen extends StatelessWidget {
  MyBookingsScreen({super.key});

  final controller = Get.find<FacilityController>();

  @override
  Widget build(BuildContext context) {
    controller.fetchMyBookings();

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
                child: Row(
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
                        'My Bookings',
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
              ),
            ),
          ),

          // ---- Main Content ----
          Expanded(
            child: Obx(() {
              if (controller.isBookingsLoading.value &&
                  controller.myBookings.isEmpty) {
                return const LoadingWidget(message: 'Loading bookings...');
              }

              if (controller.myBookings.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.bookmark_border,
                  title: 'No Bookings',
                  subtitle: 'Your facility bookings will appear here',
                  buttonText: 'Refresh',
                  onButtonPressed: () => controller.refreshBookings(),
                );
              }

              final now = DateTime.now();
              final upcoming = <Map<String, dynamic>>[];
              final past = <Map<String, dynamic>>[];

              for (final booking in controller.myBookings) {
                final dateStr = booking['date'] ?? '';
                try {
                  final bookingDate = DateTime.parse(dateStr);
                  if (bookingDate.isAfter(now) ||
                      (bookingDate.day == now.day &&
                          bookingDate.month == now.month &&
                          bookingDate.year == now.year)) {
                    upcoming.add(booking);
                  } else {
                    past.add(booking);
                  }
                } catch (_) {
                  past.add(booking);
                }
              }

              return RefreshIndicator(
                onRefresh: () => controller.refreshBookings(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (upcoming.isNotEmpty) ...[
                        _buildSectionHeader('📅 Upcoming', upcoming.length),
                        const SizedBox(height: 8),
                        ...upcoming.map((b) => _buildBookingCard(b)),
                      ],
                      if (past.isNotEmpty) ...[
                        if (upcoming.isNotEmpty) const SizedBox(height: 20),
                        _buildSectionHeader('⏳ Past', past.length),
                        const SizedBox(height: 8),
                        ...past.map((b) => _buildBookingCard(b)),
                      ],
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

  // ---- Section Header ----
  Widget _buildSectionHeader(String title, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              count.toString(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Modern Booking Card with left border ----
  Widget _buildBookingCard(Map<String, dynamic> booking) {
    final facilityName = booking['facility_name'] ?? 'Facility';
    final date = booking['date'];
    final startTime = booking['start_time'];
    final endTime = booking['end_time'];
    final status = booking['status'] ?? 'pending';
    final purpose = booking['purpose'];

    // Determine border color based on status
    Color statusColor;
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'active':
        statusColor = AppColors.success;
        break;
      case 'pending':
        statusColor = AppColors.warning;
        break;
      case 'cancelled':
      case 'rejected':
        statusColor = AppColors.error;
        break;
      default:
        statusColor = AppColors.textSecondary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: statusColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    facilityName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                StatusBadge(status: status),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  AppHelpers.formatDate(date),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 16),
                if (startTime != null && endTime != null) ...[
                  const Icon(Icons.access_time,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    '${AppHelpers.formatTime(startTime)} - ${AppHelpers.formatTime(endTime)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
            if (purpose != null && purpose.toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notes,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      purpose,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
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








