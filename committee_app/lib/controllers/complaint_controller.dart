import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../models/complaint_model.dart';
import '../utils/helpers.dart';

class ComplaintController extends GetxController {
  // Complaints list
  final allComplaints = <ComplaintModel>[].obs;
  final filteredComplaints = <ComplaintModel>[].obs;

  // Detail
  final complaintDetail = Rxn<Map<String, dynamic>>();
  final complaintHistory = <Map<String, dynamic>>[].obs;

  // Categories
  final categories = <ComplaintCategoryModel>[].obs;

  // Stats
  final totalComplaints = 0.obs;
  final pendingComplaints = 0.obs;
  final inProgressComplaints = 0.obs;
  final resolvedComplaints = 0.obs;
  final closedComplaints = 0.obs;
  final avgResolutionHours = 0.0.obs;

  // Filters
  final searchController = TextEditingController();
  final searchQuery = ''.obs;
  final filterStatus = ''.obs;
  final filterPriority = ''.obs;
  final filterCategory = ''.obs;

  // Assign form
  final assigneeController = TextEditingController();
  final resolutionNoteController = TextEditingController();

  // Category form
  final categoryNameController = TextEditingController();
  final categorySlaController = TextEditingController();

  // State
  final isLoading = false.obs;
  final isDetailLoading = false.obs;
  final isStatsLoading = false.obs;

  // Pagination
  final currentPage = 1.obs;
  final totalPages = 1.obs;
  final hasMore = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchComplaints();
    fetchCategories();
    fetchStats();

    debounce(searchQuery, (_) => _applyLocalFilters(),
        time: const Duration(milliseconds: 400));
  }

  @override
  void onClose() {
    searchController.dispose();
    assigneeController.dispose();
    resolutionNoteController.dispose();
    categoryNameController.dispose();
    categorySlaController.dispose();
    super.onClose();
  }

  // Fetch complaints
  Future<void> fetchComplaints({bool refresh = false}) async {
    if (refresh) {
      currentPage.value = 1;
      allComplaints.clear();
    }

    isLoading.value = true;
    try {
      final params = <String, String>{
        'page': currentPage.value.toString(),
        'limit': '30',
      };

      if (filterStatus.value.isNotEmpty) {
        params['status'] = filterStatus.value;
      }
      if (filterPriority.value.isNotEmpty) {
        params['priority'] = filterPriority.value;
      }
      if (filterCategory.value.isNotEmpty) {
        params['category'] = filterCategory.value;
      }

      final response = await ApiClient.get(
        '${ApiConfig.complaints}/list',
        params: params,
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final list = data is List ? data : data['complaints'] ?? [];
        final complaints = (list as List)
            .map((e) => ComplaintModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (refresh || currentPage.value == 1) {
          allComplaints.value = complaints;
        } else {
          allComplaints.addAll(complaints);
        }

        totalPages.value = data is Map ? (data['total_pages'] ?? 1) : 1;
        hasMore.value = currentPage.value < totalPages.value;

        _applyLocalFilters();
      }
    } catch (e) {
      AppHelpers.showError('Failed to fetch complaints');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || isLoading.value) return;
    currentPage.value++;
    await fetchComplaints();
  }

  // Fetch complaint detail
  Future<void> fetchComplaintDetail(int complaintId) async {
    isDetailLoading.value = true;
    try {
      final response = await ApiClient.get(
        '${ApiConfig.complaints}/$complaintId',
      );

      if (response['success'] == true && response['data'] != null) {
        complaintDetail.value = Map<String, dynamic>.from(response['data']);

        // Fetch history/timeline
        if (response['data']['history'] != null) {
          complaintHistory.value = (response['data']['history'] as List)
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (e) {
      AppHelpers.showError('Failed to load complaint details');
    } finally {
      isDetailLoading.value = false;
    }
  }

  // Assign complaint to staff/vendor
  Future<bool> assignComplaint(int complaintId, {
    required int assigneeId,
    String? note,
  }) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.post(
        '${ApiConfig.complaints}/$complaintId/assign',
        body: {
          'assigned_to': assigneeId,
          if (note != null) 'note': note,
        },
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Complaint assigned successfully');
        fetchComplaintDetail(complaintId);
        fetchComplaints(refresh: true);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to assign complaint');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Update complaint status
  Future<bool> updateComplaintStatus(int complaintId, String status, {
    String? note,
  }) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.put(
        '${ApiConfig.complaints}/$complaintId/status',
        body: {
          'status': status,
          if (note != null) 'note': note,
        },
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Complaint status updated');
        fetchComplaintDetail(complaintId);
        fetchComplaints(refresh: true);
        fetchStats();
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to update status');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Resolve complaint
  Future<bool> resolveComplaint(int complaintId, {required String resolutionNote}) async {
    return updateComplaintStatus(complaintId, 'resolved', note: resolutionNote);
  }

  // Close complaint
  Future<bool> closeComplaint(int complaintId, {String? note}) async {
    return updateComplaintStatus(complaintId, 'closed', note: note);
  }

  // Fetch complaint categories
  Future<void> fetchCategories() async {
    try {
      final response = await ApiClient.get(
        '${ApiConfig.complaints}/categories',
      );

      if (response['success'] == true && response['data'] != null) {
        final list = response['data'] is List
            ? response['data']
            : response['data']['categories'] ?? [];
        categories.value = (list as List)
            .map((e) => ComplaintCategoryModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      // Silently fail
    }
  }

  // Create complaint category
  Future<bool> createCategory({
    required String name,
    int? slaHours,
  }) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.post(
        '${ApiConfig.complaints}/categories',
        body: {
          'name': name,
          if (slaHours != null) 'sla_hours': slaHours,
        },
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Category created');
        fetchCategories();
        categoryNameController.clear();
        categorySlaController.clear();
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to create category');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Update complaint category
  Future<bool> updateCategory(int categoryId, {
    required String name,
    int? slaHours,
  }) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.put(
        '${ApiConfig.complaints}/categories/$categoryId',
        body: {
          'name': name,
          if (slaHours != null) 'sla_hours': slaHours,
        },
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Category updated');
        fetchCategories();
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to update category');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Delete complaint category
  Future<bool> deleteCategory(int categoryId) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.delete(
        '${ApiConfig.complaints}/categories/$categoryId',
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Category deleted');
        categories.removeWhere((c) => c.id == categoryId);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to delete category');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Fetch complaint stats
  Future<void> fetchStats() async {
    isStatsLoading.value = true;
    try {
      final response = await ApiClient.get(
        '${ApiConfig.complaints}/stats',
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        totalComplaints.value = data['total'] ?? 0;
        pendingComplaints.value = data['pending'] ?? 0;
        inProgressComplaints.value = data['in_progress'] ?? 0;
        resolvedComplaints.value = data['resolved'] ?? 0;
        closedComplaints.value = data['closed'] ?? 0;
        avgResolutionHours.value = (data['avg_resolution_hours'] ?? 0).toDouble();
      }
    } catch (e) {
      // Silently fail
    } finally {
      isStatsLoading.value = false;
    }
  }

  // Local filters
  void _applyLocalFilters() {
    var result = List<ComplaintModel>.from(allComplaints);

    if (searchQuery.value.isNotEmpty) {
      final q = searchQuery.value.toLowerCase();
      result = result.where((c) {
        return c.title.toLowerCase().contains(q) ||
            (c.categoryName ?? '').toLowerCase().contains(q) ||
            (c.assignedToName ?? '').toLowerCase().contains(q);
      }).toList();
    }

    filteredComplaints.value = result;
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
  }

  void setStatusFilter(String status) {
    filterStatus.value = status;
    fetchComplaints(refresh: true);
  }

  void setPriorityFilter(String priority) {
    filterPriority.value = priority;
    fetchComplaints(refresh: true);
  }

  void setCategoryFilter(String category) {
    filterCategory.value = category;
    fetchComplaints(refresh: true);
  }

  void clearFilters() {
    filterStatus.value = '';
    filterPriority.value = '';
    filterCategory.value = '';
    searchQuery.value = '';
    searchController.clear();
    fetchComplaints(refresh: true);
  }
}
