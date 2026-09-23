import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/staff_controller.dart';
import '../../models/staff_model.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';
import 'register_staff_screen.dart';
import 'staff_detail_screen.dart';

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final StaffController _controller;
  String? _selectedStaffType;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _controller = Get.put(StaffController());

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && _tabController.index == 1) {
        _controller.fetchMyStaff();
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
                            'Domestic Staff',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.person_add, color: Colors.white),
                          onPressed: () => Get.to(() => const RegisterStaffScreen()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '🧑‍🔧 Manage your staff',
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

          // ---- Capsule Tab Bar ----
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
                final labels = ['All', 'My Staff'];
                return Row(
                  children: List.generate(2, (index) {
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
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                child: Center(
                                  child: Text(
                                    labels[index],
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                      color: isSelected ? Colors.white : AppColors.textSecondary,
                                    ),
                                  ),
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

          // ---- Filter Row (modernised) ----
          _buildFilterRow(),

          // ---- Tab Content ----
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _AllStaffTab(
                  controller: _controller,
                  selectedType: _selectedStaffType,
                ),
                _MyStaffTab(controller: _controller),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.filter_list, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          const Text(
            'Filter:',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', null),
                  const SizedBox(width: 6),
                  ...AppConstants.staffTypes.map((type) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _buildFilterChip(
                        type[0].toUpperCase() + type.substring(1),
                        type,
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String? type) {
    final isSelected = _selectedStaffType == type;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          _selectedStaffType = type;
        });
        _controller.applyFilter(type ?? 'all');
      },
      selectedColor: AppColors.primary.withOpacity(0.15),
      labelStyle: TextStyle(
        fontSize: 12,
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.divider,
        ),
      ),
      backgroundColor: Colors.white,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}

// ========== ALL STAFF TAB ==========
class _AllStaffTab extends StatelessWidget {
  final StaffController controller;
  final String? selectedType;

  const _AllStaffTab({
    required this.controller,
    this.selectedType,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value && controller.staffList.isEmpty) {
        return const ShimmerLoading();
      }

      final staff = controller.filteredStaff;

      if (staff.isEmpty) {
        return const EmptyStateWidget(
          icon: Icons.badge_outlined,
          title: 'No Staff Found',
          subtitle: 'No domestic staff registered yet',
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.refreshStaffList(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: staff.length,
          itemBuilder: (context, index) {
            return _StaffCard(staff: staff[index]);
          },
        ),
      );
    });
  }
}

// ========== MY STAFF TAB ==========
class _MyStaffTab extends StatelessWidget {
  final StaffController controller;

  const _MyStaffTab({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value && controller.myStaff.isEmpty) {
        return const ShimmerLoading();
      }

      final staff = controller.myStaff;

      if (staff.isEmpty) {
        return const EmptyStateWidget(
          icon: Icons.person_off_outlined,
          title: 'No Staff Assigned',
          subtitle: 'You have no domestic staff assigned to your flat',
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.fetchMyStaff(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: staff.length,
          itemBuilder: (context, index) {
            return _StaffCard(staff: staff[index]);
          },
        ),
      );
    });
  }
}

// ========== REDESIGNED STAFF CARD ==========
class _StaffCard extends StatelessWidget {
  final StaffModel staff;

  const _StaffCard({required this.staff});

  Color _getStaffTypeColor() {
    switch (staff.staffType?.toLowerCase()) {
      case 'maid':
        return AppColors.primary;
      case 'driver':
        return Colors.teal;
      case 'cook':
        return AppColors.warning;
      case 'vendor':
        return Colors.purple;
      case 'gardener':
        return AppColors.success;
      default:
        return AppColors.info;
    }
  }

  String _getInitials() {
    final name = staff.name.trim();
    if (name.isEmpty) return '?';
    final parts = name.split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final typeColor = _getStaffTypeColor();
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
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Get.to(() => StaffDetailScreen(staff: staff)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row: avatar, name, status
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: typeColor.withOpacity(0.15),
                    backgroundImage: staff.photo != null && staff.photo!.isNotEmpty
                        ? NetworkImage("https://securisglobal.com${staff.photo}")
                        : null,
                    child: staff.photo == null
                        ? Text(
                      _getInitials(),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: typeColor,
                      ),
                    )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                staff.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (staff.isVerified) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified,
                                size: 18,
                                color: AppColors.success,
                              ),
                            ],
                          ],
                        ),
                        if (staff.phone != null && staff.phone!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            staff.phone!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusBadge(status: staff.status),
                      const SizedBox(height: 4),
                      // Staff type chip
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: typeColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          (staff.staffType ?? 'other')
                              .replaceAll('_', ' ')
                              .capitalizeFirst!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: typeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              // Additional info if needed (none currently)
            ],
          ),
        ),
      ),
    );
  }
}

// ========== CUSTOM CLIPPER FOR CURVED HEADER ==========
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























