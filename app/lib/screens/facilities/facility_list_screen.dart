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
                        const SizedBox(width: 4),
                        const Text(
                          'Facilities',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.bookmark_outline, color: Colors.white),
                          onPressed: () => Get.to(() => MyBookingsScreen()),
                          tooltip: 'My Bookings',
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '🏟️ Book community facilities',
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

          // ---- Facility Grid ----
          Expanded(
            child: Obx(() {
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
          ),
        ],
      ),
    );
  }

  // ---- Modern Facility Card with left border ----
  Widget _buildFacilityCard(Map<String, dynamic> facility) {
    final name = facility['name'] ?? 'Facility';
    final capacity = facility['capacity'];
    final imageUrl = facility['image_url'];
    final isAvailable = facility['is_available'] ?? true;
    final hasSmartLock = facility['has_smart_lock'] == true;
    final hasAccess = facility['has_access'] ?? true;

    IconData facilityIcon;
    Color borderColor;

    // Determine icon and border color based on facility name
    switch (name.toString().toLowerCase()) {
      case 'gym':
      case 'gymnasium':
        facilityIcon = Icons.fitness_center;
        borderColor = const Color(0xFF1565C0); // Blue
        break;
      case 'swimming pool':
      case 'pool':
        facilityIcon = Icons.pool;
        borderColor = const Color(0xFF00838F); // Teal
        break;
      case 'tennis court':
      case 'badminton court':
        facilityIcon = Icons.sports_tennis;
        borderColor = const Color(0xFF2E7D32); // Green
        break;
      case 'clubhouse':
      case 'community hall':
      case 'hall':
        facilityIcon = Icons.meeting_room;
        borderColor = const Color(0xFF6A1B9A); // Purple
        break;
      case 'garden':
      case 'park':
        facilityIcon = Icons.park;
        borderColor = const Color(0xFF2E7D32); // Green
        break;
      case 'parking':
        facilityIcon = Icons.local_parking;
        borderColor = const Color(0xFFE65100); // Orange
        break;
      default:
        facilityIcon = Icons.domain;
        borderColor = AppColors.primary;
    }

    return Container(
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
            // Image / Placeholder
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
            // Info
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
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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

  // ---- Placeholder ----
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















