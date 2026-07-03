import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/status_badge.dart';
import 'asset_detail_screen.dart';
import 'add_asset_screen.dart';

class AssetListScreen extends StatefulWidget {
  const AssetListScreen({super.key});

  @override
  State<AssetListScreen> createState() => _AssetListScreenState();
}

class _AssetListScreenState extends State<AssetListScreen> {
  final isLoading = true.obs;
  final assets = <Map<String, dynamic>>[].obs;
  final selectedCategory = 'all'.obs;
  final selectedStatus = 'all'.obs;

  final List<Map<String, String>> categoryFilters = const [
    {'label': 'All', 'value': 'all'},
    {'label': 'Lift', 'value': 'lift'},
    {'label': 'Generator', 'value': 'generator'},
    {'label': 'Pump', 'value': 'pump'},
    {'label': 'Transformer', 'value': 'transformer'},
    {'label': 'CCTV', 'value': 'cctv'},
    {'label': 'Fire Equipment', 'value': 'fire_equipment'},
    {'label': 'Other', 'value': 'other'},
  ];

  final List<Map<String, String>> statusFilters = const [
    {'label': 'All', 'value': 'all'},
    {'label': 'Active', 'value': 'active'},
    {'label': 'Under Maintenance', 'value': 'under_maintenance'},
    {'label': 'Out of Order', 'value': 'out_of_order'},
    {'label': 'Decommissioned', 'value': 'decommissioned'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchAssets();
  }

  Future<void> _fetchAssets() async {
    isLoading.value = true;
    final params = <String, String>{};
    if (selectedCategory.value != 'all') {
      params['category'] = selectedCategory.value;
    }
    if (selectedStatus.value != 'all') {
      params['status'] = selectedStatus.value;
    }

    final response = await ApiClient.get('assets', params: params);
    if (response['success'] == true && response['data'] is List) {
      assets.value = (response['data'] as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    isLoading.value = false;
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'lift':
        return Icons.elevator;
      case 'generator':
        return Icons.power;
      case 'pump':
        return Icons.water_drop;
      case 'transformer':
        return Icons.electrical_services;
      case 'cctv':
        return Icons.videocam;
      case 'fire_equipment':
        return Icons.local_fire_department;
      default:
        return Icons.build;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Assets',
        actions: [
          if (ApiClient.isPrimary)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () async {
                final result = await Get.to(() => const AddAssetScreen());
                if (result == true) _fetchAssets();
              },
              tooltip: 'Add Asset',
            ),
        ],
      ),
      body: Column(
        children: [
          _buildCategoryFilter(),
          _buildStatusFilter(),
          Expanded(
            child: Obx(() {
              if (isLoading.value && assets.isEmpty) {
                return const LoadingWidget(message: 'Loading assets...');
              }

              if (assets.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.inventory_2_outlined,
                  title: 'No Assets',
                  subtitle: 'Society assets will appear here',
                  buttonText: ApiClient.isPrimary ? 'Add Asset' : null,
                  onButtonPressed: ApiClient.isPrimary
                      ? () async {
                          final result =
                              await Get.to(() => const AddAssetScreen());
                          if (result == true) _fetchAssets();
                        }
                      : null,
                );
              }

              return RefreshIndicator(
                onRefresh: _fetchAssets,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: assets.length,
                  itemBuilder: (context, index) =>
                      _buildAssetCard(assets[index]),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Obx(() => Row(
              children: categoryFilters.map((filter) {
                final isSelected =
                    selectedCategory.value == filter['value'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(filter['label']!),
                    selected: isSelected,
                    onSelected: (_) {
                      selectedCategory.value = filter['value']!;
                      _fetchAssets();
                    },
                    selectedColor: AppColors.primaryLight,
                    checkmarkColor: AppColors.primary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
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

  Widget _buildStatusFilter() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Obx(() => Row(
              children: statusFilters.map((filter) {
                final isSelected =
                    selectedStatus.value == filter['value'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter['label']!),
                    selected: isSelected,
                    onSelected: (_) {
                      selectedStatus.value = filter['value']!;
                      _fetchAssets();
                    },
                    selectedColor: AppColors.primaryLight,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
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

  Widget _buildAssetCard(Map<String, dynamic> asset) {
    final name = asset['name'] ?? 'Asset';
    final category = asset['category'] ?? 'other';
    final status = asset['status'] ?? 'active';
    final location = asset['location'] ?? '';
    final nextService = asset['next_service_date'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final result = await Get.to(
              () => AssetDetailScreen(assetId: asset['id']));
          if (result == true) _fetchAssets();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _getCategoryIcon(category),
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        StatusBadge(status: status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (location.isNotEmpty)
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            location,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    if (nextService != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.engineering_outlined,
                              size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            'Next service: ${AppHelpers.formatDate(nextService.toString())}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right,
                  color: AppColors.textHint, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
