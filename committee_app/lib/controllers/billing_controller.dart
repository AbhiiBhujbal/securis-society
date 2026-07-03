import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../models/bill_model.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

class BillingController extends GetxController {
  // Billing summary
  final totalCollected = 0.0.obs;
  final totalPending = 0.0.obs;
  final totalOverdue = 0.0.obs;
  final totalGenerated = 0.0.obs;
  final billCount = 0.obs;
  final paidCount = 0.obs;
  final pendingCount = 0.obs;
  final overdueCount = 0.obs;

  // Bills list
  final allBills = <BillModel>[].obs;
  final filteredBills = <BillModel>[].obs;

  // Generate bills form
  final selectedMonth = DateTime.now().month.obs;
  final selectedYear = DateTime.now().year.obs;
  final dueDateController = TextEditingController();
  final penaltyPerDay = TextEditingController();

  // Record payment form
  final paymentAmountController = TextEditingController();
  final transactionIdController = TextEditingController();
  final paymentMode = 'upi'.obs;
  final paymentNotes = TextEditingController();

  // Filters
  final filterStatus = ''.obs;
  final filterMonth = 0.obs;
  final filterYear = 0.obs;
  final searchQuery = ''.obs;
  final searchController = TextEditingController();

  // Financial report
  final monthlyReport = <Map<String, dynamic>>[].obs;
  final reportYear = DateTime.now().year.obs;

  // State
  final isLoading = false.obs;
  final isSummaryLoading = false.obs;
  final isGenerating = false.obs;

  // Pagination
  final currentPage = 1.obs;
  final totalPages = 1.obs;
  final hasMore = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchBillingSummary();
    fetchBills();

    debounce(searchQuery, (_) => _applyFilters(),
        time: const Duration(milliseconds: 400));
  }

  @override
  void onClose() {
    dueDateController.dispose();
    penaltyPerDay.dispose();
    paymentAmountController.dispose();
    transactionIdController.dispose();
    paymentNotes.dispose();
    searchController.dispose();
    super.onClose();
  }

  // Fetch billing summary
  Future<void> fetchBillingSummary() async {
    isSummaryLoading.value = true;
    try {
      final response = await ApiClient.get(
        '${ApiConfig.maintenance}/summary',
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        totalCollected.value = (data['total_collected'] ?? 0).toDouble();
        totalPending.value = (data['total_pending'] ?? 0).toDouble();
        totalOverdue.value = (data['total_overdue'] ?? 0).toDouble();
        totalGenerated.value = (data['total_generated'] ?? 0).toDouble();
        billCount.value = data['bill_count'] ?? 0;
        paidCount.value = data['paid_count'] ?? 0;
        pendingCount.value = data['pending_count'] ?? 0;
        overdueCount.value = data['overdue_count'] ?? 0;
      }
    } catch (e) {
      // Silently fail
    } finally {
      isSummaryLoading.value = false;
    }
  }

  // Fetch bills list
  Future<void> fetchBills({bool refresh = false}) async {
    if (refresh) {
      currentPage.value = 1;
      allBills.clear();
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
      if (filterMonth.value > 0) {
        params['month'] = filterMonth.value.toString();
      }
      if (filterYear.value > 0) {
        params['year'] = filterYear.value.toString();
      }

      final response = await ApiClient.get(
        '${ApiConfig.maintenance}/bills',
        params: params,
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final list = data is List ? data : data['bills'] ?? [];
        final bills = (list as List)
            .map((e) => BillModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (refresh || currentPage.value == 1) {
          allBills.value = bills;
        } else {
          allBills.addAll(bills);
        }

        totalPages.value = data is Map ? (data['total_pages'] ?? 1) : 1;
        hasMore.value = currentPage.value < totalPages.value;

        _applyFilters();
      }
    } catch (e) {
      AppHelpers.showError('Failed to fetch bills');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || isLoading.value) return;
    currentPage.value++;
    await fetchBills();
  }

  // Generate monthly bills
  Future<bool> generateBills() async {
    isGenerating.value = true;
    try {
      final body = <String, dynamic>{
        'month': selectedMonth.value,
        'year': selectedYear.value,
      };

      if (dueDateController.text.isNotEmpty) {
        body['due_date'] = dueDateController.text.trim();
      }
      if (penaltyPerDay.text.isNotEmpty) {
        body['penalty_per_day'] = double.tryParse(penaltyPerDay.text.trim()) ?? 0;
      }

      final response = await ApiClient.post(
        '${ApiConfig.maintenance}/generate-bills',
        body: body,
      );

      if (response['success'] == true) {
        final count = response['data']?['bills_generated'] ?? 0;
        AppHelpers.showSuccess('$count bills generated successfully');
        fetchBillingSummary();
        fetchBills(refresh: true);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to generate bills');
        return false;
      }
    } finally {
      isGenerating.value = false;
    }
  }

  // Record payment for a bill
  Future<bool> recordPayment(int billId) async {
    final amountText = paymentAmountController.text.trim();
    if (amountText.isEmpty) {
      AppHelpers.showError('Please enter payment amount');
      return false;
    }

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      AppHelpers.showError('Please enter a valid amount');
      return false;
    }

    isLoading.value = true;
    try {
      final body = <String, dynamic>{
        'bill_id': billId,
        'amount': amount,
        'payment_mode': paymentMode.value,
      };

      if (transactionIdController.text.isNotEmpty) {
        body['transaction_id'] = transactionIdController.text.trim();
      }
      if (paymentNotes.text.isNotEmpty) {
        body['notes'] = paymentNotes.text.trim();
      }

      final response = await ApiClient.post(
        '${ApiConfig.maintenance}/record-payment',
        body: body,
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Payment recorded successfully');
        _clearPaymentForm();
        fetchBillingSummary();
        fetchBills(refresh: true);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to record payment');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Fetch financial report
  Future<void> fetchFinancialReport() async {
    isLoading.value = true;
    try {
      final response = await ApiClient.get(
        '${ApiConfig.maintenance}/financial-report',
        params: {'year': reportYear.value.toString()},
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final list = data is List ? data : data['monthly_data'] ?? [];
        monthlyReport.value = (list as List)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      AppHelpers.showError('Failed to load financial report');
    } finally {
      isLoading.value = false;
    }
  }

  // Apply filters
  void _applyFilters() {
    var result = List<BillModel>.from(allBills);

    if (searchQuery.value.isNotEmpty) {
      final q = searchQuery.value.toLowerCase();
      result = result.where((b) {
        final flat = (b.flatNumber ?? '').toLowerCase();
        final tower = (b.towerName ?? '').toLowerCase();
        return flat.contains(q) || tower.contains(q);
      }).toList();
    }

    filteredBills.value = result;
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
  }

  void setStatusFilter(String status) {
    filterStatus.value = status;
    fetchBills(refresh: true);
  }

  void setMonthFilter(int month, int year) {
    filterMonth.value = month;
    filterYear.value = year;
    fetchBills(refresh: true);
  }

  void clearFilters() {
    filterStatus.value = '';
    filterMonth.value = 0;
    filterYear.value = 0;
    searchQuery.value = '';
    searchController.clear();
    fetchBills(refresh: true);
  }

  void _clearPaymentForm() {
    paymentAmountController.clear();
    transactionIdController.clear();
    paymentNotes.clear();
    paymentMode.value = 'upi';
  }

  // Helpers
  String get formattedCollected => AppHelpers.formatCurrency(totalCollected.value);
  String get formattedPending => AppHelpers.formatCurrency(totalPending.value);
  String get formattedOverdue => AppHelpers.formatCurrency(totalOverdue.value);
  String get formattedGenerated => AppHelpers.formatCurrency(totalGenerated.value);
}
