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
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Domestic Staff',
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            onPressed: () => Get.to(() => const RegisterStaffScreen()),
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
                Tab(text: 'All'),
                Tab(text: 'My Staff'),
              ],
            ),
          ),
          // Filter row
          _buildFilterRow(),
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
      color: AppColors.surface,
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
      backgroundColor: AppColors.surface,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}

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

      // final staff = controller.staffList;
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

  @override
  Widget build(BuildContext context) {
    final typeColor = _getStaffTypeColor();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Get.to(() => StaffDetailScreen(staff: staff)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Staff photo
              CircleAvatar(
                radius: 26,
                backgroundColor: typeColor.withOpacity(0.1),
                backgroundImage: staff.photo != null && staff.photo!.isNotEmpty
                    ? NetworkImage("https://securisglobal.com${staff.photo}")
                    : null,
                child: staff.photo == null
                    ? Text(
                        staff.name.isNotEmpty
                            ? staff.name[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: typeColor,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              // Name, phone, type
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
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (staff.isVerified) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified,
                            size: 18,
                            color: AppColors.success,
                          ),
                        ],
                      ],
                    ),
                    if (staff.phone != null && staff.phone!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        staff.phone!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: typeColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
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
                        const SizedBox(width: 8),
                        StatusBadge(status: staff.status),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textHint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
