import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/move_model.dart';
import '../utils/helpers.dart';

class MoveController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxList<MoveRequestModel> requests = <MoveRequestModel>[].obs;
  final Rx<MoveRequestModel?> selectedRequest =
      Rx<MoveRequestModel?>(null);
  final RxString selectedFilter = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchRequests();
  }

  Future<void> fetchRequests({String? status, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      requests.clear();
    }
    currentPage.value = page;

    final params = <String, String>{'page': page.toString()};
    if (status != null && status != 'all') {
      params['status'] = status;
    }

    final response = await ApiClient.get('move', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final items = data
            .map((e) => MoveRequestModel.fromJson(
                Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          requests.value = items;
        } else {
          requests.addAll(items);
        }
        hasMore.value = items.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final items = (data['items'] as List)
            .map((e) => MoveRequestModel.fromJson(
                Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          requests.value = items;
        } else {
          requests.addAll(items);
        }
        hasMore.value = items.length >= 15;
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch move requests');
    }

    isLoading.value = false;
  }

  Future<bool> createRequest(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('move', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Move request submitted');
      fetchRequests(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to submit move request');
      return false;
    }
  }

  Future<bool> approveRequest(int id) async {
    final response = await ApiClient.post('move/$id/approve');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Move request approved');
      fetchRequests(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to approve request');
      return false;
    }
  }

  Future<bool> completeRequest(int id) async {
    final response = await ApiClient.post('move/$id/complete');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Move completed');
      fetchRequests(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to complete move');
      return false;
    }
  }

  Future<bool> cancelRequest(int id) async {
    final response = await ApiClient.post('move/$id/cancel');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Move request cancelled');
      fetchRequests(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to cancel request');
      return false;
    }
  }

  Future<bool> updateDeposit(
      int id, Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.put('move/$id/deposit', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Deposit status updated');
      fetchRequests(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update deposit');
      return false;
    }
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchRequests(status: filter);
  }

  Future<void> loadMore() async {
    if (hasMore.value && !isLoading.value) {
      await fetchRequests(
        status: selectedFilter.value,
        page: currentPage.value + 1,
      );
    }
  }

  Future<void> refreshRequests() async {
    await fetchRequests(status: selectedFilter.value);
  }
}
