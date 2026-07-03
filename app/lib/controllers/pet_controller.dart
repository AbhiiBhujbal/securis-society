import 'dart:io';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/pet_model.dart';
import '../utils/helpers.dart';

class PetController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isDetailLoading = false.obs;
  final RxList<PetModel> pets = <PetModel>[].obs;
  final RxList<PetModel> myPets = <PetModel>[].obs;
  final Rx<PetModel?> selectedPet = Rx<PetModel?>(null);
  final RxInt selectedTabIndex = 0.obs;
  final RxList<PetModel> societyPets = <PetModel>[].obs;
  final RxList<VaccinationRecord> vaccinations = <VaccinationRecord>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchPets();
    _loadSocietyPets();
  }

  Future<void> fetchPets() async {
    isLoading.value = true;

    final response = await ApiClient.get('pets');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        pets.value = data
            .map((e) =>
                PetModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else if (data is Map && data['items'] is List) {
        pets.value = (data['items'] as List)
            .map((e) =>
                PetModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch pets');
    }

    isLoading.value = false;
  }

  Future<void> fetchMyPets() async {
    isLoading.value = true;

    final response = await ApiClient.get('pets/my');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        myPets.value = data
            .map((e) =>
                PetModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else if (data is Map && data['items'] is List) {
        myPets.value = (data['items'] as List)
            .map((e) =>
                PetModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch your pets');
    }

    isLoading.value = false;
  }

  Future<bool> registerPet(Map<String, String> data, File? photo) async {
    isSubmitting.value = true;

    final response = await ApiClient.uploadFiles(
      'pets',
      fields: data,
      files: photo != null ? {'photo': photo} : null,
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Pet registered successfully');
      fetchPets();
      fetchMyPets();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to register pet');
      return false;
    }
  }

  Future<bool> updatePet(
      int id, Map<String, String> data, File? photo) async {
    isSubmitting.value = true;

    final response = await ApiClient.uploadFiles(
      'pets/$id',
      fields: {...data, '_method': 'PUT'},
      files: photo != null ? {'photo': photo} : null,
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Pet updated successfully');
      fetchPets();
      fetchMyPets();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update pet');
      return false;
    }
  }

  Future<bool> deletePet(int id) async {
    final response = await ApiClient.delete('pets/$id');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Pet removed');
      fetchPets();
      fetchMyPets();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to remove pet');
      return false;
    }
  }

  Future<void> refreshPets() async {
    await fetchPets();
    await _loadSocietyPets();
  }

  Future<void> refreshMyPets() async {
    await fetchMyPets();
  }

  Future<void> _loadSocietyPets() async {
    final response = await ApiClient.get('pets/society');
    if (response['success'] == true) {
      final data = response['data'];
      final petsList = data is Map ? (data['pets'] ?? []) : (data is List ? data : []);
      societyPets.value = (petsList as List)
          .map((e) => PetModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      // Fallback: use all pets as society pets
      societyPets.value = pets.toList();
    }
  }

  Future<void> getPetDetail(int petId) async {
    isDetailLoading.value = true;
    final response = await ApiClient.get('pets/$petId');
    if (response['success'] == true && response['data'] != null) {
      selectedPet.value =
          PetModel.fromJson(Map<String, dynamic>.from(response['data']));
      // Parse vaccinations from response
      final vaccList = response['data']['vaccinations'];
      if (vaccList is List) {
        vaccinations.value = vaccList
            .map((v) =>
                VaccinationRecord.fromJson(Map<String, dynamic>.from(v)))
            .toList();
      } else {
        vaccinations.clear();
      }
    }
    isDetailLoading.value = false;
  }

  Future<bool> addVaccination(int petId, {
    required String vaccineName,
    required String dateAdministered,
    String? nextDueDate,
  }) async {
    isSubmitting.value = true;

    // Build updated vaccination list
    final currentVaccinations = vaccinations
        .map((v) => {'name': v.name, 'date': v.date, 'next_due_date': v.nextDueDate})
        .toList();
    currentVaccinations.add({
      'name': vaccineName,
      'date': dateAdministered,
      'next_due_date': nextDueDate,
    });

    final response = await ApiClient.put('pets/$petId', body: {
      'vaccination_json': currentVaccinations,
    });

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Vaccination record added');
      await getPetDetail(petId);
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to add vaccination');
      return false;
    }
  }

  void editPet(PetModel pet) {
    Get.toNamed('/pets/register', arguments: pet);
  }
}

class VaccinationRecord {
  final int? id;
  final String? name;
  final String? date;
  final String? nextDueDate;

  VaccinationRecord({this.id, this.name, this.date, this.nextDueDate});

  factory VaccinationRecord.fromJson(Map<String, dynamic> json) {
    return VaccinationRecord(
      id: json['id'],
      name: json['name'],
      date: json['date'],
      nextDueDate: json['next_due_date'],
    );
  }
}
