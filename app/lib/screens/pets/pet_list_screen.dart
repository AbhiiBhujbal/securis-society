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
                          'Pets',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.add, color: Colors.white),
                          onPressed: () => Get.to(() => const RegisterPetScreen()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '🐾 Meet the furry residents',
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.divider, width: 1),
              ),
            ),
            child: Obx(() => Row(
              children: [
                Expanded(child: _tabButton('Society Pets', 0)),
                Expanded(child: _tabButton('My Pets', 1)),
              ],
            )),
          ),

          // ---- Content ----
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

  // ---- Tab Button (capsule style) ----
  Widget _tabButton(String label, int index) {
    final isSelected = controller.selectedTabIndex.value == index;
    return GestureDetector(
      onTap: () => controller.selectedTabIndex.value = index,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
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
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  // ---- Society Pets Tab ----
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

  // ---- My Pets Tab ----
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

  // ---- Modern Pet Card with left border ----
  Widget _buildPetCard(dynamic pet, {bool showOwner = false}) {
    // Determine border color based on species
    Color borderColor;
    switch (pet.species?.toLowerCase()) {
      case 'dog':
        borderColor = const Color(0xFF1565C0); // Blue
        break;
      case 'cat':
        borderColor = const Color(0xFFFF6F00); // Orange
        break;
      case 'bird':
        borderColor = const Color(0xFF2E7D32); // Green
        break;
      case 'fish':
        borderColor = const Color(0xFF00838F); // Teal
        break;
      case 'rabbit':
        borderColor = const Color(0xFF6A1B9A); // Purple
        break;
      default:
        borderColor = AppColors.primary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: borderColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.to(() => PetDetailScreen(petId: pet.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Expanded(
              flex: 3,
              child: SizedBox(
                width: double.infinity,
                child: pet.photoUrl != null && pet.photoUrl!.isNotEmpty
                    ? Image.network(
                  "${ApiConfig.imageBaseUrl}${pet.photoUrl!}",
                  fit: BoxFit.cover,
                  errorBuilder: (_, error, stackTrace) =>
                      _buildPetPlaceholder(pet.species),
                )
                    : _buildPetPlaceholder(pet.species),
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

  // ---- Placeholder ----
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

  // ---- Icon helper ----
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







