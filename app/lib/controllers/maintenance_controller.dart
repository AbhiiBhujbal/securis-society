import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/bill_model.dart';
import '../utils/helpers.dart';

class MaintenanceController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isDetailLoading = false.obs;
  final RxBool isReceiptsLoading = false.obs;
  final RxList<BillModel> bills = <BillModel>[].obs;
  final RxList<ReceiptModel> receipts = <ReceiptModel>[].obs;
  final Rx<BillModel?> selectedBill = Rx<BillModel?>(null);
  final RxString selectedFilter = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;
  final RxInt receiptsPage = 1.obs;
  final RxBool hasMoreReceipts = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchBills();
  }

  Future<void> fetchBills({String? status, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      bills.clear();
    }
    currentPage.value = page;

    final params = <String, String>{
      'page': page.toString(),
    };
    if (status != null && status != 'all') {
      params['status'] = status;
    }

    final response = await ApiClient.get('maintenance/bills', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newBills = data
            .map((e) => BillModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          bills.value = newBills;
        } else {
          bills.addAll(newBills);
        }
        hasMore.value = newBills.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final newBills = (data['items'] as List)
            .map((e) => BillModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          bills.value = newBills;
        } else {
          bills.addAll(newBills);
        }
        hasMore.value = newBills.length >= 15;
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to fetch bills');
    }

    isLoading.value = false;
  }

  Future<void> getBillDetail(int id) async {
    isDetailLoading.value = true;
    final response = await ApiClient.get('maintenance/bills/$id');

    if (response['success'] == true && response['data'] != null) {
      selectedBill.value =
          BillModel.fromJson(Map<String, dynamic>.from(response['data']));
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to load bill details');
    }

    isDetailLoading.value = false;
  }

  Future<void> fetchReceipts({int page = 1}) async {
    if (page == 1) {
      isReceiptsLoading.value = true;
      receipts.clear();
    }
    receiptsPage.value = page;

    final response = await ApiClient.get('maintenance/receipts', params: {
      'page': page.toString(),
    });

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newReceipts = data
            .map((e) => ReceiptModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          receipts.value = newReceipts;
        } else {
          receipts.addAll(newReceipts);
        }
        hasMoreReceipts.value = newReceipts.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final newReceipts = (data['items'] as List)
            .map((e) => ReceiptModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          receipts.value = newReceipts;
        } else {
          receipts.addAll(newReceipts);
        }
        hasMoreReceipts.value = newReceipts.length >= 15;
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to fetch receipts');
    }

    isReceiptsLoading.value = false;
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchBills(status: filter);
  }

  Future<void> loadMoreBills() async {
    if (hasMore.value && !isLoading.value) {
      await fetchBills(
        status: selectedFilter.value,
        page: currentPage.value + 1,
      );
    }
  }

  Future<void> loadMoreReceipts() async {
    if (hasMoreReceipts.value && !isReceiptsLoading.value) {
      await fetchReceipts(page: receiptsPage.value + 1);
    }
  }

  Future<void> refreshBills() async {
    await fetchBills(status: selectedFilter.value);
  }
}
