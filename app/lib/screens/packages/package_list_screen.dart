import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/package_controller.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import 'log_package_screen.dart';

class PackageListScreen extends StatelessWidget {
  PackageListScreen({super.key});

  final controller = Get.put(PackageController());

  final List<Map<String, String>> filters = const [
    {'label': 'All', 'value': 'all'},
    {'label': 'Pending', 'value': 'pending'},
    {'label': 'Collected', 'value': 'collected'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Packages',
        actions: [

          if (ApiClient.isGuard)
            IconButton(
              icon: const Icon(Icons.add_box_outlined, color: Colors.white),
              onPressed: () => Get.to(() => const LogPackageScreen()),
            ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterTabs(),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value &&
                  controller.packages.isEmpty) {
                return const LoadingWidget(message: 'Loading packages...');
              }

              if (controller.packages.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.inventory_2_outlined,
                  title: 'No Packages',
                  subtitle: ApiClient.isGuard
                      ? 'No packages logged yet'
                      : 'No packages for your flat',
                  buttonText: ApiClient.isGuard ? 'Log Package' : null,
                  onButtonPressed: ApiClient.isGuard
                      ? () => Get.to(() => const LogPackageScreen())
                      : null,
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.refreshPackages(),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: controller.packages.length +
                      (controller.hasMore.value ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == controller.packages.length) {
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

                    final pkg = controller.packages[index];
                    return _buildPackageCard(pkg);
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      color: AppColors.surface,
      child: Obx(() => Row(
            children: filters.map((filter) {
              final isSelected =
                  controller.selectedFilter.value == filter['value'];
              return Expanded(
                child: InkWell(
                  onTap: () =>
                      controller.applyFilter(filter['value']!),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: isSelected
                              ? AppColors.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      filter['label']!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          )),
    );
  }

  Widget _buildPackageCard(dynamic pkg) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showPackageActions(pkg),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.inventory_2,
                        color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pkg.courierName ?? 'Unknown Courier',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (pkg.trackingNumber != null &&
                            pkg.trackingNumber!.isNotEmpty)
                          Text(
                            pkg.trackingNumber!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontFamily: 'monospace',
                            ),
                          ),
                      ],
                    ),
                  ),
                  StatusBadge(status: pkg.status ?? 'pending'),
                ],
              ),
              if (pkg.description != null &&
                  pkg.description!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  pkg.description!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (pkg.flatNumber != null)
                    Row(
                      children: [
                        const Icon(Icons.home_outlined,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          'Flat ${pkg.flatNumber}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  Row(
                    children: [
                      const Icon(Icons.access_time,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        AppHelpers.timeAgo(pkg.receivedAt ?? pkg.createdAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPackageActions(dynamic pkg) {
    if (pkg.status == 'collected') return;

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              pkg.courierName ?? 'Package',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            if (pkg.trackingNumber != null) ...[
              const SizedBox(height: 4),
              Text(
                pkg.trackingNumber!,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.check_circle_outline,
                  color: AppColors.success),
              title: const Text('Mark as Collected'),
              onTap: () {
                Get.back();
                controller.collectPackage(pkg.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.undo_outlined,
                  color: AppColors.warning),
              title: const Text('Return to Sender'),
              onTap: () {
                Get.back();
                controller.returnPackage(pkg.id);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
