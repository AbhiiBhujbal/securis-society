import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:xrda3_society/api/api_config.dart';
import '../../controllers/pet_controller.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/loading_widget.dart';

class PetDetailScreen extends StatelessWidget {
  final int petId;

  PetDetailScreen({super.key, required this.petId});

  final controller = Get.find<PetController>();

  @override
  Widget build(BuildContext context) {
    controller.getPetDetail(petId);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Pet Details'),
      body: Obx(() {
        if (controller.isDetailLoading.value) {
          return const LoadingWidget(message: 'Loading pet details...');
        }

        final pet = controller.selectedPet.value;
        if (pet == null) {
          return const Center(
            child: Text('Pet not found',
                style: TextStyle(color: AppColors.textSecondary)),
          );
        }

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPetPhoto(pet),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildNameSection(pet),
                    const SizedBox(height: 16),
                    _buildDetailsCard(pet),
                    const SizedBox(height: 16),
                    _buildOwnerCard(pet),
                    const SizedBox(height: 16),
                    _buildVaccinationSection(pet),
                    if (pet.isOwner == true) ...[
                      const SizedBox(height: 24),
                      _buildActionButtons(pet),
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildPetPhoto(dynamic pet) {
    return SizedBox(
      height: 250,
      width: double.infinity,
      child: pet.photoUrl != null && pet.photoUrl!.isNotEmpty
          ? Image.network(
        "${ApiConfig.imageBaseUrl}${pet.photoUrl!}",
        fit: BoxFit.cover,
        errorBuilder: (_, error, stackTrace) {
          return _buildPhotoPlaceholder(pet);
        },
      )
          : _buildPhotoPlaceholder(pet),
    );
  }

  Widget _buildPhotoPlaceholder(dynamic pet) {
    return Container(
      color: AppColors.primaryLight,
      child: Center(
        child: Icon(
          _getSpeciesIcon(pet.species),
          size: 80,
          color: AppColors.primary.withOpacity(0.5),
        ),
      ),
    );
  }

  Widget _buildNameSection(dynamic pet) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pet.name ?? 'Unnamed',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    _getSpeciesIcon(pet.species),
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    pet.species?.toString().capitalizeFirst ?? '',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (pet.breed != null && pet.breed!.isNotEmpty) ...[
                    const Text(' - ',
                        style: TextStyle(color: AppColors.textSecondary)),
                    Text(
                      pet.breed!,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (pet.isNeutered == true)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.approvedBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check, size: 14, color: AppColors.success),
                SizedBox(width: 4),
                Text(
                  'Neutered',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDetailsCard(dynamic pet) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Details',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            _detailRow('Name', pet.name ?? '-'),
            _detailRow('Species', pet.species?.toString().capitalizeFirst ?? '-'),
            _detailRow('Breed', pet.breed ?? '-'),
            _detailRow('Age',pet.ageYears?.toString() ?? '-'),
            _detailRow('Color', pet.color ?? '-'),
            _detailRow('Registration No.', pet.registrationNumber ?? '-'),
            _detailRow('Neutered', pet.isNeutered == true ? 'Yes' : 'No'),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOwnerCard(dynamic pet) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.person, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Owner',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    pet.ownerName ?? 'Unknown',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (pet.flatNumber != null)
                    Text(
                      'Flat ${pet.flatNumber}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVaccinationSection(dynamic pet) {
    final vaccinations = controller.vaccinations;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Vaccination Records',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (pet.isOwner == true)
                  TextButton.icon(
                    onPressed: () => _showAddVaccinationSheet(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Obx(() {
              if (vaccinations.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: Text(
                      'No vaccination records',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: vaccinations.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final vacc = vaccinations[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.approvedBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.vaccines,
                          color: AppColors.success, size: 20),
                    ),
                    title: Text(
                      vacc.name ?? 'Vaccination',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      AppHelpers.formatDate(vacc.date),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    trailing: vacc.nextDueDate != null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Next Due',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textHint,
                                ),
                              ),
                              Text(
                                AppHelpers.formatDate(vacc.nextDueDate),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.warning,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          )
                        : null,
                  );
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(dynamic pet) {
    return Row(
      children: [
        Expanded(
          child: CustomButton(
            text: 'Edit',
            onPressed: () => controller.editPet(pet),
            icon: Icons.edit_outlined,
            outlined: true,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: CustomButton(
            text: 'Delete',
            onPressed: () => _confirmDelete(),
            icon: Icons.delete_outline,
            color: AppColors.error,
          ),
        ),
      ],
    );
  }

  void _showAddVaccinationSheet() {
    final nameCtrl = TextEditingController();
    final dateCtrl = TextEditingController();
    final nextDueCtrl = TextEditingController();
    DateTime? selectedDate;
    DateTime? selectedNextDue;

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Add Vaccination Record', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 20),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Vaccine Name',
                  hintText: 'e.g. Rabies, DHPP, Bordetella',
                  prefixIcon: const Icon(Icons.vaccines),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: dateCtrl,
                readOnly: true,
                onTap: () async {
                  final date = await showDatePicker(
                    context: Get.context!,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    selectedDate = date;
                    dateCtrl.text = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Date Administered',
                  prefixIcon: const Icon(Icons.calendar_today),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nextDueCtrl,
                readOnly: true,
                onTap: () async {
                  final date = await showDatePicker(
                    context: Get.context!,
                    initialDate: DateTime.now().add(const Duration(days: 365)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 1825)),
                  );
                  if (date != null) {
                    selectedNextDue = date;
                    nextDueCtrl.text = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Next Due Date (optional)',
                  prefixIcon: const Icon(Icons.event),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: Obx(() => ElevatedButton.icon(
                  onPressed: controller.isSubmitting.value ? null : () async {
                    if (nameCtrl.text.trim().isEmpty || dateCtrl.text.isEmpty) {
                      AppHelpers.showError('Please fill vaccine name and date');
                      return;
                    }
                    final success = await controller.addVaccination(
                      petId,
                      vaccineName: nameCtrl.text.trim(),
                      dateAdministered: dateCtrl.text,
                      nextDueDate: nextDueCtrl.text.isNotEmpty ? nextDueCtrl.text : null,
                    );
                    if (success) Get.back();
                  },
                  icon: controller.isSubmitting.value
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check),
                  label: Text(controller.isSubmitting.value ? 'Saving...' : 'Save Vaccination'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                )),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _confirmDelete() {
    Get.dialog(
      AlertDialog(
        title: const Text('Delete Pet'),
        content: const Text(
          'Are you sure you want to delete this pet record?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Get.back(); // Close dialog

              final success = await controller.deletePet(petId);


            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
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
