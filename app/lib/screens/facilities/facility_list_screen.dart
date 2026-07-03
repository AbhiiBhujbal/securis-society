import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/facility_controller.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import 'booking_screen.dart';
import 'my_bookings_screen.dart';

class FacilityListScreen extends StatelessWidget {
  FacilityListScreen({super.key});

  final controller = Get.put(FacilityController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Facilities',
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_outline),
            onPressed: () => Get.to(() => MyBookingsScreen()),
            tooltip: 'My Bookings',
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.facilities.isEmpty) {
          return const LoadingWidget(message: 'Loading facilities...');
        }

        if (controller.facilities.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.sports_tennis_outlined,
            title: 'No Facilities',
            subtitle: 'Community facilities will appear here',
            buttonText: 'Refresh',
            onButtonPressed: () => controller.refreshFacilities(),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.refreshFacilities(),
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.75,
            ),
            itemCount: controller.facilities.length,
            itemBuilder: (context, index) {
              final facility = controller.facilities[index];
              return _buildFacilityCard(facility);
            },
          ),
        );
      }),
    );
  }

  Widget _buildFacilityCard(Map<String, dynamic> facility) {
    final name = facility['name'] ?? 'Facility';
    final capacity = facility['capacity'];
    final imageUrl = facility['image_url'];
    final isAvailable = facility['is_available'] ?? true;
    final hasSmartLock = facility['has_smart_lock'] == true;
    final hasAccess = facility['has_access'] ?? true;

    IconData facilityIcon;
    switch (name.toString().toLowerCase()) {
      case 'gym':
      case 'gymnasium':
        facilityIcon = Icons.fitness_center;
        break;
      case 'swimming pool':
      case 'pool':
        facilityIcon = Icons.pool;
        break;
      case 'tennis court':
      case 'badminton court':
        facilityIcon = Icons.sports_tennis;
        break;
      case 'clubhouse':
      case 'community hall':
      case 'hall':
        facilityIcon = Icons.meeting_room;
        break;
      case 'garden':
      case 'park':
        facilityIcon = Icons.park;
        break;
      case 'parking':
        facilityIcon = Icons.local_parking;
        break;
      default:
        facilityIcon = Icons.domain;
    }

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isAvailable
            ? () {
                controller.selectFacility(facility);
                Get.to(() => BookingScreen());
              }
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: imageUrl != null && imageUrl.toString().isNotEmpty
                  ? Image.network(
                      imageUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _buildPlaceholder(facilityIcon),
                    )
                  : _buildPlaceholder(facilityIcon),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    if (capacity != null)
                      Row(
                        children: [
                          const Icon(Icons.people_outline,
                              size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            'Capacity: $capacity',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    if (hasSmartLock) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.lock, size: 12, color: hasAccess ? AppColors.success : Colors.orange),
                          const SizedBox(width: 4),
                          Text(
                            hasAccess ? 'Smart Lock' : 'No Access',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: hasAccess ? AppColors.success : Colors.orange,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (!isAvailable) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.rejectedBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'UNAVAILABLE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.rejectedText,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder(IconData icon) {
    return Container(
      width: double.infinity,
      color: AppColors.primaryLight.withOpacity(0.3),
      child: Icon(
        icon,
        size: 48,
        color: AppColors.primary.withOpacity(0.5),
      ),
    );
  }
}
