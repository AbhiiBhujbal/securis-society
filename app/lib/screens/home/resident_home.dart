import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../../api/api_client.dart';
import '../../controllers/home_controller.dart';
import '../../models/visitor_model.dart';
import '../../utils/colors.dart';
import '../../utils/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';
// ✅ ADD THIS IMPORT for Move In/out screen
import '../move/create_move_request_screen.dart';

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
      backgroundColor: const Color(0xFFF1F5F9),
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
                      const SizedBox(height: 20),
                      _buildPendingVisitorsSection(controller),
                      _buildNoticesSection(controller),
                      const SizedBox(height: 20),
                      _buildQuickServices(),
                      const SizedBox(height: 24),
                      _buildQuickActionsGrid(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            );
          }),

          _DraggableLockButton(animController: _animController),
        ],
      ),
    );
  }

  // ----- Approve / Reject -----
  Future<void> _approveVisitor(VisitorModel visitor, HomeController controller) async {
    try {
      final response = await ApiClient.put('visitors/${visitor.id}/approve', body: {});
      if (response['success'] == true) {
        controller.pendingVisitors.remove(visitor);
        AppHelpers.showSuccess('${visitor.name} approved successfully');
      } else {
        AppHelpers.showError(response['message'] ?? 'Approval failed');
      }
    } catch (e) {
      AppHelpers.showError('Failed to approve visitor');
    }
  }

  Future<void> _rejectVisitor(VisitorModel visitor, HomeController controller) async {
    try {
      final response = await ApiClient.put('visitors/${visitor.id}/reject', body: {});
      if (response['success'] == true) {
        controller.pendingVisitors.remove(visitor);
        AppHelpers.showSuccess('${visitor.name} rejected successfully');
      } else {
        AppHelpers.showError(response['message'] ?? 'Rejection failed');
      }
    } catch (e) {
      AppHelpers.showError('Failed to reject visitor');
    }
  }

  // ----- Header with top skyline (now shifted down) -----
  Widget _buildHeader(HomeController controller) {
    final hour = DateTime.now().hour;
    final atmType = controller.atmosphereType.value;
    final timeTheme = (atmType == 'auto') ? _TimeTheme.forHour(hour) : _TimeTheme.forAtmosphere(atmType, hour);
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final isNight = hour >= 20 || hour < 5;

    return ClipPath(
      clipper: _WaveClipper(),
      child: SizedBox(
        height: screenHeight * 0.24,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: timeTheme.gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              // Sky effects (stars / clouds)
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
              // TOP SKYLINE – shifted down by 20 pixels
              Positioned(
                left: 0,
                right: 0,
                top: statusBarHeight + 93,
                child: CustomPaint(
                  size: Size(screenWidth, 60),
                  painter: _TopSkylinePainter(
                    color: Colors.blue.shade700.withOpacity(0.6),
                  ),
                ),
              ),
              // Flying birds
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _animController,
                  builder: (_, __) => CustomPaint(
                    painter: _BirdPainter(
                      progress: _animController.value,
                      color: Colors.white.withOpacity(0.6),
                    ),
                  ),
                ),
              ),
              // Sun / Moon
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
              // Bottom skyline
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
              // Atmosphere message
              if (controller.atmosphereMessage.value.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 18,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.15)),
                      ),
                      child: Text(
                        controller.atmosphereMessage.value,
                        style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.95), fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              // Main header text
              Padding(
                padding: EdgeInsets.only(top: statusBarHeight + 12, left: 20, right: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${controller.greeting} 👋',
                              style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              ApiClient.userName.split(' ').first,
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () => Get.toNamed('/notifications'),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withOpacity(0.2)),
                            ),
                            child: const Text('🔔', style: TextStyle(fontSize: 16)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white.withOpacity(0.15)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🏢 ', style: TextStyle(fontSize: 12)),
                          Flexible(
                            child: Text(
                              '${ApiClient.societyName}  •  ${ApiClient.towerName}-${ApiClient.flatNumber}',
                              style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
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

  // ========== PENDING APPROVALS ==========
  Widget _buildPendingVisitorsSection(HomeController controller) {
    if (controller.pendingVisitors.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Text('⏳ ', style: TextStyle(fontSize: 18)),
              Text(
                'Pending Gate Approvals',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 125,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: controller.pendingVisitors.length > 5 ? 5 : controller.pendingVisitors.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final visitor = controller.pendingVisitors[i];
                return _buildPendingCard(visitor, controller);
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildPendingCard(VisitorModel visitor, HomeController controller) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF2FF),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    visitor.name.isNotEmpty ? visitor.name[0].toUpperCase() : '👤',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF4F46E5)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visitor.name,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      visitor.purpose ?? visitor.visitorTypeDisplay,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _rejectVisitor(visitor, controller),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Text('Deny ❌', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFDC2626))),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () => _approveVisitor(visitor, controller),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Text('Allow ✅', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF16A34A))),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ========== NOTICES – scrollable horizontally ==========
  Widget _buildNoticesSection(HomeController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Text('📌 ', style: TextStyle(fontSize: 18)),
                  Text(
                    'Notice Board',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => Get.toNamed('/notices'),
                child: const Text(
                  'View All  ➔',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF2563EB)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (controller.notices.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Center(
                child: Text(
                  '📭 No active announcements',
                  style: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.w600),
                ),
              ),
            )
          else
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: controller.notices.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final notice = controller.notices[i];
                  return Container(
                    width: 220,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF1F5F9)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text('📢', style: TextStyle(fontSize: 18)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                notice['title'] ?? '',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                AppHelpers.timeAgo(notice['created_at']?.toString()),
                                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  // ========== QUICK SERVICES ==========
  Widget _buildQuickServices() {
    final services = [
      _EmojiAction('👥', 'Visitors', const Color(0xFFD1FAE5), () => Get.toNamed('/visitors')),
      _EmojiAction('🧹', 'Domestic', const Color(0xFFD1FAE5), () => Get.toNamed('/staff')),
      _EmojiAction('🛠️', 'Maintenance', const Color(0xFFFEF3C7), () => Get.toNamed('/bills')),
      _EmojiAction('🚘', 'Parking', const Color(0xFFEDE9FE), () => Get.toNamed('/parking')),
      _EmojiAction('🆘', 'SOS', const Color(0xFFFEE2E2), () => Get.toNamed('/emergency')),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: const [
              Text('⚡ ', style: TextStyle(fontSize: 18)),
              Text(
                'Quick Services',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 95,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: services.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final s = services[i];
              return GestureDetector(
                onTap: s.onTap,
                child: Container(
                  width: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: s.bgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Text(s.emoji, style: const TextStyle(fontSize: 20)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.label,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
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

  // ========== ALL SERVICES ==========
  Widget _buildQuickActionsGrid() {
    final actions = [
      _EmojiAction('💵', 'Pay Bills', const Color(0xFFDCFCE7), () => Get.toNamed('/bills')),
      _EmojiAction('💬', 'Community', const Color(0xFFDBEAFE), () => Get.toNamed('/chat')),
      _EmojiAction('📢', 'Notices', const Color(0xFFFEF3C7), () => Get.toNamed('/notices')),
      _EmojiAction('⚠️', 'Complaints', const Color(0xFFFFEDD5), () => Get.toNamed('/complaints')),
      _EmojiAction('🛒', 'Marketplace', const Color(0xFFCCFBF1), () => Get.toNamed('/classifieds')),
      _EmojiAction('🎉', 'Events', const Color(0xFFFCE7F3), () => Get.toNamed('/events')),
      _EmojiAction('📦', 'Parcels', const Color(0xFFE0F2FE), () => Get.toNamed('/packages')),
      _EmojiAction('🧹', 'Staff', const Color(0xFFF1F5F9), () => Get.toNamed('/staff')),
      _EmojiAction('🐶', 'Pets', const Color(0xFFFAE8FF), () => Get.toNamed('/pets')),
      _EmojiAction('🔧', 'Services', const Color(0xFFD1FAE5), () => Get.toNamed('/services')),
      _EmojiAction('🚙', 'Carpool', const Color(0xFFE0F2FE), () => Get.toNamed('/carpool')),
      _EmojiAction('🎯 ', 'Facilities', const Color(0xFFEDE9FE), () => Get.toNamed('/facilities')),
      _EmojiAction('🤝', 'Committee', const Color(0xFFDBEAFE), () => Get.toNamed('/committee')),
      _EmojiAction('📈', 'Accounts', const Color(0xFFE6FFFA), () => Get.toNamed('/expenses')),
      // ✅ FIXED: Move In/out now navigates directly to CreateMoveRequestScreen
      _EmojiAction('👤', 'Move In/out', const Color(0xFFDBEAFE), () => Get.to(() => const CreateMoveRequestScreen())),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Text('✨ ', style: TextStyle(fontSize: 18)),
              Text(
                'Explore All Features',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.1,
            ),
            itemCount: actions.length,
            itemBuilder: (_, i) {
              final a = actions[i];
              return GestureDetector(
                onTap: a.onTap,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: a.bgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Text(a.emoji, style: const TextStyle(fontSize: 22)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        a.label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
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
}

// ============ EMOJI ACTION CLASS ============
class _EmojiAction {
  final String emoji;
  final String label;
  final Color bgColor;
  final VoidCallback onTap;
  const _EmojiAction(this.emoji, this.label, this.bgColor, this.onTap);
}

// ============ DRAGGABLE LOCK BUTTON ============
class _DraggableLockButton extends StatefulWidget {
  final AnimationController animController;
  const _DraggableLockButton({required this.animController});

  @override
  State<_DraggableLockButton> createState() => _DraggableLockButtonState();
}

class _DraggableLockButtonState extends State<_DraggableLockButton> with SingleTickerProviderStateMixin {
  late AnimationController _tapController;
  late Animation<double> _scaleAnim;
  double _bottomOffset = 80;

  @override
  void initState() {
    super.initState();
    _tapController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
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
          setState(() { _bottomOffset = (_bottomOffset - details.delta.dy).clamp(minBottom, maxBottom); });
        },
        onTap: _onTap,
        child: AnimatedBuilder(
          animation: Listenable.merge([widget.animController, _tapController]),
          builder: (_, __) {
            final pulse = sin(widget.animController.value * pi * 2) * 0.04;
            return Transform.scale(
              scale: _scaleAnim.value,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withOpacity(0.4 + pulse),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          Icons.meeting_room,
                          color: Colors.white.withOpacity(0.3),
                          size: 32,
                        ),
                        Icon(
                          Icons.lock,
                          color: Colors.white,
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Smart\nLock',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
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

// ============ CUSTOM PAINTERS & CLIPPERS ============
class _DoorPainter extends CustomPainter {
  final double angle;
  final Color? lightColor, frameColor, doorColor;
  _DoorPainter({required this.angle, this.lightColor, this.frameColor, this.doorColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = frameColor ?? Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(rect, paint);

    final doorPaint = Paint()
      ..color = doorColor ?? Colors.white.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(0, 0);
    canvas.drawRect(Rect.fromLTWH(2, 2, size.width - 4, size.height - 4), doorPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DoorPainter oldDelegate) => true;
}

class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 20);
    var firstControlPoint = Offset(size.width / 4, size.height);
    var firstEndPoint = Offset(size.width / 2, size.height - 15);
    path.quadraticBezierTo(
        firstControlPoint.dx, firstControlPoint.dy, firstEndPoint.dx, firstEndPoint.dy);

    var secondControlPoint = Offset(size.width - (size.width / 4), size.height - 30);
    var secondEndPoint = Offset(size.width, size.height - 10);
    path.quadraticBezierTo(
        secondControlPoint.dx, secondControlPoint.dy, secondEndPoint.dx, secondEndPoint.dy);

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class _TimeTheme {
  final List<Color> gradientColors;
  final Color iconColor;

  _TimeTheme({required this.gradientColors, required this.iconColor});

  factory _TimeTheme.forHour(int hour) {
    if (hour >= 5 && hour < 12) {
      return _TimeTheme(
        gradientColors: [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)],
        iconColor: const Color(0xFFFDE047),
      );
    } else if (hour >= 12 && hour < 17) {
      return _TimeTheme(
        gradientColors: [const Color(0xFF0284C7), const Color(0xFF38BDF8)],
        iconColor: const Color(0xFFFACC15),
      );
    } else if (hour >= 17 && hour < 20) {
      return _TimeTheme(
        gradientColors: [const Color(0xFF312E81), const Color(0xFFC026D3)],
        iconColor: const Color(0xFFFB923C),
      );
    } else {
      return _TimeTheme(
        gradientColors: [const Color(0xFF090D16), const Color(0xFF1E1B4B)],
        iconColor: const Color(0xFFE2E8F0),
      );
    }
  }

  factory _TimeTheme.forAtmosphere(String type, int hour) {
    return _TimeTheme.forHour(hour);
  }
}

class _SkyPainter extends CustomPainter {
  final _TimeTheme timeTheme;
  final double progress;

  _SkyPainter({required this.timeTheme, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 5; i++) {
      double x = (size.width / 5) * i + (progress * 20);
      canvas.drawCircle(Offset(x % size.width, size.height * 0.3), 2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SkyPainter oldDelegate) => true;
}

class _SkylinePainter extends CustomPainter {
  final Color color;
  _SkylinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    Path path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, size.height - 15);
    path.lineTo(20, size.height - 15);
    path.lineTo(20, size.height - 30);
    path.lineTo(40, size.height - 30);
    path.lineTo(40, size.height - 10);
    path.lineTo(size.width, size.height - 10);
    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SkylinePainter oldDelegate) => false;
}

// ----- Top Skyline Painter (apartment buildings with windows) -----
class _TopSkylinePainter extends CustomPainter {
  final Color color;

  _TopSkylinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Explicitly typed as List<List<double>>
    final List<List<double>> buildings = [
      [0.02, 0.07, 0.55, 1.0],
      [0.10, 0.06, 0.75, 0.0],
      [0.17, 0.08, 0.40, 1.0],
      [0.26, 0.07, 0.85, 1.0],
      [0.34, 0.05, 0.60, 0.0],
      [0.40, 0.09, 0.50, 1.0],
      [0.50, 0.07, 0.90, 1.0],
      [0.58, 0.06, 0.65, 0.0],
      [0.65, 0.08, 0.45, 1.0],
      [0.74, 0.07, 0.80, 1.0],
      [0.82, 0.05, 0.55, 0.0],
      [0.88, 0.08, 0.70, 1.0],
      [0.95, 0.04, 0.85, 0.0],
    ];

    for (var b in buildings) {
      double x = b[0] * size.width;
      double w = b[1] * size.width;
      double h = b[2] * size.height;
      double y = size.height - h;
      bool hasRoof = b[3] == 1.0;

      // Main building body
      Paint buildingPaint = Paint()
        ..color = color.withOpacity(0.8)
        ..style = PaintingStyle.fill;
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), buildingPaint);

      // Building outline
      Paint outlinePaint = Paint()
        ..color = color.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5;
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), outlinePaint);

      // Windows
      Paint windowPaint = Paint()
        ..color = Colors.white.withOpacity(0.25)
        ..style = PaintingStyle.fill;

      int cols = (w / 10).floor().clamp(2, 6);
      int rows = (h / 12).floor().clamp(3, 8);
      double windowW = w / (cols + 1.5);
      double windowH = h / (rows + 1.5);

      for (int row = 0; row < rows; row++) {
        for (int col = 0; col < cols; col++) {
          double wx = x + (col + 0.8) * windowW;
          double wy = y + (row + 0.8) * windowH;
          // Random lit windows
          if ((row + col) % 3 != 0 || row % 2 == 0) {
            canvas.drawRect(
              Rect.fromLTWH(wx, wy, windowW * 0.4, windowH * 0.4),
              windowPaint,
            );
          }
        }
      }

      // Roof / penthouse
      if (hasRoof) {
        double roofW = w * 0.45;
        double roofH = h * 0.12;
        double roofX = x + (w - roofW) / 2;
        double roofY = y - roofH + 2;
        Paint roofPaint = Paint()
          ..color = color.withOpacity(0.7)
          ..style = PaintingStyle.fill;
        canvas.drawRect(Rect.fromLTWH(roofX, roofY, roofW, roofH), roofPaint);
      }
    }

    // Ground line
    Paint groundPaint = Paint()
      ..color = color.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      groundPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TopSkylinePainter oldDelegate) => false;
}

// ----- Bird Painter -----
class _BirdPainter extends CustomPainter {
  final double progress;
  final Color color;

  _BirdPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);

    final birdCount = 4;
    for (int i = 0; i < birdCount; i++) {
      double baseX = (size.width / (birdCount + 1)) * (i + 1);
      double offsetX = (progress * 30) % (size.width + 40) - 20;
      double x = (baseX + offsetX) % size.width;
      double y = 20 + i * 12 + 8 * sin(progress * 2 * pi + i * 1.5);

      Path bird = Path();
      double wingSpan = 8 + i * 2;
      bird.moveTo(x - wingSpan, y + 4);
      bird.lineTo(x, y - 4);
      bird.lineTo(x + wingSpan, y + 4);
      bird.close();

      canvas.drawPath(bird, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BirdPainter oldDelegate) => true;
}


























