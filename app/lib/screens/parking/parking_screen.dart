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
                            'Parking',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.white),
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
                    const SizedBox(height: 8),
                    const Text(
                      '🅿️ Manage parking slots & bookings',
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

          // ---- Custom Capsule Tab Bar ----
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ValueListenableBuilder(
              valueListenable: _tabController.animation!,
              builder: (context, animation, child) {
                final labels = ['Slots', 'Bookings', 'Violations'];
                final icons = [
                  Icons.local_parking_outlined,
                  Icons.event_available_outlined,
                  Icons.report_outlined,
                ];
                return Row(
                  children: List.generate(3, (index) {
                    final isSelected = _tabController.index == index;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          _tabController.animateTo(index);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                              colors: [Color(0xFF0D47A1), Color(0xFF42A5F5)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            )
                                : null,
                            borderRadius: BorderRadius.circular(30),
                            border: isSelected
                                ? null
                                : Border.all(color: AppColors.divider, width: 1),
                            boxShadow: isSelected
                                ? [
                              BoxShadow(
                                color: const Color(0xFF0D47A1).withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            ]
                                : null,
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(30),
                              onTap: () {
                                _tabController.animateTo(index);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      icons[index],
                                      size: 16,
                                      color: isSelected ? Colors.white : AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      labels[index],
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                        color: isSelected ? Colors.white : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),

          // ---- Tab Content ----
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
    return ValueListenableBuilder(
      valueListenable: _tabController.animation!,
      builder: (context, animation, child) {
        if (_tabController.index == 1) {
          return FloatingActionButton.extended(
            onPressed: () => Get.to(() => const BookParkingScreen()),
            backgroundColor: const Color(0xFFFF8F00),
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

// ─── SLOTS TAB ──────────────────────────────────────────────────────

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
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ---- Slot Icon ----
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: statusColor.withOpacity(0.2)),
              ),
              child: Icon(
                _getSlotTypeIcon(slot.slotType),
                color: statusColor,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),

            // ---- Details ----
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          slot.slotNumber,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          slot.status.replaceAll('_', ' ').toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        _getSlotTypeIcon(slot.slotType),
                        color: AppColors.textSecondary,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          slot.location != null && slot.location!.isNotEmpty
                              ? '${_getSlotTypeLabel(slot.slotType)} • ${slot.location}'
                              : _getSlotTypeLabel(slot.slotType),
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
                  if (isAssigned && slot.assignedFlatNumber != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.home, size: 14, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(
                            'Flat ${slot.assignedFlatNumber}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // ---- Action Button ----
            if (!isAssigned && slot.status.toLowerCase() == 'available')
              ElevatedButton(
                onPressed: () {
                  Get.to(() => const BookParkingScreen(), arguments: slot);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8F00),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                child: const Text(
                  'Book',
                  style: TextStyle(
                    fontSize: 13,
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
            return _buildBookingCard(controller.bookings[index]);
          },
        ),
      );
    });
  }

  Widget _buildBookingCard(ParkingBookingModel booking) {
    final statusColor = booking.status == 'active'
        ? AppColors.success
        : booking.status == 'cancelled'
        ? AppColors.error
        : AppColors.warning;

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
            blurRadius: 8,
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
                            fontWeight: FontWeight.w700,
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

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: typeColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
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
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: typeColor.withOpacity(0.1),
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
                          fontWeight: FontWeight.w700,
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

// ─── CURVED HEADER CLIPPER ──────────────────────────────────────────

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


















