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
                        const SizedBox(width: 4),
                        const Text(
                          'Community Market',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, color: Colors.white),
                          onPressed: () => Get.to(() => PostClassifiedScreen()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '🛒 Buy, sell & exchange',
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

          // ---- Filter Chips (capsule style) ----
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.divider, width: 1),
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Obx(() => Row(
                children: filters.map((filter) {
                  final isSelected = controller.selectedFilter.value == filter['value'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter['label']!),
                      selected: isSelected,
                      onSelected: (_) => controller.applyFilter(filter['value']!),
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                        side: BorderSide(
                          color: isSelected ? AppColors.primary : AppColors.divider,
                          width: 1,
                        ),
                      ),
                      shadowColor: isSelected ? AppColors.primary.withOpacity(0.3) : null,
                      elevation: isSelected ? 4 : 0,
                    ),
                  );
                }).toList(),
              )),
            ),
          ),

          // ---- Classifieds Grid ----
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.classifieds.isEmpty) {
                return const LoadingWidget(message: 'Loading classifieds...');
              }

              if (controller.classifieds.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.storefront_outlined,
                  title: 'No Classifieds',
                  subtitle: 'Be the first to post something',
                  buttonText: 'Post Classified',
                  onButtonPressed: () => Get.to(() => PostClassifiedScreen()),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.refreshClassifieds(),
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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

  // ---- Modern Classified Card ----
  Widget _buildClassifiedCard(dynamic item) {
    final images = item.imageUrls;
    final type = item.type ?? 'sell';
    Color typeColor;
    switch (type.toLowerCase()) {
      case 'sell':
        typeColor = AppColors.success;
        break;
      case 'buy':
        typeColor = AppColors.primary;
        break;
      case 'rent':
        typeColor = AppColors.info;
        break;
      case 'free':
        typeColor = AppColors.accent;
        break;
      case 'lost':
        typeColor = AppColors.error;
        break;
      case 'found':
        typeColor = AppColors.warning;
        break;
      default:
        typeColor = AppColors.textSecondary;
    }

    return GestureDetector(
      onTap: () => Get.to(() => ClassifiedDetailScreen(classifiedId: item.id)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border(
            top: BorderSide(color: typeColor, width: 6),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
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
                      ? Image.network(
                    images.first,
                    fit: BoxFit.cover,
                    errorBuilder: (_, error, stackTrace) => Container(
                      color: AppColors.background,
                      child: const Icon(
                        Icons.image,
                        size: 40,
                        color: AppColors.textHint,
                      ),
                    ),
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
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: typeColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        type.toUpperCase(),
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

// ---- Curved Header Clipper ----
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

