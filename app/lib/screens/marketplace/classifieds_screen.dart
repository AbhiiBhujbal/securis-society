import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/marketplace_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import 'classified_detail_screen.dart';
import 'post_classified_screen.dart';

class ClassifiedsScreen extends StatelessWidget {
  ClassifiedsScreen({super.key});

  final controller = Get.put(MarketplaceController());

  final List<Map<String, String>> filters = const [
    {'label': 'All', 'value': 'all'},
    {'label': 'Sell', 'value': 'sell'},
    {'label': 'Buy', 'value': 'buy'},
    {'label': 'Rent', 'value': 'rent'},
    {'label': 'Free', 'value': 'free'},
    {'label': 'Lost', 'value': 'lost'},
    {'label': 'Found', 'value': 'found'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Community Market',
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => Get.to(() => PostClassifiedScreen()),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterChips(),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value &&
                  controller.classifieds.isEmpty) {
                return const LoadingWidget(
                    message: 'Loading classifieds...');
              }

              if (controller.classifieds.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.storefront_outlined,
                  title: 'No Classifieds',
                  subtitle: 'Be the first to post something',
                  buttonText: 'Post Classified',
                  onButtonPressed: () =>
                      Get.to(() => PostClassifiedScreen()),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.refreshClassifieds(),
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: controller.classifieds.length +
                      (controller.hasMore.value ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == controller.classifieds.length) {
                      controller.loadMore();
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      );
                    }

                    final item = controller.classifieds[index];
                    return _buildClassifiedCard(item);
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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

  Widget _buildClassifiedCard(dynamic item) {
    final images = item.imageUrls;
    Color typeBadgeColor;
    switch (item.type?.toLowerCase()) {
      case 'sell':
        typeBadgeColor = AppColors.success;
        break;
      case 'buy':
        typeBadgeColor = AppColors.primary;
        break;
      case 'rent':
        typeBadgeColor = AppColors.info;
        break;
      case 'free':
        typeBadgeColor = AppColors.accent;
        break;
      case 'lost':
        typeBadgeColor = AppColors.error;
        break;
      case 'found':
        typeBadgeColor = AppColors.warning;
        break;
      default:
        typeBadgeColor = AppColors.textSecondary;
    }
    return GestureDetector(
      onTap: () => Get.to(() => ClassifiedDetailScreen(classifiedId: item.id)),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Expanded(
              flex: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  images.isNotEmpty
                      ? Builder(
                    builder: (context) {
                      print("Image URL: ${images.first}");
                      print("Images: $images");
                      print("First Image: ${images.isNotEmpty ? images.first : "No Image"}");
                      return Image.network(
                        images.first,
                        fit: BoxFit.cover,
                        errorBuilder: (_, error, stackTrace) {
                          print("Image Error: $error");
                          return Container(
                            color: AppColors.background,
                            child: const Icon(
                              Icons.image,
                              size: 40,
                              color: AppColors.textHint,
                            ),
                          );
                        },
                      );
                    },
                  )
                      : Container(
                    color: AppColors.background,
                    child: const Icon(
                      Icons.image,
                      size: 40,
                      color: AppColors.textHint,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: typeBadgeColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        (item.type ?? 'SELL').toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (item.price != null && item.price! > 0)
                          Text(
                            AppHelpers.formatCurrency(item.price),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          )
                        else
                          Text(
                            item.type == 'free' ? 'FREE' : '',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.success,
                            ),
                          ),
                        Text(
                          AppHelpers.timeAgo(item.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
