import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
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

// ─── SLOTS TAB – CENTERED CARD CONTENT ────────────────────────────

class _SlotsTab extends StatelessWidget {
  final ParkingController controller;
  const _SlotsTab({required this.controller});

  Color _getSlotStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'available':
        return AppColors.success;
      case 'assigned':
        return AppColors.info;
      case 'reserved':
        return AppColors.warning;
      case 'maintenance':
        return AppColors.textSecondary;
      default:
        return AppColors.textSecondary;
    }
  }

  String _getSlotTypeLabel(String? type) {
    switch (type?.toLowerCase()) {
      case 'covered':
        return 'Covered';
      case 'open':
        return 'Open';
      case 'basement':
        return 'Basement';
      case 'visitor':
        return 'Visitor';
      default:
        return type?.capitalizeFirst ?? 'Parking';
    }
  }

  IconData _getSlotTypeIcon(String? type) {
    switch (type?.toLowerCase()) {
      case 'covered':
        return Icons.garage;
      case 'open':
        return Icons.local_parking;
      case 'basement':
        return Icons.airport_shuttle;
      case 'visitor':
        return Icons.person_outline;
      default:
        return Icons.local_parking;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value && controller.slots.isEmpty) {
        return const LoadingWidget(message: 'Loading slots...');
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
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.slots.length,
          itemBuilder: (context, index) {
            return _buildSlotCard(controller.slots[index]);
          },
        ),
      );
    });
  }

  Widget _buildSlotCard(ParkingSlotModel slot) {
    final statusColor = _getSlotStatusColor(slot.status);
    final isAssigned = slot.status.toLowerCase() == 'assigned';

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: statusColor.withAlpha((0.3 * 255).round()),
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ─── LEFT – Slot Icon ─────────────────────────────────
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: statusColor.withAlpha((0.1 * 255).round()),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: statusColor.withAlpha((0.2 * 255).round()),
                  width: 1.5,
                ),
              ),
              child: Icon(
                _getSlotTypeIcon(slot.slotType),
                color: statusColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),

            // ─── MIDDLE – Slot Details ───────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Slot Number + Status (Centered with Flexible)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          slot.slotNumber,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withAlpha((0.15 * 255).round()),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          slot.status.replaceAll('_', ' ').toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Location / Type (Centered with Flexible)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _getSlotTypeIcon(slot.slotType),
                        color: AppColors.textSecondary,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          slot.location != null && slot.location!.isNotEmpty
                              ? '${_getSlotTypeLabel(slot.slotType)} • ${slot.location}'
                              : _getSlotTypeLabel(slot.slotType),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // ─── ASSIGNED FLAT – CENTERED ───────────────────
                  if (isAssigned && slot.assignedFlatNumber != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primary.withAlpha((0.3 * 255).round()),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.home,
                              size: 20, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Assigned: Flat ${slot.assignedFlatNumber}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // ─── RIGHT – Action Button ──────────────────────────
            if (!isAssigned && slot.status.toLowerCase() == 'available')
              ElevatedButton(
                onPressed: () {
                  Get.to(() => const BookParkingScreen(),
                      arguments: slot);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                child: const Text(
                  'Book',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── BOOKINGS TAB ──────────────────────────────────────────────────

class _BookingsTab extends StatelessWidget {
  final ParkingController controller;
  const _BookingsTab({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isBookingsLoading.value && controller.bookings.isEmpty) {
        return const LoadingWidget(message: 'Loading bookings...');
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
      color: Colors.white,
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
                            Expanded(
                              child: Text(
                                booking.vehicleNumber!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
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
                Flexible(
                  child: Text(
                    AppHelpers.formatDate(booking.bookingDate),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.access_time,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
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
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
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

// ─── VIOLATIONS TAB ──────────────────────────────────────────────────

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
        return const LoadingWidget(message: 'Loading violations...');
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
      color: Colors.white,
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
                    color: typeColor.withAlpha((0.1 * 255).round()),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.report_problem, color: typeColor, size: 22),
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
                            Expanded(
                              child: Text(
                                violation.vehicleNumber!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                          if (violation.slotNumber != null) ...[
                            const SizedBox(width: 12),
                            const Icon(Icons.local_parking,
                                size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                violation.slotNumber!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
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
                Expanded(
                  child: Text(
                    AppHelpers.timeAgo(violation.createdAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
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
                  errorBuilder: (ctx, error, stackTrace) => const SizedBox.shrink(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── TAB ANIMATED BUILDER ──────────────────────────────────────────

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