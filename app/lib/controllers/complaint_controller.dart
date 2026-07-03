import 'dart:io';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/complaint_model.dart';
import '../utils/helpers.dart';

class ComplaintController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isDetailLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isCategoriesLoading = false.obs;
  final RxList<ComplaintModel> complaints = <ComplaintModel>[].obs;
  final Rx<ComplaintModel?> selectedComplaint = Rx<ComplaintModel?>(null);
  final RxList<ComplaintCategoryModel> categories =
      <ComplaintCategoryModel>[].obs;
  final RxString selectedFilter = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;

  // Reactive Integer for Dropdown Selection
  final RxnInt selectedCategoryId = RxnInt();

  @override
  void onInit() {
    super.onInit();
    fetchComplaints();
    fetchCategories(); // ✅ ADD THIS - This will load categories
  }

  Future<void> fetchComplaints({String? status, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      complaints.clear();
    }
    currentPage.value = page;

    final params = <String, String>{
      'page': page.toString(),
    };
    if (status != null && status != 'all') {
      params['status'] = status;
    }

    final response = await ApiClient.get('complaints', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newComplaints = data
            .map((e) =>
            ComplaintModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          complaints.value = newComplaints;
        } else {
          complaints.addAll(newComplaints);
        }
        hasMore.value = newComplaints.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final newComplaints = (data['items'] as List)
            .map((e) =>
            ComplaintModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          complaints.value = newComplaints;
        } else {
          complaints.addAll(newComplaints);
        }
        hasMore.value = newComplaints.length >= 15;
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch complaints');
    }

    isLoading.value = false;
  }

  Future<void> getComplaintDetail(int id) async {
    isDetailLoading.value = true;
    final response = await ApiClient.get('complaints/$id');

    if (response['success'] == true && response['data'] != null) {
      selectedComplaint.value =
          ComplaintModel.fromJson(Map<String, dynamic>.from(response['data']));
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to load complaint details');
    }

    isDetailLoading.value = false;
  }

  Future<void> fetchCategories() async {
    isCategoriesLoading.value = true;

    try {
      final response = await ApiClient.get('complaints/categories');
      print('📡 Categories Response: $response'); // Debug log

      if (response['success'] == true) {
        final data = response['data'];
        if (data is List) {
          categories.value = data
              .map((e) =>
              ComplaintCategoryModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          print('✅ Loaded ${categories.length} categories'); // Debug log
          print('📋 Categories: ${categories.map((c) => c.name).toList()}'); // Debug log
        } else {
          print('⚠️ Data is not a List: ${data.runtimeType}');
        }
      } else {
        print('❌ API Error: ${response['message']}');
      }
    } catch (e) {
      print('❌ Exception: $e');
    }

    isCategoriesLoading.value = false;
  }

  Future<bool> raiseComplaint(Map<String, String> data,
      List<File> images) async {
    isSubmitting.value = true;

    final response = await ApiClient.uploadFiles(
      'complaints',
      fields: data,
      fileList: images.isNotEmpty ? images : null,
      fileFieldName: 'images',
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Complaint raised successfully');
      fetchComplaints(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to raise complaint');
      return false;
    }
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchComplaints(status: filter);
  }

  Future<void> loadMore() async {
    if (hasMore.value && !isLoading.value) {
      await fetchComplaints(
        status: selectedFilter.value,
        page: currentPage.value + 1,
      );
    }
  }

  Future<void> refreshComplaints() async {
    await fetchComplaints(status: selectedFilter.value);
  }
}