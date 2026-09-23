import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/marketplace_model.dart';
import '../utils/helpers.dart';

class MarketplaceController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isDetailLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isServicesLoading = false.obs;
  final RxBool isServiceDetailLoading = false.obs;
  final RxBool isReviewSubmitting = false.obs;
  final RxList<ClassifiedModel> classifieds = <ClassifiedModel>[].obs;
  final Rx<ClassifiedModel?> selectedClassified = Rx<ClassifiedModel?>(null);
  final RxList<ServiceProviderModel> providers = <ServiceProviderModel>[].obs;
  final Rx<ServiceProviderModel?> selectedProvider =
  Rx<ServiceProviderModel?>(null);
  final RxList<ServiceReviewModel> reviews = <ServiceReviewModel>[].obs;
  final RxString selectedFilter = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;

  // Residents list for search
  final RxList<Map<String, dynamic>> residents =
      <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchClassifieds();
  }

  // ── Classifieds ──────────────────────────────────────────

  Future<void> fetchClassifieds({String? type, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      classifieds.clear();
    }
    currentPage.value = page;

    final params = <String, String>{'page': page.toString()};
    if (type != null && type != 'all') {
      params['type'] = type;
    }

    final response =
    await ApiClient.get('marketplace/classifieds', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final items = data
            .map(
                (e) => ClassifiedModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          classifieds.value = items;
        } else {
          classifieds.addAll(items);
        }
        hasMore.value = items.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final items = (data['items'] as List)
            .map(
                (e) => ClassifiedModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          classifieds.value = items;
        } else {
          classifieds.addAll(items);
        }
        hasMore.value = items.length >= 15;
      }
    }
    isLoading.value = false;
  }

  Future<void> getClassifiedDetail(int id) async {
    isDetailLoading.value = true;
    final response = await ApiClient.get('marketplace/classifieds/$id');

    if (response['success'] == true && response['data'] != null) {
      selectedClassified.value =
          ClassifiedModel.fromJson(Map<String, dynamic>.from(response['data']));
    }
    isDetailLoading.value = false;
  }

  // Future<bool> postClassified(
  //     Map<String, String> data,
  //     List<File> images,
  //     ) async {
  //   try {
  //     isSubmitting.value = true;
  //
  //     final response = await ApiClient.uploadFiles(
  //       'marketplace/classifieds',
  //       fields: data,
  //       fileList: images.isNotEmpty ? images : null,
  //       fileFieldName: 'images',
  //     );
  //
  //     final res = response is Map ? response : null;
  //
  //     if (res != null && res['success'] == true) {
  //       AppHelpers.showSuccess('Classified posted successfully');
  //
  //       await fetchClassifieds(type: selectedFilter.value);
  //
  //       return true;
  //     } else {
  //       AppHelpers.showError('Failed to post classified');
  //       return false;
  //     }
  //   } catch (e) {
  //     AppHelpers.showError('Something went wrong');
  //     print(e);
  //     return false;
  //   } finally {
  //     isSubmitting.value = false;
  //   }
  // }////////////


  Future<bool> postClassified(
      Map<String, String> data,
      List<File> images,
      ) async {
    try {
      isSubmitting.value = true;

      print('===== CLASSIFIED UPLOAD =====');
      print('Fields: $data');
      print('Images count: ${images.length}');

      for (final image in images) {
        print('Image path: ${image.path}');
        print('Image exists: ${await image.exists()}');
        print('Image size: ${await image.length()} bytes');
      }

      final response = await ApiClient.uploadFiles(
        'marketplace/classifieds',
        fields: data,
        fileList: images.isNotEmpty ? images : null,
        fileFieldName: 'images[]',
      );

      print('===== UPLOAD RESPONSE =====');
      print(response);

      final res = response is Map ? response : null;

      if (res != null && res['success'] == true) {
        AppHelpers.showSuccess(
          res['message'] ?? 'Classified posted successfully',
        );

        await fetchClassifieds(
          type: selectedFilter.value,
        );

        return true;
      }

      AppHelpers.showError(
        res?['message'] ?? 'Failed to post classified',
      );

      return false;
    } catch (e, stackTrace) {
      print('===== CLASSIFIED UPLOAD ERROR =====');
      print(e);
      print(stackTrace);

      AppHelpers.showError(
        'Something went wrong while uploading image',
      );

      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> markAsSold(int id) async {
    try {
      final response = await ApiClient.put(
        'marketplace/classifieds/$id/mark-sold',
        body: {},
      );

      final data = response is Map ? response : null;

      if (data != null && data['success'] == true) {
        AppHelpers.showSuccess('Marked as sold');

        await getClassifiedDetail(id);
        await fetchClassifieds(type: selectedFilter.value);

        return true;
      } else {
        AppHelpers.showError(data?['message'] ?? 'Failed to update');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      print('markAsSold error: $e');
      return false;
    }
  }

  Future<bool> deleteClassified(int id) async {
    final response =
    await ApiClient.delete('marketplace/classifieds/$id');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Classified deleted');
      fetchClassifieds(type: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to delete');
      return false;
    }
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchClassifieds(type: filter);
  }

  Future<void> loadMore() async {
    if (hasMore.value && !isLoading.value) {
      await fetchClassifieds(
        type: selectedFilter.value,
        page: currentPage.value + 1,
      );
    }
  }

  // ── Service Providers ────────────────────────────────────

  Future<void> fetchProviders() async {
    isServicesLoading.value = true;
    final response = await ApiClient.get('marketplace/services');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        providers.value = data
            .map((e) => ServiceProviderModel.fromJson(
            Map<String, dynamic>.from(e)))
            .toList();
      }
    }
    isServicesLoading.value = false;
  }

  Future<void> getProviderDetail(int id) async {
    isServiceDetailLoading.value = true;
    final response = await ApiClient.get('marketplace/services/$id');

    if (response['success'] == true && response['data'] != null) {
      selectedProvider.value = ServiceProviderModel.fromJson(
          Map<String, dynamic>.from(response['data']));
    }
    isServiceDetailLoading.value = false;
  }

  Future<void> fetchReviews(int providerId) async {
    final response =
    await ApiClient.get('marketplace/services/$providerId/reviews');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        reviews.value = data
            .map((e) => ServiceReviewModel.fromJson(
            Map<String, dynamic>.from(e)))
            .toList();
      }
    }
  }

  Future<bool> addReview({
    required int providerId,
    required double rating,
    String? review,
  }) async {
    isReviewSubmitting.value = true;
    final requestBody = {
      'provider_id': providerId,
      'rating': rating,
      'review': review ?? '',
    };
    final response = await ApiClient.post(
      'marketplace/$providerId/reviews',
      body: requestBody,
    );
    isReviewSubmitting.value = false;
    if (response['success'] == true) {
      AppHelpers.showSuccess('Review added');
      fetchReviews(providerId);
      getProviderDetail(providerId);
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to add review');
      return false;
    }
  }

  Future<bool> addProvider(Map<String, String> data, File? photo) async {
    isSubmitting.value = true;

    try {
      final response = await ApiClient.uploadFiles(
        'marketplace/services',
        fields: data,
        files: photo != null ? {'photo': photo} : null,
      );
      if (response['success'] == true) {
        AppHelpers.showSuccess(
          response['message'] ?? 'Service provider added',
        );
        await fetchProviders();
        if (Get.isDialogOpen == true) {
          Navigator.of(Get.overlayContext!).pop();
        }        return true;
      } else {
        AppHelpers.showError(
          response['message'] ?? 'Failed to add service provider',
        );
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> updateClassified(int id, Map<String, String> data,
      List<File> images) async {
    isSubmitting.value = true;

    final response = await ApiClient.uploadFiles(
      'marketplace/classifieds/$id',
      fields: {...data, '_method': 'PUT'},
      fileList: images.isNotEmpty ? images : null,
      fileFieldName: 'images',
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Classified updated successfully');
      fetchClassifieds(type: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update classified');
      return false;
    }
  }

  // ── Carpool ────────────────────────────────────────────────

  final RxBool isCarpoolLoading = false.obs;
  final RxList<CarpoolModel> carpools = <CarpoolModel>[].obs;

  Future<void> fetchCarpool({String? type}) async {
    isCarpoolLoading.value = true;

    final params = <String, String>{};
    if (type != null && type != 'all') {
      params['type'] = type;
    }

    final response =
    await ApiClient.get('marketplace/carpool', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        carpools.value = data
            .map((e) =>
            CarpoolModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else if (data is Map && data['items'] is List) {
        carpools.value = (data['items'] as List)
            .map((e) =>
            CarpoolModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    }
    isCarpoolLoading.value = false;
  }

  Future<bool> createCarpool(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
    await ApiClient.post('marketplace/carpool', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Carpool listing created');
      fetchCarpool();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to create carpool listing');
      return false;
    }
  }

  Future<bool> updateCarpool(int id, Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
    await ApiClient.put('marketplace/carpool/$id', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Carpool listing updated');
      fetchCarpool();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update carpool listing');
      return false;
    }
  }

  Future<bool> deleteCarpool(int id) async {
    final response =
    await ApiClient.delete('marketplace/carpool/$id');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Carpool listing deleted');
      fetchCarpool();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to delete carpool listing');
      return false;
    }
  }

  // ── Residents for member selection ───────────────────────

  Future<void> fetchResidents({String? search}) async {
    final params = <String, String>{};
    if (search != null && search.isNotEmpty) {
      params['search'] = search;
    }

    final response = await ApiClient.get('resident/list', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        residents.value =
            data.map((e) => Map<String, dynamic>.from(e)).toList();
      }
    }
  }

  Future<void> refreshClassifieds() async {
    await fetchClassifieds(type: selectedFilter.value);
  }
}