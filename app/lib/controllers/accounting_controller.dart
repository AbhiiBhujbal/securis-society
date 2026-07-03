import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/expense_model.dart';
import '../utils/helpers.dart';

class AccountingController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isCategoriesLoading = false.obs;
  final RxBool isLedgerLoading = false.obs;
  final RxBool isSummaryLoading = false.obs;
  final RxList<ExpenseModel> expenses = <ExpenseModel>[].obs;
  final RxList<ExpenseCategoryModel> categories =
      <ExpenseCategoryModel>[].obs;
  final RxList<LedgerEntryModel> ledgerEntries = <LedgerEntryModel>[].obs;
  final RxMap<String, dynamic> summary = <String, dynamic>{}.obs;
  final RxString selectedFilter = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;

  // --- Stubs for expense_list_screen, add_expense_screen, ledger_screen ---
  final RxDouble totalExpensesThisMonth = 0.0.obs;
  final RxMap<String, double> categoryBreakdown = <String, double>{}.obs;
  final RxString selectedCategory = ''.obs;
  final RxDouble totalIncome = 0.0.obs;
  final RxDouble totalExpenses = 0.0.obs;
  final RxDouble balance = 0.0.obs;
  final RxString selectedFinancialYear = '${DateTime.now().year}-${DateTime.now().year + 1}'.obs;
  final RxString ledgerFilter = 'all'.obs;
  final RxBool sortAscending = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchExpenses();
  }

  Future<void> fetchExpenses({String? category, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      expenses.clear();
    }
    currentPage.value = page;

    final params = <String, String>{
      'page': page.toString(),
    };
    if (category != null && category != 'all') {
      params['category'] = category;
    }

    final response =
        await ApiClient.get('accounting/expenses', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newExpenses = data
            .map((e) =>
                ExpenseModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          expenses.value = newExpenses;
        } else {
          expenses.addAll(newExpenses);
        }
        hasMore.value = newExpenses.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final newExpenses = (data['items'] as List)
            .map((e) =>
                ExpenseModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          expenses.value = newExpenses;
        } else {
          expenses.addAll(newExpenses);
        }
        hasMore.value = newExpenses.length >= 15;
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch expenses');
    }

    isLoading.value = false;
  }

  Future<bool> createExpense(
      Map<String, String> data, {File? receiptImage}) async {
    isSubmitting.value = true;

    final files = <String, File>{};
    if (receiptImage != null) files['receipt_image'] = receiptImage;

    final response = await ApiClient.uploadFiles(
      'accounting/expenses',
      fields: data,
      files: files.isNotEmpty ? files : null,
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Expense created successfully');
      fetchExpenses(category: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to create expense');
      return false;
    }
  }

  Future<bool> updateExpense(int expenseId, Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.put('accounting/expenses/$expenseId', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Expense updated successfully');
      fetchExpenses(category: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update expense');
      return false;
    }
  }

  Future<bool> deleteExpense(int expenseId) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.delete('accounting/expenses/$expenseId');

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Expense deleted successfully');
      fetchExpenses(category: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to delete expense');
      return false;
    }
  }

  Future<void> fetchCategories() async {
    isCategoriesLoading.value = true;

    final response = await ApiClient.get('accounting/categories');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        categories.value = data
            .map((e) =>
                ExpenseCategoryModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    }

    isCategoriesLoading.value = false;
  }

  Future<bool> createCategory(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.post('accounting/categories', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Category created successfully');
      fetchCategories();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to create category');
      return false;
    }
  }

  Future<void> fetchLedger({String? month, String? year}) async {
    isLedgerLoading.value = true;

    final params = <String, String>{};
    if (month != null) params['month'] = month;
    if (year != null) params['year'] = year;

    final response =
        await ApiClient.get('accounting/ledger', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        ledgerEntries.value = data
            .map((e) =>
                LedgerEntryModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else if (data is Map && data['items'] is List) {
        ledgerEntries.value = (data['items'] as List)
            .map((e) =>
                LedgerEntryModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch ledger');
    }

    isLedgerLoading.value = false;
  }

  Future<void> fetchSummary({String? month, String? year}) async {
    isSummaryLoading.value = true;

    final params = <String, String>{};
    if (month != null) params['month'] = month;
    if (year != null) params['year'] = year;

    final response =
        await ApiClient.get('accounting/summary', params: params);

    if (response['success'] == true && response['data'] != null) {
      summary.value = Map<String, dynamic>.from(response['data']);
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch summary');
    }

    isSummaryLoading.value = false;
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchExpenses(category: filter);
  }

  Future<void> loadMore() async {
    if (hasMore.value && !isLoading.value) {
      await fetchExpenses(
        category: selectedFilter.value,
        page: currentPage.value + 1,
      );
    }
  }

  Future<void> refreshExpenses() async {
    await fetchExpenses(category: selectedFilter.value);
  }

  // Alias used by expense_list_screen
  List<ExpenseCategoryModel> get expenseCategories => categories;

  Future<void> fetchExpenseCategories() async {
    await fetchCategories();
  }

  Future<bool> addExpense(Map<String, String> data, File? receiptImage) async {
    return createExpense(data, receiptImage: receiptImage);
  }

  void filterByCategory(String category) {
    selectedCategory.value = category;
    if (category.isEmpty) {
      fetchExpenses();
    } else {
      fetchExpenses(category: category);
    }
  }

  Future<void> filterByDateRange(DateTime start, DateTime end) async {
    isLoading.value = true;
    final params = <String, String>{
      'start_date': start.toIso8601String().split('T')[0],
      'end_date': end.toIso8601String().split('T')[0],
    };
    final response =
        await ApiClient.get('accounting/expenses', params: params);
    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        expenses.value = data
            .map((e) =>
                ExpenseModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    }
    isLoading.value = false;
  }

  void showExpenseDetail(ExpenseModel expense) {
    Get.dialog(
      AlertDialog(
        title: Text(expense.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Amount: ${expense.amount}'),
            if (expense.description != null) Text('Description: ${expense.description}'),
            if (expense.category != null) Text('Category: ${expense.category}'),
            if (expense.vendorName != null) Text('Vendor: ${expense.vendorName}'),
            if (expense.paymentMode != null) Text('Payment: ${expense.paymentMode}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void toggleSortOrder() {
    sortAscending.value = !sortAscending.value;
    ledgerEntries.sort((a, b) {
      final cmp = (a.date ?? '').compareTo(b.date ?? '');
      return sortAscending.value ? cmp : -cmp;
    });
  }

  Future<void> refreshLedger() async {
    final parts = selectedFinancialYear.value.split('-');
    await fetchLedger(year: parts.isNotEmpty ? parts[0] : null);
    _updateLedgerSummary();
  }

  void previousYear() {
    final parts = selectedFinancialYear.value.split('-');
    final startYear = int.tryParse(parts[0]) ?? DateTime.now().year;
    selectedFinancialYear.value = '${startYear - 1}-$startYear';
    refreshLedger();
  }

  void nextYear() {
    final parts = selectedFinancialYear.value.split('-');
    final startYear = int.tryParse(parts[0]) ?? DateTime.now().year;
    selectedFinancialYear.value = '${startYear + 1}-${startYear + 2}';
    refreshLedger();
  }

  void filterLedger(String filter) {
    ledgerFilter.value = filter;
    // Re-fetch or just filter existing entries
    refreshLedger();
  }

  void _updateLedgerSummary() {
    double income = 0;
    double expense = 0;
    for (final entry in ledgerEntries) {
      if (entry.type == 'income') {
        income += entry.amount;
      } else {
        expense += entry.amount;
      }
    }
    totalIncome.value = income;
    totalExpenses.value = expense;
    balance.value = income - expense;
  }
}
