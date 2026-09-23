import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:ui'; // for ImageFilter
import '../../api/api_client.dart';
import '../../controllers/home_controller.dart';
import '../../utils/colors.dart';
import '../access/my_keys_screen.dart';
import '../access/scan_qr_screen.dart';
import '../visitors/visitor_list_screen.dart';
import '../maintenance/bill_list_screen.dart';
import 'resident_home.dart';
import 'guard_home.dart';
import 'more_screen.dart';

class HomeScreen extends StatelessWidget {
  HomeScreen({super.key});

  final HomeController controller = Get.put(HomeController());

  @override
  Widget build(BuildContext context) {
    final bool isGuard = ApiClient.isGuard;

    return Scaffold(
      body: Obx(() {
        final int index = controller.selectedTabIndex.value;
        final List<Widget> tabs = isGuard ? _guardTabs() : _residentTabs();

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (Widget child, Animation<double> animation) {
            // Slide in from right + fade
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.3, 0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
              child: FadeTransition(
                opacity: animation,
                child: child,
              ),
            );
          },
          child: tabs[index],
        );
      }),
      bottomNavigationBar: Obx(() => _FixedNavBar(
        controller: controller,
        items: isGuard ? _guardNavItems() : _residentNavItems(),
      )),
    );
  }

  // ================== TABS ==================
  List<Widget> _residentTabs() => [
    const ResidentHome(),
    MyKeysScreen(),
    VisitorListScreen(),
    BillListScreen(),
    const MoreScreen(),
  ];

  List<Widget> _guardTabs() => [
    const GuardHome(),
    ScanQrScreen(),
    VisitorListScreen(),
    _placeholderTab('Staff'),
    const MoreScreen(),
  ];

  // ================== NAVIGATION ITEMS ==================
  List<_NavItem> _residentNavItems() => [
    const _NavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    const _NavItem(icon: Icons.lock_outline, activeIcon: Icons.lock_open_rounded, label: 'Access'),
    _NavItem(icon: Icons.people_outline, activeIcon: Icons.people_rounded, label: 'Visitors', badge: controller.pendingVisitors.length),
    _NavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: 'Bills', badge: controller.unpaidBillsCount.value),
    const _NavItem(icon: Icons.grid_view_outlined, activeIcon: Icons.grid_view_rounded, label: 'More'),
  ];

  List<_NavItem> _guardNavItems() => const [
    _NavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.qr_code_scanner_outlined, activeIcon: Icons.qr_code_scanner_rounded, label: 'Scan'),
    _NavItem(icon: Icons.people_outline, activeIcon: Icons.people_rounded, label: 'Visitors'),
    _NavItem(icon: Icons.badge_outlined, activeIcon: Icons.badge_rounded, label: 'Staff'),
    _NavItem(icon: Icons.grid_view_outlined, activeIcon: Icons.grid_view_rounded, label: 'More'),
  ];

  Widget _placeholderTab(String label) {
    return Center(
      child: Text(label, style: const TextStyle(fontSize: 18, color: AppColors.textSecondary)),
    );
  }
}

// ================== NAVIGATION ITEM MODEL ==================
class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badge;

  const _NavItem({required this.icon, required this.activeIcon, required this.label, this.badge = 0});
}

// ================== STYLISH FLOATING BOTTOM NAV BAR ==================
class _FixedNavBar extends StatelessWidget {
  final HomeController controller;
  final List<_NavItem> items;

  const _FixedNavBar({required this.controller, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 24,
            spreadRadius: 4,
            offset: const Offset(0, -4),
          ),
          BoxShadow(
            color: AppColors.primary.withOpacity(0.15),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 64,
              child: Obx(() => Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(items.length, (i) {
                  final item = items[i];
                  final isSelected = controller.selectedTabIndex.value == i;

                  return GestureDetector(
                    onTap: () => controller.changeTab(i),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.symmetric(
                        horizontal: isSelected ? 16 : 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? AppColors.accentGradient
                            : null,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: isSelected
                            ? [
                          BoxShadow(
                            color: AppColors.accent.withOpacity(0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          )
                        ]
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.scale(
                            scale: isSelected ? 1.1 : 1.0,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Icon(
                                  isSelected ? item.activeIcon : item.icon,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.grey.shade600,
                                  size: 22,
                                ),
                                if (item.badge > 0)
                                  Positioned(
                                    right: -8,
                                    top: -6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 5, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.error,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: Colors.white, width: 1.5),
                                      ),
                                      constraints: const BoxConstraints(
                                          minWidth: 16, minHeight: 16),
                                      child: Text(
                                        '${item.badge}',
                                        style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 6),
                            Text(
                              item.label,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
              )),
            ),
          ),
        ),
      ),
    );
  }
}




