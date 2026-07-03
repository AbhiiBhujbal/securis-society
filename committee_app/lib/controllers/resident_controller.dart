import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../utils/helpers.dart';

class ResidentController extends GetxController {
  // Residents list
  final allResidents = <Map<String, dynamic>>[].obs;
  final filteredResidents = <Map<String, dynamic>>[].obs;
  final pendingResidents = <Map<String, dynamic>>[].obs;

  // Resident detail
  final residentDetail = Rxn<Map<String, dynamic>>();
  final residentFamily = <Map<String, dynamic>>[].obs;
  final residentVehicles = <Map<String, dynamic>>[].obs;
  final residentBills = <Map<String, dynamic>>[].obs;

  // Search and filter
  final searchController = TextEditingController();
  final searchQuery = ''.obs;
  final selectedTower = ''.obs;
  final selectedStatus = ''.obs;
  final towers = <String>[].obs;

  // State
  final isLoading = false.obs;
  final isDetailLoading = false.obs;
  final currentPage = 1.obs;
  final totalPages = 1.obs;
  final hasMore = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchResidents();
    fetchPendingApprovals();
    _fetchTowers();

    debounce(searchQuery, (_) => _applyFilters(),
        time: const Duration(milliseconds: 400));
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  // Fetch all residents
  Future<void> fetchResidents({bool refresh = false}) async {
    if (refresh) {
      currentPage.value = 1;
      allResidents.clear();
    }

    isLoading.value = true;
    try {
      final params = <String, String>{
        'page': currentPage.value.toString(),
        'limit': '30',
      };

      if (selectedTower.value.isNotEmpty) {
        params['tower'] = selectedTower.value;
      }
      if (selectedStatus.value.isNotEmpty) {
        params['status'] = selectedStatus.value;
      }

      final response = await ApiClient.get(
        '${ApiConfig.committee}/residents',
        params: params,
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final list = data is List ? data : data['residents'] ?? [];
        final residents = (list as List)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        if (refresh || currentPage.value == 1) {
          allResidents.value = residents;
        } else {
          allResidents.addAll(residents);
        }

        totalPages.value = data is Map ? (data['total_pages'] ?? 1) : 1;
        hasMore.value = currentPage.value < totalPages.value;

        _applyFilters();
      }
    } catch (e) {
      AppHelpers.showError('Failed to fetch residents');
    } finally {
      isLoading.value = false;
    }
  }

  // Load more residents
  Future<void> loadMore() async {
    if (!hasMore.value || isLoading.value) return;
    currentPage.value++;
    await fetchResidents();
  }

  // Fetch pending approvals
  Future<void> fetchPendingApprovals() async {
    try {
      final response = await ApiClient.get(
        '${ApiConfig.committee}/residents/pending',
      );

      if (response['success'] == true && response['data'] != null) {
        final list = response['data'] is List
            ? response['data']
            : response['data']['residents'] ?? [];
        pendingResidents.value = (list as List)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      // Silently fail
    }
  }

  // Fetch resident detail
  Future<void> fetchResidentDetail(int residentId) async {
    isDetailLoading.value = true;
    try {
      final response = await ApiClient.get(
        '${ApiConfig.committee}/residents/$residentId',
      );

      if (response['success'] == true && response['data'] != null) {
        residentDetail.value = Map<String, dynamic>.from(response['data']);

        // Parse nested data
        final data = response['data'];
        if (data['family'] != null && data['family'] is List) {
          residentFamily.value = (data['family'] as List)
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        if (data['vehicles'] != null && data['vehicles'] is List) {
          residentVehicles.value = (data['vehicles'] as List)
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        if (data['bills'] != null && data['bills'] is List) {
          residentBills.value = (data['bills'] as List)
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    } catch (e) {
      AppHelpers.showError('Failed to load resident details');
    } finally {
      isDetailLoading.value = false;
    }
  }

  // Approve resident
  Future<bool> approveResident(int residentId) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.post(
        '${ApiConfig.committee}/residents/$residentId/approve',
      );

      if (response['success'] == true) {
        pendingResidents.removeWhere((r) => r['id'] == residentId);
        AppHelpers.showSuccess('Resident approved successfully');
        fetchResidents(refresh: true);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to approve resident');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Reject resident
  Future<bool> rejectResident(int residentId, {String? reason}) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.post(
        '${ApiConfig.committee}/residents/$residentId/reject',
        body: {
          if (reason != null) 'reason': reason,
        },
      );

      if (response['success'] == true) {
        pendingResidents.removeWhere((r) => r['id'] == residentId);
        AppHelpers.showSuccess('Resident rejected');
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to reject resident');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Block resident
  Future<bool> blockResident(int residentId, {String? reason}) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.post(
        '${ApiConfig.committee}/residents/$residentId/block',
        body: {
          if (reason != null) 'reason': reason,
        },
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Resident blocked');
        fetchResidents(refresh: true);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to block resident');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Unblock resident
  Future<bool> unblockResident(int residentId) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.post(
        '${ApiConfig.committee}/residents/$residentId/unblock',
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Resident unblocked');
        fetchResidents(refresh: true);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to unblock resident');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Fetch towers
  Future<void> _fetchTowers() async {
    try {
      final response = await ApiClient.get('${ApiConfig.society}/towers');
      if (response['success'] == true && response['data'] != null) {
        final list = response['data'] is List ? response['data'] : response['data']['towers'] ?? [];
        towers.value = (list as List).map((e) => e.toString()).toList();
      }
    } catch (e) {
      // Silently fail
    }
  }

  // Apply search and filter
  void _applyFilters() {
    var result = List<Map<String, dynamic>>.from(allResidents);

    // Search filter
    if (searchQuery.value.isNotEmpty) {
      final q = searchQuery.value.toLowerCase();
      result = result.where((r) {
        final name = (r['name'] ?? r['user_name'] ?? '').toString().toLowerCase();
        final flat = (r['flat_number'] ?? '').toString().toLowerCase();
        final phone = (r['phone'] ?? r['user_phone'] ?? '').toString().toLowerCase();
        return name.contains(q) || flat.contains(q) || phone.contains(q);
      }).toList();
    }

    // Tower filter
    if (selectedTower.value.isNotEmpty) {
      result = result.where((r) =>
          (r['tower_name'] ?? '').toString() == selectedTower.value).toList();
    }

    // Status filter
    if (selectedStatus.value.isNotEmpty) {
      result = result.where((r) =>
          (r['status'] ?? '').toString().toLowerCase() ==
              selectedStatus.value.toLowerCase()).toList();
    }

    filteredResidents.value = result;
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
  }

  void setTowerFilter(String tower) {
    selectedTower.value = tower;
    _applyFilters();
  }

  void setStatusFilter(String status) {
    selectedStatus.value = status;
    _applyFilters();
  }

  void clearFilters() {
    searchQuery.value = '';
    selectedTower.value = '';
    selectedStatus.value = '';
    searchController.clear();
    _applyFilters();
  }
}
