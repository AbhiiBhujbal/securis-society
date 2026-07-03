import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../../api/api_client.dart';
import '../../controllers/home_controller.dart';
import '../../utils/colors.dart';
import '../../utils/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';

class ResidentHome extends StatefulWidget {
  const ResidentHome({super.key});

  @override
  State<ResidentHome> createState() => _ResidentHomeState();
}

class _ResidentHomeState extends State<ResidentHome> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Timer _timeCheckTimer;
  int _currentHour = DateTime.now().hour;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    // Check every 60s if the hour changed → auto-update header theme
    _timeCheckTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      final newHour = DateTime.now().hour;
      if (newHour != _currentHour) {
        _currentHour = newHour;
        if (mounted) setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timeCheckTimer.cancel();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final HomeController controller = Get.find<HomeController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Obx(() {
            if (controller.isLoading.value &&
                controller.notices.isEmpty &&
                controller.pendingVisitors.isEmpty) {
              return const LoadingWidget(message: 'Loading dashboard...');
            }

            return RefreshIndicator(
              color: AppColors.accent,
              onRefresh: controller.refreshData,
              child: AnimationLimiter(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: AnimationConfiguration.toStaggeredList(
                    duration: const Duration(milliseconds: 400),
                    childAnimationBuilder: (widget) => SlideAnimation(
                      verticalOffset: 30,
                      child: FadeInAnimation(child: widget),
                    ),
                    children: [
                      _buildHeader(controller),
                      const SizedBox(height: 16),
                      _buildPendingVisitorsSection(controller),
                      _buildNoticesSection(controller),
                      const SizedBox(height: 12),
                      _buildQuickServices(),
                      const SizedBox(height: 16),
                      _buildQuickActionsGrid(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          }),

          // Draggable floating lock button — bottom right
          _DraggableLockButton(animController: _animController),
        ],
      ),
    );
  }

  Widget _buildHeader(HomeController controller) {
    final hour = DateTime.now().hour;
    final atmType = controller.atmosphereType.value;
    final timeTheme = (atmType == 'auto') ? _TimeTheme.forHour(hour) : _TimeTheme.forAtmosphere(atmType, hour);
    final screenHeight = MediaQuery.of(Get.context!).size.height;
    final screenWidth = MediaQuery.of(Get.context!).size.width;
    final statusBarHeight = MediaQuery.of(Get.context!).padding.top;
    final isNight = hour >= 20 || hour < 5;

    return ClipPath(
      clipper: _WaveClipper(),
      child: SizedBox(
        height: screenHeight * 0.22,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: timeTheme.gradientColors,
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Stack(
            children: [
              // Animated sky elements (no clouds)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _animController,
                  builder: (_, __) => CustomPaint(
                    painter: _SkyPainter(
                      timeTheme: timeTheme,
                      progress: _animController.value,
                    ),
                  ),
                ),
              ),

              // Half sun/moon on the right edge (night: only 20% visible)
              Positioned(
                right: isNight ? -56 : -25,
                top: statusBarHeight + 10,
                child: AnimatedBuilder(
                  animation: _animController,
                  builder: (_, __) {
                    final pulse = sin(_animController.value * pi * 2) * 0.08;
                    final moonColor = const Color(0xFFE8E0D0);
                    final sunColor = timeTheme.iconColor;
                    return Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isNight
                            ? moonColor.withOpacity(0.2 + pulse)
                            : sunColor.withOpacity(0.3 + pulse),
                        boxShadow: [
                          BoxShadow(
                            color: isNight
                                ? moonColor.withOpacity(0.1)
                                : sunColor.withOpacity(0.2),
                            blurRadius: 30,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Container(
                          width: 45,
                          height: 45,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isNight
                                ? moonColor.withOpacity(0.55)
                                : sunColor.withOpacity(0.6),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // City skyline silhouette at bottom
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: CustomPaint(
                  size: Size(screenWidth, 50),
                  painter: _SkylinePainter(
                    color: isNight
                        ? const Color(0xFF0A0A15)
                        : Colors.black.withOpacity(0.12),
                  ),
                ),
              ),

              // Atmosphere message above skyline
              if (controller.atmosphereMessage.value.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 20,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        controller.atmosphereMessage.value,
                        style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ),

              // Main content — name, greeting, society + tower info with glass bg
              Padding(
                padding: EdgeInsets.only(top: statusBarHeight + 8, left: 16, right: 70),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.08)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  controller.greeting,
                                  style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.6), fontWeight: FontWeight.w400),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  ApiClient.userName.split(' ').first,
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w300, color: Colors.white, letterSpacing: -0.3),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.apartment_rounded, size: 12, color: Colors.white.withOpacity(0.5)),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        '${ApiClient.societyName}  •  ${ApiClient.towerName} - ${ApiClient.flatNumber}',
                                        style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.55), fontWeight: FontWeight.w500),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Get.toNamed('/notifications'),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.notifications_outlined, color: Colors.white70, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // _buildUnlockDoor removed — replaced by _FloatingLockButton

  Widget _buildQuickServices() {
    final services = [
      _QA(Icons.people_rounded, 'Visitors', const Color(0xFF6366F1), () => Get.toNamed('/visitors')),
      _QA(Icons.cleaning_services_rounded, 'Domestic', const Color(0xFF10B981), () => Get.toNamed('/staff')),
      _QA(Icons.build_rounded, 'Maintenance', const Color(0xFFF59E0B), () => Get.toNamed('/bills')),
      _QA(Icons.local_parking_rounded, 'Parking', const Color(0xFF8B5CF6), () => Get.toNamed('/parking')),
      _QA(Icons.warning_rounded, 'SOS', const Color(0xFFEF4444), () => Get.toNamed('/emergency')),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Quick Services',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 90,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: services.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final s = services[i];
              final isSOS = s.label == 'SOS';
              return GestureDetector(
                onTap: s.onTap,
                child: Container(
                  width: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
                    boxShadow: const [
                      BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3)),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSOS ? const Color(0xFFFEE2E2) : AppColors.primary.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          s.icon,
                          color: isSOS ? const Color(0xFFEF4444) : AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isSOS ? const Color(0xFFEF4444) : AppColors.textPrimary,
                          letterSpacing: 0.1,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionsGrid() {
    // Excludes items already in Quick Services: Visitors, Domestic(Staff), Maintenance(Complaints), Parking, SOS
    final actions = [
      _QA(Icons.payment_rounded, 'Pay Bills', const Color(0xFF10B981), () => Get.toNamed('/bills')),
      _QA(Icons.chat_rounded, 'Community', const Color(0xFF3B82F6), () => Get.toNamed('/chat')),
      _QA(Icons.campaign_rounded, 'Notices', const Color(0xFFF59E0B), () => Get.toNamed('/notices')),
      _QA(Icons.report_problem_rounded, 'Complaints', const Color(0xFFF97316), () => Get.toNamed('/complaints')),
      _QA(Icons.store_rounded, 'Marketplace', const Color(0xFF14B8A6), () => Get.toNamed('/classifieds')),
      _QA(Icons.event_rounded, 'Events', const Color(0xFFEC4899), () => Get.toNamed('/events')),
      _QA(Icons.inventory_2_rounded, 'Packages', const Color(0xFF0EA5E9), () => Get.toNamed('/packages')),
      _QA(Icons.badge_rounded, 'Staff', const Color(0xFF64748B), () => Get.toNamed('/staff')),
      _QA(Icons.pets_rounded, 'Pets', const Color(0xFFD946EF), () => Get.toNamed('/pets')),
      _QA(Icons.handyman_rounded, 'Services', const Color(0xFF059669), () => Get.toNamed('/services')),
      _QA(Icons.directions_car_rounded, 'Carpool', const Color(0xFF0284C7), () => Get.toNamed('/carpool')),
      _QA(Icons.fitness_center_rounded, 'Facilities', const Color(0xFF7C3AED), () => Get.toNamed('/facilities')),
      _QA(Icons.groups_rounded, 'Committee', const Color(0xFF2563EB), () => Get.toNamed('/committee')),
      _QA(Icons.account_balance_rounded, 'Accounting', const Color(0xFF0D9488), () => Get.toNamed('/expenses')),
      _QA(Icons.moving_rounded, 'Move In/Out', const Color(0xFFDB2777), () => Get.toNamed('/move')),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'All Services',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.95,
            ),
            itemCount: actions.length,
            itemBuilder: (_, i) {
              final a = actions[i];
              final isSOS = a.label == 'SOS';
              final color = isSOS ? const Color(0xFFEF4444) : AppColors.primary;

              return GestureDetector(
                onTap: a.onTap,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
                    boxShadow: const [
                      BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2)),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSOS ? const Color(0xFFFEE2E2) : AppColors.primary.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(a.icon, color: color, size: 24),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        a.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isSOS ? color : AppColors.textPrimary,
                          letterSpacing: 0.1,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNoticesSection(HomeController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Notices',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              GestureDetector(
                onTap: () => Get.toNamed('/notices'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'View All',
                    style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (controller.notices.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _emptyCard(icon: Icons.campaign_outlined, message: 'No recent notices'),
          )
        else
          SizedBox(
            height: 110,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: controller.notices.length > 5 ? 5 : controller.notices.length,
              itemBuilder: (_, i) {
                final notice = controller.notices[i];
                return Container(
                  width: 260,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(color: Color(0x08000000), blurRadius: 16, offset: Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 60,
                        margin: const EdgeInsets.only(left: 0),
                        decoration: BoxDecoration(
                          color: AppColors.info,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(14),
                            bottomLeft: Radius.circular(14),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                notice['title'] ?? '',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppHelpers.timeAgo(notice['created_at']?.toString()),
                                style: const TextStyle(fontSize: 12, color: AppColors.textHint),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildPendingVisitorsSection(HomeController controller) {
    if (controller.pendingVisitors.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Pending Approvals',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${controller.pendingVisitors.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...controller.pendingVisitors.take(3).map((v) => _pendingVisitorCard(v)),
        ],
      ),
    );
  }

  Widget _pendingVisitorCard(Map<String, dynamic> visitor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(width: 4, color: AppColors.warning),
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.pendingBg,
          child: Text(
            (visitor['name']?.toString() ?? 'V')[0].toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.pendingText, fontSize: 16),
          ),
        ),
        title: Text(
          visitor['name'] ?? 'Visitor',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            visitor['purpose']?.toString() ?? visitor['type']?.toString().capitalizeFirst ?? 'Guest',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _circleActionButton(icon: Icons.close, color: AppColors.error, onTap: () => Get.toNamed('/visitors/detail', arguments: visitor)),
            const SizedBox(width: 8),
            _circleActionButton(icon: Icons.check, color: AppColors.success, onTap: () => Get.toNamed('/visitors/detail', arguments: visitor)),
          ],
        ),
      ),
    );
  }

  Widget _circleActionButton({required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }

  Widget _emptyCard({required IconData icon, required String message}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: AppTheme.cardDecoration,
      child: Column(
        children: [
          Icon(icon, size: 36, color: AppColors.textHint),
          const SizedBox(height: 10),
          Text(message, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _QA {
  final IconData icon;
  final String label;
  final Color? color; // null = use primary color
  final VoidCallback onTap;
  const _QA(this.icon, this.label, this.color, this.onTap);
}

/// Draggable floating lock button — user can move it up/down
class _DraggableLockButton extends StatefulWidget {
  final AnimationController animController;
  const _DraggableLockButton({required this.animController});

  @override
  State<_DraggableLockButton> createState() => _DraggableLockButtonState();
}

class _DraggableLockButtonState extends State<_DraggableLockButton> with SingleTickerProviderStateMixin {
  late AnimationController _tapController;
  late Animation<double> _scaleAnim;
  double _bottomOffset = 80; // initial position from bottom

  @override
  void initState() {
    super.initState();
    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.82), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.82, end: 1.08), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _tapController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _tapController.dispose();
    super.dispose();
  }

  void _onTap() async {
    _tapController.forward(from: 0);
    await Future.delayed(const Duration(milliseconds: 400));
    Get.toNamed('/access');
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final maxBottom = screenHeight - 200;
    final minBottom = 20.0;

    return Positioned(
      right: 14,
      bottom: _bottomOffset,
      child: GestureDetector(
        onVerticalDragUpdate: (details) {
          setState(() {
            _bottomOffset = (_bottomOffset - details.delta.dy).clamp(minBottom, maxBottom);
          });
        },
        onTap: _onTap,
        child: AnimatedBuilder(
          animation: Listenable.merge([widget.animController, _tapController]),
          builder: (_, __) {
            final pulse = sin(widget.animController.value * pi * 2) * 0.04;
            return Transform.scale(
              scale: _scaleAnim.value,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2838),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1B2838).withOpacity(0.4 + pulse),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: CustomPaint(
                        painter: _DoorPainter(
                          angle: sin(widget.animController.value * pi * 2) * 0.1,
                          lightColor: Colors.white,
                          frameColor: Colors.white70,
                          doorColor: Colors.white.withOpacity(0.3),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Smart\nLock',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Animated door painter — door frame with swinging door
class _DoorPainter extends CustomPainter {
  final double angle;
  final Color? lightColor;
  final Color? frameColor;
  final Color? doorColor;

  _DoorPainter({required this.angle, this.lightColor, this.frameColor, this.doorColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final dColor = doorColor ?? const Color(0xFF00875A).withOpacity(0.25);
    final fColor = frameColor ?? const Color(0xFF006644);
    final handleColor = const Color(0xFFFFD700);

    // Door frame
    final framePaint = Paint()
      ..color = fColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final frameRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.15, h * 0.08, w * 0.7, h * 0.84),
      const Radius.circular(4),
    );
    canvas.drawRRect(frameRect, framePaint);

    // Door (with perspective swing)
    canvas.save();
    canvas.translate(w * 0.15, 0); // pivot at left edge of frame

    // Simulate 3D perspective by skewing
    final doorWidth = w * 0.7;
    final perspectiveWidth = doorWidth * (1 - angle.abs() * 2); // narrows as it opens

    final doorPaint = Paint()..color = dColor;
    final doorRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, h * 0.1, perspectiveWidth, h * 0.8),
      const Radius.circular(3),
    );
    canvas.drawRRect(doorRect, doorPaint);

    // Door panel lines
    final panelPaint = Paint()
      ..color = fColor.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(perspectiveWidth * 0.15, h * 0.2),
      Offset(perspectiveWidth * 0.15, h * 0.8),
      panelPaint,
    );
    canvas.drawLine(
      Offset(perspectiveWidth * 0.85, h * 0.2),
      Offset(perspectiveWidth * 0.85, h * 0.8),
      panelPaint,
    );

    // Door handle
    final handlePaint = Paint()..color = handleColor.withOpacity(0.6);
    canvas.drawCircle(
      Offset(perspectiveWidth * 0.78, h * 0.52),
      3,
      handlePaint,
    );

    canvas.restore();

    // Light coming through (when door opens)
    if (angle > 0.02) {
      final lColor = lightColor ?? const Color(0xFFFFE066);
      final lightPaint = Paint()
        ..color = lColor.withOpacity(angle * 1.5);
      canvas.drawRect(
        Rect.fromLTWH(w * 0.15, h * 0.12, perspectiveWidth * 0.15, h * 0.76),
        lightPaint,
      );
    }

    // Arch at top
    final archPaint = Paint()
      ..color = fColor.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawArc(
      Rect.fromLTWH(w * 0.15, h * 0.0, w * 0.7, h * 0.2),
      pi,
      pi,
      false,
      archPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DoorPainter old) => old.angle != angle;
}

/// Wave curve clipper for the header bottom
class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 25);
    final cp1 = Offset(size.width * 0.25, size.height);
    final cp2 = Offset(size.width * 0.75, size.height - 35);
    final end = Offset(size.width, size.height - 12);
    path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, end.dx, end.dy);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// City skyline silhouette painter
class _SkylinePainter extends CustomPainter {
  final Color color;

  _SkylinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();
    final w = size.width;
    final h = size.height;

    path.moveTo(0, h);

    // Building silhouettes — varying heights
    final buildings = [
      [0.0, 0.55], [0.04, 0.55], [0.04, 0.7], [0.07, 0.7], [0.07, 0.4],
      [0.10, 0.4], [0.10, 0.65], [0.14, 0.65], [0.14, 0.45], [0.17, 0.45],
      [0.17, 0.6], [0.20, 0.6], [0.20, 0.3], [0.22, 0.3], [0.22, 0.25],
      [0.24, 0.25], [0.24, 0.5], [0.28, 0.5], [0.28, 0.35], [0.31, 0.35],
      [0.31, 0.6], [0.34, 0.6], [0.34, 0.45], [0.37, 0.45], [0.37, 0.55],
      [0.40, 0.55], [0.40, 0.2], [0.42, 0.2], [0.42, 0.15], // tall tower
      [0.44, 0.15], [0.44, 0.2], [0.46, 0.2], [0.46, 0.5],
      [0.49, 0.5], [0.49, 0.35], [0.52, 0.35], [0.52, 0.55],
      [0.55, 0.55], [0.55, 0.3], [0.58, 0.3], [0.58, 0.5],
      [0.61, 0.5], [0.61, 0.4], [0.64, 0.4], [0.64, 0.25],
      [0.67, 0.25], [0.67, 0.5], [0.70, 0.5], [0.70, 0.6],
      [0.73, 0.6], [0.73, 0.35], [0.76, 0.35], [0.76, 0.45],
      [0.79, 0.45], [0.79, 0.55], [0.82, 0.55], [0.82, 0.3],
      [0.84, 0.3], [0.84, 0.2], [0.86, 0.2], [0.86, 0.5], // another tower
      [0.89, 0.5], [0.89, 0.6], [0.92, 0.6], [0.92, 0.4],
      [0.95, 0.4], [0.95, 0.55], [1.0, 0.55],
    ];

    path.lineTo(0, h * buildings[0][1]);
    for (final b in buildings) {
      path.lineTo(w * b[0], h * b[1]);
    }
    path.lineTo(w, h);
    path.close();

    canvas.drawPath(path, paint);

    // Tiny lit windows
    if (color.opacity > 0.1) {
      final windowPaint = Paint()..color = const Color(0x40FFE066);
      final rng = Random(42);
      for (int i = 0; i < 25; i++) {
        final bx = rng.nextDouble() * w;
        final by = h * (0.3 + rng.nextDouble() * 0.5);
        // Only draw if within building bounds (approximate)
        if (by < h * 0.7) {
          canvas.drawRect(
            Rect.fromLTWH(bx, by, 2, 2.5),
            windowPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SkylinePainter old) => old.color != color;
}

/// Time-based theme data with atmosphere support
class _TimeTheme {
  final List<Color> gradientColors;
  final IconData icon;
  final Color iconColor;
  final String period; // morning, afternoon, evening, night, rain, heat_wave, snow, party, festival, diwali, etc.

  const _TimeTheme({
    required this.gradientColors,
    required this.icon,
    required this.iconColor,
    required this.period,
  });

  factory _TimeTheme.forHour(int hour) {
    if (hour >= 5 && hour < 12) {
      return const _TimeTheme(
        gradientColors: [Color(0xFF4A90D9), Color(0xFF74B9FF), Color(0xFFa8d8ff)],
        icon: Icons.wb_sunny_rounded, iconColor: Color(0xFFFFD93D), period: 'morning',
      );
    } else if (hour >= 12 && hour < 17) {
      return const _TimeTheme(
        gradientColors: [Color(0xFFFF8C42), Color(0xFFFFAB76), Color(0xFFFFD4A8)],
        icon: Icons.wb_sunny_rounded, iconColor: Color(0xFFFFE066), period: 'afternoon',
      );
    } else if (hour >= 17 && hour < 20) {
      return const _TimeTheme(
        gradientColors: [Color(0xFF2D3561), Color(0xFF8B5CF6), Color(0xFFE17055)],
        icon: Icons.wb_twilight_rounded, iconColor: Color(0xFFFFB088), period: 'evening',
      );
    } else {
      return const _TimeTheme(
        gradientColors: [Color(0xFF0F0C29), Color(0xFF1B1464), Color(0xFF1B2838)],
        icon: Icons.nightlight_round, iconColor: Color(0xFFE8E0D0), period: 'night',
      );
    }
  }

  factory _TimeTheme.forAtmosphere(String type, int hour) {
    switch (type) {
      case 'rain':
        return const _TimeTheme(
          gradientColors: [Color(0xFF2C3E50), Color(0xFF4A6572), Color(0xFF7B8D9E)],
          icon: Icons.water_drop_rounded, iconColor: Color(0xFF74B9FF), period: 'rain',
        );
      case 'heat_wave':
        return const _TimeTheme(
          gradientColors: [Color(0xFFFF4500), Color(0xFFFF6B35), Color(0xFFFF8C42)],
          icon: Icons.local_fire_department_rounded, iconColor: Color(0xFFFFE066), period: 'heat_wave',
        );
      case 'snow':
        return const _TimeTheme(
          gradientColors: [Color(0xFF667eea), Color(0xFF8FA8D8), Color(0xFFCFD9DF)],
          icon: Icons.ac_unit_rounded, iconColor: Colors.white, period: 'snow',
        );
      case 'party':
      case 'festival':
        return const _TimeTheme(
          gradientColors: [Color(0xFF6C3483), Color(0xFFAF7AC5), Color(0xFFF39C12)],
          icon: Icons.celebration_rounded, iconColor: Color(0xFFFFE066), period: 'party',
        );
      case 'diwali':
        return const _TimeTheme(
          gradientColors: [Color(0xFF1A0530), Color(0xFF3D1560), Color(0xFFFF8C00)],
          icon: Icons.auto_awesome_rounded, iconColor: Color(0xFFFFD700), period: 'diwali',
        );
      case 'holi':
        return const _TimeTheme(
          gradientColors: [Color(0xFFFF6B6B), Color(0xFFFF9FF3), Color(0xFF48DBFB)],
          icon: Icons.palette_rounded, iconColor: Colors.white, period: 'holi',
        );
      case 'christmas':
        return const _TimeTheme(
          gradientColors: [Color(0xFF1B4332), Color(0xFF2D6A4F), Color(0xFFC62828)],
          icon: Icons.park_rounded, iconColor: Color(0xFFFFD700), period: 'christmas',
        );
      case 'newyear':
        return const _TimeTheme(
          gradientColors: [Color(0xFF0D0221), Color(0xFF1B0A3C), Color(0xFF6C3483)],
          icon: Icons.auto_awesome_rounded, iconColor: Color(0xFFFFD700), period: 'newyear',
        );
      case 'independence_day':
        return const _TimeTheme(
          gradientColors: [Color(0xFFFF9933), Color(0xFFFFFFFF), Color(0xFF138808)],
          icon: Icons.flag_rounded, iconColor: Color(0xFF000080), period: 'independence_day',
        );
      case 'eid':
        return const _TimeTheme(
          gradientColors: [Color(0xFF0D1B2A), Color(0xFF1B3A4B), Color(0xFF065A60)],
          icon: Icons.nightlight_round, iconColor: Color(0xFFFFD700), period: 'eid',
        );
      default:
        return _TimeTheme.forHour(hour);
    }
  }
}

/// Custom painter for all animated sky/atmosphere elements
class _SkyPainter extends CustomPainter {
  final _TimeTheme timeTheme;
  final double progress;

  // Pre-computed random data for smooth rendering
  static final _rng = Random(42);
  static final _rainDrops = List.generate(60, (_) => [_rng.nextDouble(), _rng.nextDouble(), _rng.nextDouble() * 0.5 + 0.5]);
  static final _snowFlakes = List.generate(40, (_) => [_rng.nextDouble(), _rng.nextDouble(), _rng.nextDouble() * 2 + 1]);
  static final _confetti = List.generate(30, (_) => [_rng.nextDouble(), _rng.nextDouble(), _rng.nextInt(6).toDouble()]);
  static final _stars = List.generate(25, (_) => [_rng.nextDouble(), _rng.nextDouble(), _rng.nextDouble() * 1.5 + 0.5]);
  static final _fireworks = List.generate(15, (_) => [_rng.nextDouble(), _rng.nextDouble()]);
  static const _confettiColors = [Color(0xFFFF6B6B), Color(0xFFFFD93D), Color(0xFF6BCB77), Color(0xFF4D96FF), Color(0xFFFF9FF3), Color(0xFFFF8C42)];

  _SkyPainter({required this.timeTheme, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final p = timeTheme.period;
    // Base time animations
    if (p == 'morning') _paintMorning(canvas, size);
    else if (p == 'afternoon') _paintAfternoon(canvas, size);
    else if (p == 'evening') _paintEvening(canvas, size);
    else if (p == 'night') _paintNight(canvas, size);
    // Weather overlays
    else if (p == 'rain') _paintRain(canvas, size);
    else if (p == 'heat_wave') _paintHeatWave(canvas, size);
    else if (p == 'snow') _paintSnow(canvas, size);
    // Celebrations
    else if (p == 'party') _paintParty(canvas, size);
    else if (p == 'diwali') _paintDiwali(canvas, size);
    else if (p == 'holi') _paintHoli(canvas, size);
    else if (p == 'christmas') _paintChristmas(canvas, size);
    else if (p == 'newyear') _paintNewYear(canvas, size);
    else if (p == 'independence_day') _paintIndependenceDay(canvas, size);
    else if (p == 'eid') _paintEid(canvas, size);
    else _paintMorning(canvas, size);
  }

  // ─── TIME-BASED ───────────────────────────────────────
  void _paintMorning(Canvas canvas, Size size) {
    // Birds only, no clouds — sun/moon is rendered as a widget
    _drawBird(canvas, Offset(size.width * _loop(0, 0.7, progress, 0), size.height * 0.25), 6);
    _drawBird(canvas, Offset(size.width * _loop(0, 0.7, progress, 0.2), size.height * 0.35), 5);
    _drawBird(canvas, Offset(size.width * _loop(0, 0.7, progress, 0.5), size.height * 0.18), 4);
  }

  void _paintAfternoon(Canvas canvas, Size size) {
    // Heat shimmer lines only, no clouds
    final paint = Paint()..color = Colors.white.withOpacity(0.04)..strokeWidth = 1;
    for (int i = 0; i < 5; i++) {
      final y = size.height * (0.35 + i * 0.1);
      final wave = sin(progress * pi * 2 + i * 1.2) * 10;
      canvas.drawLine(Offset(20 + wave, y), Offset(size.width - 70 + wave, y), paint);
    }
  }

  void _paintEvening(Canvas canvas, Size size) {
    // Early stars only, no clouds
    for (int i = 0; i < 8; i++) {
      final twinkle = 0.15 + sin(progress * pi * 2 + i * 1.3) * 0.12;
      canvas.drawCircle(
        Offset(_stars[i % _stars.length][0] * size.width * 0.75, _stars[i % _stars.length][1] * size.height),
        _stars[i % _stars.length][2], Paint()..color = Colors.white.withOpacity(twinkle.clamp(0.05, 0.35)),
      );
    }
  }

  void _paintNight(Canvas canvas, Size size) {
    // Stars only — moon is rendered as a widget
    // Stars
    for (int i = 0; i < _stars.length; i++) {
      final twinkle = sin(progress * pi * 2 + i * 0.7);
      final o = (0.12 + twinkle * 0.15).clamp(0.03, 0.4);
      canvas.drawCircle(
        Offset(_stars[i][0] * size.width, _stars[i][1] * size.height),
        _stars[i][2], Paint()..color = Colors.white.withOpacity(o),
      );
    }
    // Shooting star
    if (progress > 0.7 && progress < 0.85) {
      final t = (progress - 0.7) / 0.15;
      canvas.drawLine(
        Offset(size.width * 0.3 + t * 60, size.height * 0.1 + t * 30),
        Offset(size.width * 0.3 + t * 60 + 18, size.height * 0.1 + t * 30 + 9),
        Paint()..color = Colors.white.withOpacity(0.4 * (1 - t))..strokeWidth = 1.5..strokeCap = StrokeCap.round,
      );
    }
  }

  // ─── WEATHER ──────────────────────────────────────────
  void _paintRain(Canvas canvas, Size size) {
    // Dark clouds
    _drawCloud(canvas, Offset(size.width * 0.2, size.height * 0.1), 35, 0.15);
    _drawCloud(canvas, Offset(size.width * 0.5, size.height * 0.05), 40, 0.12);
    _drawCloud(canvas, Offset(size.width * 0.8, size.height * 0.12), 32, 0.14);
    // Raindrops falling smoothly
    final dropPaint = Paint()..color = Colors.white.withOpacity(0.3)..strokeWidth = 1.5..strokeCap = StrokeCap.round;
    for (final d in _rainDrops) {
      final x = d[0] * size.width;
      final baseY = ((d[1] + progress * d[2] * 2) % 1.2) * size.height;
      final len = 8.0 + d[2] * 8;
      canvas.drawLine(Offset(x, baseY), Offset(x - 2, baseY + len), dropPaint);
    }
    // Splash at bottom
    final splashPaint = Paint()..color = Colors.white.withOpacity(0.1);
    for (int i = 0; i < 8; i++) {
      final sx = _rainDrops[i][0] * size.width;
      final splashPhase = (progress * 3 + i * 0.3) % 1.0;
      if (splashPhase < 0.3) {
        canvas.drawCircle(Offset(sx, size.height * 0.85), splashPhase * 8, splashPaint);
      }
    }
  }

  void _paintHeatWave(Canvas canvas, Size size) {
    // Blazing sun
    _drawSunGlow(canvas, Offset(size.width * 0.75, size.height * 0.2), 50, const Color(0x40FF6B35));
    _drawSunGlow(canvas, Offset(size.width * 0.75, size.height * 0.2), 30, const Color(0x50FFE066));
    // Heat shimmer waves
    final wavePaint = Paint()..color = Colors.white.withOpacity(0.06)..strokeWidth = 2..style = PaintingStyle.stroke;
    for (int i = 0; i < 6; i++) {
      final path = Path();
      final y = size.height * (0.3 + i * 0.1);
      path.moveTo(0, y);
      for (double x = 0; x <= size.width; x += 10) {
        final wave = sin((x / 40) + progress * pi * 2 + i) * 4;
        path.lineTo(x, y + wave);
      }
      canvas.drawPath(path, wavePaint);
    }
    // Hot dust particles rising
    for (int i = 0; i < 12; i++) {
      final x = _rainDrops[i][0] * size.width;
      final baseY = size.height * (1.0 - ((progress * 0.5 + _rainDrops[i][1]) % 1.0));
      canvas.drawCircle(Offset(x, baseY), 1.5, Paint()..color = const Color(0x20FFE066));
    }
  }

  void _paintSnow(Canvas canvas, Size size) {
    final flakePaint = Paint()..color = Colors.white.withOpacity(0.5);
    for (final f in _snowFlakes) {
      final x = f[0] * size.width + sin(progress * pi * 2 + f[1] * 10) * 15; // drift
      final y = ((f[1] + progress * 0.4) % 1.1) * size.height;
      canvas.drawCircle(Offset(x, y), f[2], flakePaint);
    }
  }

  // ─── CELEBRATIONS ─────────────────────────────────────
  void _paintParty(Canvas canvas, Size size) {
    // Confetti falling
    for (int i = 0; i < _confetti.length; i++) {
      final c = _confetti[i];
      final x = c[0] * size.width + sin(progress * pi * 2 + i) * 20;
      final y = ((c[1] + progress * 0.6) % 1.2) * size.height;
      final color = _confettiColors[c[2].toInt() % _confettiColors.length];
      final rect = Rect.fromCenter(center: Offset(x, y), width: 6, height: 3);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * pi * 2 + i);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 6, height: 3), Paint()..color = color.withOpacity(0.7));
      canvas.restore();
    }
    // Sparkle bursts
    for (int i = 0; i < 5; i++) {
      final phase = (progress * 2 + i * 0.4) % 1.0;
      if (phase < 0.5) {
        final cx = _fireworks[i][0] * size.width;
        final cy = _fireworks[i][1] * size.height * 0.6;
        _drawSparkle(canvas, Offset(cx, cy), phase * 20, _confettiColors[i % _confettiColors.length].withOpacity(0.3 * (1 - phase * 2)));
      }
    }
  }

  void _paintDiwali(Canvas canvas, Size size) {
    // Floating diyas (small golden lights)
    for (int i = 0; i < 12; i++) {
      final x = _stars[i % _stars.length][0] * size.width;
      final y = _stars[i % _stars.length][1] * size.height;
      final flicker = 0.3 + sin(progress * pi * 4 + i * 0.8) * 0.15;
      canvas.drawCircle(Offset(x, y), 4, Paint()..color = Color(0xFFFFD700).withOpacity(flicker));
      canvas.drawCircle(Offset(x, y), 8, Paint()..color = Color(0xFFFFD700).withOpacity(flicker * 0.3));
    }
    // Firework bursts
    for (int i = 0; i < 6; i++) {
      final phase = (progress * 1.5 + i * 0.3) % 1.0;
      if (phase < 0.6) {
        final cx = _fireworks[i][0] * size.width;
        final cy = _fireworks[i][1] * size.height * 0.5;
        final r = phase * 25;
        for (int j = 0; j < 8; j++) {
          final angle = j * pi / 4;
          final px = cx + cos(angle) * r;
          final py = cy + sin(angle) * r;
          canvas.drawCircle(Offset(px, py), 2, Paint()..color = _confettiColors[j % _confettiColors.length].withOpacity(0.5 * (1 - phase / 0.6)));
        }
      }
    }
  }

  void _paintHoli(Canvas canvas, Size size) {
    // Color splashes
    for (int i = 0; i < 15; i++) {
      final x = _confetti[i % _confetti.length][0] * size.width;
      final y = _confetti[i % _confetti.length][1] * size.height;
      final phase = (progress * 2 + i * 0.2) % 1.0;
      final r = 10 + phase * 25;
      final color = _confettiColors[i % _confettiColors.length];
      canvas.drawCircle(Offset(x, y), r, Paint()..color = color.withOpacity(0.12 * (1 - phase)));
    }
    // Color powder particles
    for (int i = 0; i < 20; i++) {
      final x = _rainDrops[i % _rainDrops.length][0] * size.width + sin(progress * pi * 2 + i) * 10;
      final y = ((i / 20 + progress * 0.3) % 1.0) * size.height;
      canvas.drawCircle(Offset(x, y), 2.5, Paint()..color = _confettiColors[i % _confettiColors.length].withOpacity(0.35));
    }
  }

  void _paintChristmas(Canvas canvas, Size size) {
    _paintSnow(canvas, size); // Snow base
    // Christmas star
    _drawSparkle(canvas, Offset(size.width * 0.5, size.height * 0.15), 15, const Color(0x60FFD700));
    // Ornament lights
    for (int i = 0; i < 8; i++) {
      final x = (i + 0.5) / 8 * size.width;
      final flicker = 0.4 + sin(progress * pi * 3 + i * 0.9) * 0.2;
      final color = i % 2 == 0 ? const Color(0xFFC62828) : const Color(0xFF2E7D32);
      canvas.drawCircle(Offset(x, size.height * 0.08), 4, Paint()..color = color.withOpacity(flicker));
    }
  }

  void _paintNewYear(Canvas canvas, Size size) {
    _paintNight(canvas, size); // Night sky base
    // Fireworks
    for (int i = 0; i < 8; i++) {
      final phase = (progress * 2 + i * 0.25) % 1.0;
      if (phase < 0.7) {
        final cx = _fireworks[i % _fireworks.length][0] * size.width;
        final cy = _fireworks[i % _fireworks.length][1] * size.height * 0.5 + 10;
        final r = phase * 30;
        for (int j = 0; j < 10; j++) {
          final angle = j * pi / 5;
          canvas.drawCircle(
            Offset(cx + cos(angle) * r, cy + sin(angle) * r), 2,
            Paint()..color = _confettiColors[j % _confettiColors.length].withOpacity(0.6 * (1 - phase / 0.7)),
          );
        }
      }
    }
  }

  void _paintIndependenceDay(Canvas canvas, Size size) {
    // Tricolor particles
    const tricolors = [Color(0xFFFF9933), Color(0xFFFFFFFF), Color(0xFF138808)];
    for (int i = 0; i < 25; i++) {
      final x = _rainDrops[i % _rainDrops.length][0] * size.width;
      final y = ((i / 25 + progress * 0.4) % 1.0) * size.height;
      canvas.drawCircle(Offset(x, y), 2, Paint()..color = tricolors[i % 3].withOpacity(0.35));
    }
    // Ashoka chakra hint (spinning)
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.35), 18, Paint()..color = const Color(0x20000080));
    for (int i = 0; i < 12; i++) {
      final angle = i * pi / 6 + progress * pi * 2;
      canvas.drawLine(
        Offset(size.width * 0.5, size.height * 0.35),
        Offset(size.width * 0.5 + cos(angle) * 16, size.height * 0.35 + sin(angle) * 16),
        Paint()..color = const Color(0x30000080)..strokeWidth = 1,
      );
    }
  }

  void _paintEid(Canvas canvas, Size size) {
    // Creamy white moon with grey crater marks
    final moonPos = Offset(size.width * 0.8, size.height * 0.2);
    // Moon glow
    canvas.drawCircle(moonPos, 24, Paint()..color = const Color(0x20E8E0D0));
    // Moon body
    canvas.drawCircle(moonPos, 16, Paint()..color = const Color(0xCCE8E0D0));
    // Crater marks (grey)
    canvas.drawCircle(Offset(moonPos.dx - 4, moonPos.dy - 3), 3, Paint()..color = const Color(0x40808080));
    canvas.drawCircle(Offset(moonPos.dx + 5, moonPos.dy + 4), 2.5, Paint()..color = const Color(0x35808080));
    canvas.drawCircle(Offset(moonPos.dx + 2, moonPos.dy - 6), 2, Paint()..color = const Color(0x30808080));
    // Stars
    for (int i = 0; i < 15; i++) {
      final twinkle = sin(progress * pi * 2 + i * 0.9) * 0.15 + 0.2;
      canvas.drawCircle(
        Offset(_stars[i % _stars.length][0] * size.width, _stars[i % _stars.length][1] * size.height),
        _stars[i % _stars.length][2],
        Paint()..color = const Color(0xFFFFD700).withOpacity(twinkle.clamp(0.05, 0.4)),
      );
    }
    // Lantern glow
    for (int i = 0; i < 4; i++) {
      final x = (i + 0.5) / 4 * size.width;
      final sway = sin(progress * pi * 2 + i) * 5;
      canvas.drawCircle(Offset(x + sway, size.height * 0.12), 6, Paint()..color = const Color(0x40FFD700));
    }
  }

  // ─── HELPERS ──────────────────────────────────────────
  double _loop(double min, double max, double p, double offset) {
    return min + ((p + offset) % 1.0) * (max - min);
  }

  void _drawSunGlow(Canvas canvas, Offset pos, double r, Color color) {
    canvas.drawCircle(pos, r, Paint()..color = color);
    canvas.drawCircle(pos, r * 1.5, Paint()..color = color.withOpacity(color.opacity * 0.5));
  }

  void _drawCloud(Canvas canvas, Offset c, double r, double o) {
    final p = Paint()..color = Colors.white.withOpacity(o);
    canvas.drawCircle(c, r, p);
    canvas.drawCircle(Offset(c.dx - r * 0.7, c.dy + 2), r * 0.7, p);
    canvas.drawCircle(Offset(c.dx + r * 0.7, c.dy + 2), r * 0.65, p);
    canvas.drawCircle(Offset(c.dx + r * 0.3, c.dy - r * 0.3), r * 0.5, p);
  }

  void _drawBird(Canvas canvas, Offset pos, double s) {
    final p = Paint()..color = Colors.white.withOpacity(0.25)..strokeWidth = 1.2..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    canvas.drawLine(pos, Offset(pos.dx - s, pos.dy - s * 0.6), p);
    canvas.drawLine(pos, Offset(pos.dx + s, pos.dy - s * 0.6), p);
  }

  void _drawSparkle(Canvas canvas, Offset pos, double r, Color color) {
    final p = Paint()..color = color..strokeWidth = 1.5..strokeCap = StrokeCap.round;
    for (int i = 0; i < 4; i++) {
      final a = i * pi / 4;
      canvas.drawLine(Offset(pos.dx + cos(a) * r * 0.3, pos.dy + sin(a) * r * 0.3),
          Offset(pos.dx + cos(a) * r, pos.dy + sin(a) * r), p);
    }
  }

  @override
  bool shouldRepaint(covariant _SkyPainter old) => old.progress != progress || old.timeTheme.period != timeTheme.period;
}
