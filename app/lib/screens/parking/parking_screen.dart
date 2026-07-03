import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/parking_controller.dart';
import '../../models/parking_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';
import 'book_parking_screen.dart';
import 'report_violation_screen.dart';

class ParkingScreen extends StatefulWidget {
  const ParkingScreen({super.key});

  @override
  State<ParkingScreen> createState() => _ParkingScreenState();
}

class _ParkingScreenState extends State<ParkingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final ParkingController _controller;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _controller = Get.put(ParkingController());

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        switch (_tabController.index) {
          case 1:
            _controller.fetchBookings();
            break;
          case 2:
            _controller.fetchViolations();
            break;
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Parking',
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              switch (_tabController.index) {
                case 0:
                  _controller.refreshSlots();
                  break;
                case 1:
                  _controller.fetchBookings();
                  break;
                case 2:
                  _controller.fetchViolations();
                  break;
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.primary,
            child: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              tabs: const [
                Tab(text: 'Slots'),
                Tab(text: 'Bookings'),
                Tab(text: 'Violations'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _SlotsTab(controller: _controller),
                _BookingsTab(controller: _controller),
                _ViolationsTab(controller: _controller),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _buildFab(),
    );
  }

  Widget _buildFab() {
    return _TabAnimatedBuilder(
      listenable: _tabController,
      builder: (context, _) {
        if (_tabController.index == 1) {
          return FloatingActionButton.extended(
            onPressed: () => Get.to(() => const BookParkingScreen()),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Book Slot'),
          );
        }
        if (_tabController.index == 2) {
          return FloatingActionButton.extended(
            onPressed: () => Get.to(() => const ReportViolationScreen()),
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.report),
            label: const Text('Report'),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

// --- Slots Tab ---
class _SlotsTab extends StatelessWidget {
  final ParkingController controller;

  const _SlotsTab({required this.controller});

  Color _getSlotStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'available':
        return AppColors.success;
      case 'occupied':
        return AppColors.error;
      case 'reserved':
        return AppColors.warning;
      case 'maintenance':
        return AppColors.textSecondary;
      default:
        return AppColors.info;
    }
  }

  IconData _getSlotTypeIcon(String? type) {
    switch (type?.toLowerCase()) {
      case 'car':
        return Icons.directions_car;
      case 'bike':
        return Icons.two_wheeler;
      case 'visitor':
        return Icons.person_outline;
      case 'ev':
        return Icons.ev_station;
      default:
        return Icons.local_parking;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value && controller.slots.isEmpty) {
        return const ShimmerLoading();
      }

      if (controller.slots.isEmpty) {
        return const EmptyStateWidget(
          icon: Icons.local_parking,
          title: 'No Parking Slots',
          subtitle: 'No parking slots found in your society',
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.refreshSlots(),
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.3,
          ),
          itemCount: controller.slots.length,
          itemBuilder: (context, index) {
            final slot = controller.slots[index];
            final statusColor = _getSlotStatusColor(slot.status);

            return Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: statusColor.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _getSlotTypeIcon(slot.slotType),
                            color: statusColor,
                            size: 20,
                          ),
                        ),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      slot.slotNumber,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      slot.status.replaceAll('_', ' ').capitalizeFirst!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: statusColor,
                      ),
                    ),
                    if (slot.flatNumber != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (slot.towerName != null) slot.towerName,
                          slot.flatNumber,
                        ].join(' - '),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      );
    });
  }
}

// --- Bookings Tab ---
class _BookingsTab extends StatelessWidget {
  final ParkingController controller;

  const _BookingsTab({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isBookingsLoading.value && controller.bookings.isEmpty) {
        return const ShimmerLoading();
      }

      if (controller.bookings.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.event_available,
          title: 'No Bookings',
          subtitle: 'You have no parking bookings',
          buttonText: 'Book a Slot',
          onButtonPressed: () => Get.to(() => const BookParkingScreen()),
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.fetchBookings(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.bookings.length,
          itemBuilder: (context, index) {
            return _buildBookingCard(controller.bookings[index], controller);
          },
        ),
      );
    });
  }

  Widget _buildBookingCard(
      ParkingBookingModel booking, ParkingController controller) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.local_parking,
                      color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (booking.slotNumber != null)
                        Text(
                          'Slot: ${booking.slotNumber}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      if (booking.vehicleNumber != null &&
                          booking.vehicleNumber!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.directions_car,
                                size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              booking.vehicleNumber!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                StatusBadge(status: booking.status),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.calendar_today,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  AppHelpers.formatDate(booking.bookingDate),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 16),
                const Icon(Icons.access_time,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  [
                    if (booking.startTime != null)
                      AppHelpers.formatTime(booking.startTime),
                    if (booking.endTime != null)
                      AppHelpers.formatTime(booking.endTime),
                  ].join(' - '),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            if (booking.purpose != null && booking.purpose!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.description_outlined,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      booking.purpose!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            if (booking.status == 'active') ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Obx(() => OutlinedButton.icon(
                      onPressed: controller.isSubmitting.value
                          ? null
                          : () => controller.cancelBooking(booking.id),
                      icon: controller.isSubmitting.value
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.error,
                              ),
                            )
                          : const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('Cancel'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// --- Violations Tab ---
class _ViolationsTab extends StatelessWidget {
  final ParkingController controller;

  const _ViolationsTab({required this.controller});

  String _getViolationTypeLabel(String? type) {
    switch (type?.toLowerCase()) {
      case 'wrong_slot':
        return 'Wrong Slot';
      case 'double_parking':
        return 'Double Parking';
      case 'blocking':
        return 'Blocking';
      case 'unauthorized':
        return 'Unauthorized';
      case 'other':
        return 'Other';
      default:
        return type?.replaceAll('_', ' ').capitalizeFirst ?? 'Unknown';
    }
  }

  Color _getViolationTypeColor(String? type) {
    switch (type?.toLowerCase()) {
      case 'wrong_slot':
        return AppColors.warning;
      case 'double_parking':
        return AppColors.error;
      case 'blocking':
        return Colors.red.shade700;
      case 'unauthorized':
        return Colors.deepOrange;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isViolationsLoading.value &&
          controller.violations.isEmpty) {
        return const ShimmerLoading();
      }

      if (controller.violations.isEmpty) {
        return const EmptyStateWidget(
          icon: Icons.gavel,
          title: 'No Violations',
          subtitle: 'No parking violations reported',
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.fetchViolations(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.violations.length,
          itemBuilder: (context, index) {
            return _buildViolationCard(controller.violations[index]);
          },
        ),
      );
    });
  }

  Widget _buildViolationCard(ParkingViolationModel violation) {
    final typeColor = _getViolationTypeColor(violation.violationType);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: typeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child:
                      Icon(Icons.report_problem, color: typeColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getViolationTypeLabel(violation.violationType),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (violation.vehicleNumber != null) ...[
                            const Icon(Icons.directions_car,
                                size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              violation.vehicleNumber!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          if (violation.slotNumber != null) ...[
                            const SizedBox(width: 12),
                            const Icon(Icons.local_parking,
                                size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              violation.slotNumber!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                StatusBadge(status: violation.status),
              ],
            ),
            if (violation.description != null &&
                violation.description!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                violation.description!,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time,
                    size: 13, color: AppColors.textHint),
                const SizedBox(width: 4),
                Text(
                  AppHelpers.timeAgo(violation.createdAt),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ),
            if (violation.photo != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  violation.photo!,
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Helper widget for listening to TabController changes
class _TabAnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext, Widget?) builder;

  const _TabAnimatedBuilder({
    required super.listenable,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return builder(context, null);
  }
}
