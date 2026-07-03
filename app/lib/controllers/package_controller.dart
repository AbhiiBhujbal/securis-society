import 'dart:io';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/package_model.dart';
import '../utils/helpers.dart';

class PackageController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxList<PackageModel> packages = <PackageModel>[].obs;
  final Rx<PackageModel?> selectedPackage = Rx<PackageModel?>(null);
  final RxString selectedFilter = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;

  // Stubs for log_package_screen
  final RxBool isFlatsLoading = false.obs;
  final RxList<Map<String, dynamic>> flats = <Map<String, dynamic>>[].obs;

  Future<void> fetchFlats() async {
    isFlatsLoading.value = true;
    final response = await ApiClient.get('flats');
    if (response['success'] == true && response['data'] is List) {
      flats.value = (response['data'] as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    isFlatsLoading.value = false;
  }

  @override
  void onInit() {
    super.onInit();
    fetchPackages();
  }

  Future<void> fetchPackages({String? status, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      packages.clear();
    }
    currentPage.value = page;

    final params = <String, String>{'page': page.toString()};
    if (status != null && status != 'all') {
      params['status'] = status;
    }

    final response = await ApiClient.get('packages', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final items = data
            .map((e) =>
                PackageModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          packages.value = items;
        } else {
          packages.addAll(items);
        }
        hasMore.value = items.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final items = (data['items'] as List)
            .map((e) =>
                PackageModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          packages.value = items;
        } else {
          packages.addAll(items);
        }
        hasMore.value = items.length >= 15;
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch packages');
    }

    isLoading.value = false;
  }

  Future<bool> logPackage(Map<String, String> data, File? photo) async {
    isSubmitting.value = true;

    final response = await ApiClient.uploadFiles(
      'packages',
      fields: data,
      files: photo != null ? {'photo': photo} : null,
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Package logged successfully');
      fetchPackages(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to log package');
      return false;
    }
  }

  Future<bool> notifyPackage(int id) async {
    final response = await ApiClient.post('packages/$id/notify');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Notification sent to resident');
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to send notification');
      return false;
    }
  }

  Future<bool> collectPackage(int id) async {
    final response = await ApiClient.post('packages/$id/collect');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Package marked as collected');
      fetchPackages(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to mark as collected');
      return false;
    }
  }

  Future<bool> returnPackage(int id) async {
    final response = await ApiClient.post('packages/$id/return');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Package marked as returned');
      fetchPackages(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to mark as returned');
      return false;
    }
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchPackages(status: filter);
  }

  Future<void> loadMore() async {
    if (hasMore.value && !isLoading.value) {
      await fetchPackages(
        status: selectedFilter.value,
        page: currentPage.value + 1,
      );
    }
  }

  Future<void> refreshPackages() async {
    await fetchPackages(status: selectedFilter.value);
  }
}
