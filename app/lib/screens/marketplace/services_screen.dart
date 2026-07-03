import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/marketplace_controller.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import 'service_detail_screen.dart';

class ServicesScreen extends StatelessWidget {
  ServicesScreen({super.key});

  final controller = Get.put(MarketplaceController());

  @override
  Widget build(BuildContext context) {
    controller.fetchProviders();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Service Providers'),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddProviderDialog(),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Obx(() {
        if (controller.isServicesLoading.value &&
            controller.providers.isEmpty) {
          return const LoadingWidget(
              message: 'Loading service providers...');
        }

        if (controller.providers.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.handyman_outlined,
            title: 'No Service Providers',
            subtitle:
                'Add service providers for your community',
            buttonText: 'Add Provider',
            onButtonPressed: () => _showAddProviderDialog(),
          );
        }

        // Group by category
        final grouped = <String, List>{};
        for (final p in controller.providers) {
          final cat = p.serviceCategory ?? 'Other';
          grouped.putIfAbsent(cat, () => []).add(p);
        }

        final categories = grouped.keys.toList()..sort();

        return RefreshIndicator(
          onRefresh: () => controller.fetchProviders(),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            itemBuilder: (context, catIndex) {
              final category = categories[catIndex];
              final providers = grouped[category]!;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (catIndex > 0) const SizedBox(height: 16),
                  Text(
                    category.capitalizeFirst ?? category,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...providers.map((provider) =>
                      _buildProviderCard(provider)),
                ],
              );
            },
          ),
        );
      }),
    );
  }

  Widget _buildProviderCard(dynamic provider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () =>
            Get.to(() => ServiceDetailScreen(providerId: provider.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primaryLight,
                backgroundImage: provider.photo != null &&
                        provider.photo!.isNotEmpty
                    ? NetworkImage(provider.photo!)
                    : null,
                child: provider.photo == null || provider.photo!.isEmpty
                    ? Text(
                        provider.name[0].toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            provider.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (provider.isVerified) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.verified,
                              size: 16, color: AppColors.primary),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      provider.serviceCategory ?? 'General',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _buildStars(provider.avgRating),
                        const SizedBox(width: 6),
                        Text(
                          '${provider.avgRating.toStringAsFixed(1)} (${provider.totalReviews})',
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
              const Icon(Icons.chevron_right,
                  color: AppColors.textHint),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStars(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < rating.floor()) {
          return const Icon(Icons.star,
              size: 14, color: AppColors.warning);
        } else if (index < rating.ceil() && rating % 1 != 0) {
          return const Icon(Icons.star_half,
              size: 14, color: AppColors.warning);
        } else {
          return Icon(Icons.star_border,
              size: 14, color: Colors.grey.shade400);
        }
      }),
    );
  }

  void _showAddProviderDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'Plumber';

    final categories = [
      'Plumber',
      'Electrician',
      'Carpenter',
      'Painter',
      'AC Repair',
      'Pest Control',
      'Cleaning',
      'Gardening',
      'Appliance Repair',
      'IT Support',
      'Other',
    ];

    Get.dialog(
      AlertDialog(
        title: const Text('Add Service Provider'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Provider Name',
                  hintText: 'e.g. Ram Plumbing Services',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: category,
                items: categories
                    .map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(c),
                        ))
                    .toList(),
                onChanged: (val) => category = val ?? 'Other',
                decoration:
                    const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty || phoneCtrl.text.isEmpty) {
                Get.snackbar('Error', 'Name and phone are required',
                    backgroundColor: AppColors.error,
                    colorText: Colors.white,
                    snackPosition: SnackPosition.BOTTOM,
                    margin: const EdgeInsets.all(12));
                return;
              }

              final data = <String, String>{
                'name': nameCtrl.text.trim(),
                'service_category': category,
                'phone': phoneCtrl.text.trim(),
                'description': descCtrl.text.trim(),
              };

              final success =
                  await controller.addProvider(data, null);
              if (success) Get.back();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
