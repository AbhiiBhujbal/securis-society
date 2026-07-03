import 'package:flutter/material.dart';
import 'package:get/get.dart';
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
      body: Obx(() => IndexedStack(
            index: controller.selectedTabIndex.value,
            children: isGuard ? _guardTabs() : _residentTabs(),
          )),
      bottomNavigationBar: Obx(() => _FixedNavBar(
            controller: controller,
            items: isGuard ? _guardNavItems() : _residentNavItems(),
          )),
    );
  }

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

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badge;

  const _NavItem({required this.icon, required this.activeIcon, required this.label, this.badge = 0});
}

class _FixedNavBar extends StatelessWidget {
  final HomeController controller;
  final List<_NavItem> items;

  const _FixedNavBar({required this.controller, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        boxShadow: [
          BoxShadow(color: AppColors.primaryDark.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Obx(() => Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final item = items[i];
              final isSelected = controller.selectedTabIndex.value == i;

              return GestureDetector(
                onTap: () => controller.changeTab(i),
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: 64,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.symmetric(
                          horizontal: isSelected ? 12 : 0,
                          vertical: isSelected ? 5 : 0,
                        ),
                        decoration: BoxDecoration(
                          gradient: isSelected ? AppColors.accentGradient : null,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              isSelected ? item.activeIcon : item.icon,
                              color: isSelected ? Colors.white : Colors.white54,
                              size: 21,
                            ),
                            if (item.badge > 0)
                              Positioned(
                                right: -8,
                                top: -6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: AppColors.error,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppColors.primary, width: 1.5),
                                  ),
                                  constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                                  child: Text(
                                    '${item.badge}',
                                    style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: Colors.white),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected ? AppColors.accent : Colors.white38,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          )),
        ),
      ),
    );
  }
}
