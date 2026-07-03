import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/facility_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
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
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'My Bookings'),
      body: Obx(() {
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
                bookingDate.day == now.day &&
                    bookingDate.month == now.month &&
                    bookingDate.year == now.year) {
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
                  _buildSectionHeader('Upcoming', upcoming.length),
                  const SizedBox(height: 8),
                  ...upcoming.map((b) => _buildBookingCard(b)),
                ],
                if (past.isNotEmpty) ...[
                  if (upcoming.isNotEmpty) const SizedBox(height: 20),
                  _buildSectionHeader('Past', past.length),
                  const SizedBox(height: 8),
                  ...past.map((b) => _buildBookingCard(b)),
                ],
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSectionHeader(String title, int count) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(10),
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
    );
  }

  Widget _buildBookingCard(Map<String, dynamic> booking) {
    final facilityName = booking['facility_name'] ?? 'Facility';
    final date = booking['date'];
    final startTime = booking['start_time'];
    final endTime = booking['end_time'];
    final status = booking['status'] ?? 'pending';
    final purpose = booking['purpose'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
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
