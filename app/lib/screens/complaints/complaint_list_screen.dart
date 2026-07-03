import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/complaint_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import 'complaint_detail_screen.dart';
import 'raise_complaint_screen.dart';

class ComplaintListScreen extends StatelessWidget {
  ComplaintListScreen({super.key});

  final controller = Get.put(ComplaintController());

  final List<Map<String, String>> filters = const [
    {'label': 'All', 'value': 'all'},
    {'label': 'Pending', 'value': 'pending'},
    {'label': 'In Progress', 'value': 'in_progress'},
    {'label': 'Resolved', 'value': 'resolved'},
    {'label': 'Rejected', 'value': 'rejected'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Complaints'),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.to(() => RaiseComplaintScreen()),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          _buildFilterChips(),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value &&
                  controller.complaints.isEmpty) {
                return const LoadingWidget(message: 'Loading complaints...');
              }

              if (controller.complaints.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.report_problem_outlined,
                  title: 'No Complaints',
                  subtitle: 'You have not raised any complaints yet',
                  buttonText: 'Raise Complaint',
                  onButtonPressed: () =>
                      Get.to(() => RaiseComplaintScreen()),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.refreshComplaints(),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: controller.complaints.length +
                      (controller.hasMore.value ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == controller.complaints.length) {
                      controller.loadMore();
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      );
                    }

                    final complaint = controller.complaints[index];
                    return _buildComplaintCard(complaint);
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Obx(() => Row(
              children: filters.map((filter) {
                final isSelected =
                    controller.selectedFilter.value == filter['value'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(filter['label']!),
                    selected: isSelected,
                    onSelected: (_) =>
                        controller.applyFilter(filter['value']!),
                    selectedColor: AppColors.primaryLight,
                    checkmarkColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                    backgroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.divider,
                      ),
                    ),
                  ),
                );
              }).toList(),
            )),
      ),
    );
  }

  Widget _buildComplaintCard(dynamic complaint) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () =>
            Get.to(() => ComplaintDetailScreen(complaintId: complaint.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          AppHelpers.getPriorityColor(complaint.priority),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      complaint.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  StatusBadge(status: complaint.status),
                ],
              ),
              const SizedBox(height: 8),
              if (complaint.categoryName != null)
                Row(
                  children: [
                    const Icon(Icons.category_outlined,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      complaint.categoryName!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.flag_outlined,
                        size: 14,
                        color:
                            AppHelpers.getPriorityColor(complaint.priority),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        complaint.priority.toString().capitalizeFirst ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppHelpers.getPriorityColor(
                              complaint.priority),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    AppHelpers.timeAgo(complaint.createdAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
