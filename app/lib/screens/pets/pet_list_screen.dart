import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:xrda3_society/api/api_config.dart';
import '../../api/api_client.dart';
import '../../controllers/pet_controller.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import 'pet_detail_screen.dart';
import 'register_pet_screen.dart';

class PetListScreen extends StatelessWidget {
  PetListScreen({super.key});

  final controller = Get.put(PetController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Pets',
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () => Get.to(() => const RegisterPetScreen()),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTabBar(),
          Expanded(
            child: Obx(() {
              if (controller.selectedTabIndex.value == 0) {
                return _buildSocietyPetsTab();
              } else {
                return _buildMyPetsTab();
              }
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: AppColors.surface,
      child: Obx(() => Row(
            children: [
              Expanded(child: _tabButton('Society Pets', 0)),
              Expanded(child: _tabButton('My Pets', 1)),
            ],
          )),
    );
  }

  Widget _tabButton(String label, int index) {
    final isSelected = controller.selectedTabIndex.value == index;
    return InkWell(
      onTap: () => controller.selectedTabIndex.value = index,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildSocietyPetsTab() {
    return Obx(() {
      if (controller.isLoading.value && controller.societyPets.isEmpty) {
        return const LoadingWidget(message: 'Loading pets...');
      }

      if (controller.societyPets.isEmpty) {
        return const EmptyStateWidget(
          icon: Icons.pets,
          title: 'No Pets Registered',
          subtitle: 'No pets have been registered in the society yet',
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.refreshPets(),
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.8,
          ),
          itemCount: controller.societyPets.length,
          itemBuilder: (context, index) {
            final pet = controller.societyPets[index];
            return _buildPetCard(pet, showOwner: true);
          },
        ),
      );
    });
  }

  Widget _buildMyPetsTab() {
    return Obx(() {
      if (controller.isLoading.value && controller.myPets.isEmpty) {
        return const LoadingWidget(message: 'Loading your pets...');
      }

      if (controller.myPets.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.pets,
          title: 'No Pets',
          subtitle: 'You have not registered any pets yet',
          buttonText: 'Register Pet',
          onButtonPressed: () => Get.to(() => const RegisterPetScreen()),
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.refreshMyPets(),
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.8,
          ),
          itemCount: controller.myPets.length,
          itemBuilder: (context, index) {
            final pet = controller.myPets[index];
            return _buildPetCard(pet, showOwner: false);
          },
        ),
      );
    });
  }

  Widget _buildPetCard(dynamic pet, {bool showOwner = false}) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.to(() => PetDetailScreen(petId: pet.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: SizedBox(
                width: double.infinity,
                child: pet.photoUrl != null && pet.photoUrl!.isNotEmpty
                    ? Image.network(
                  "${ApiConfig.imageBaseUrl}${pet.photoUrl!}",
                  fit: BoxFit.cover,
                  errorBuilder: (_, error, stackTrace) {
                    print("Image Error: $error");
                    print(
                        "Image URL: ${ApiConfig.imageBaseUrl}${pet.photoUrl!}");
                    return _buildPetPlaceholder(pet.species);
                  },
                )
                    : _buildPetPlaceholder(pet.species),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _getSpeciesIcon(pet.species),
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            pet.name ?? 'Unnamed',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pet.breed ?? pet.species?.capitalizeFirst ?? '',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (showOwner && pet.ownerName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        pet.ownerName!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textHint,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPetPlaceholder(String? species) {
    return Container(
      color: AppColors.primaryLight.withOpacity(0.5),
      child: Center(
        child: Icon(
          _getSpeciesIcon(species),
          size: 40,
          color: AppColors.primary.withOpacity(0.5),
        ),
      ),
    );
  }

  IconData _getSpeciesIcon(String? species) {
    switch (species?.toLowerCase()) {
      case 'dog':
        return Icons.pets;
      case 'cat':
        return Icons.pets;
      case 'bird':
        return Icons.flutter_dash;
      case 'fish':
        return Icons.water;
      case 'rabbit':
        return Icons.cruelty_free;
      default:
        return Icons.pets;
    }
  }
}
