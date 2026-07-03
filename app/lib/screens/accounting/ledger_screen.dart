import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/accounting_controller.dart';
import '../../models/expense_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';

class LedgerScreen extends StatelessWidget {
  LedgerScreen({super.key});

  final controller = Get.put(AccountingController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Ledger',
        actions: [
          IconButton(
            icon: const Icon(Icons.sort, color: Colors.white),
            onPressed: () => controller.toggleSortOrder(),
            tooltip: 'Sort by date',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFinancialYearSelector(),
          _buildSummaryCard(),
          _buildToggleBar(),
          Expanded(
            child: Obx(() {
              if (controller.isLedgerLoading.value &&
                  controller.ledgerEntries.isEmpty) {
                return const LoadingWidget(
                    message: 'Loading ledger...');
              }

              if (controller.ledgerEntries.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.account_balance_outlined,
                  title: 'No Entries',
                  subtitle: 'No ledger entries found for this period',
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.refreshLedger(),
                child: ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: controller.ledgerEntries.length,
                  itemBuilder: (context, index) {
                    final entry = controller.ledgerEntries[index];
                    return _buildLedgerEntry(entry);
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialYearSelector() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Obx(() => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left,
                    color: AppColors.textSecondary),
                onPressed: () => controller.previousYear(),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'FY ${controller.selectedFinancialYear.value}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                icon: const Icon(Icons.chevron_right,
                    color: AppColors.textSecondary),
                onPressed: () => controller.nextYear(),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          )),
    );
  }

  Widget _buildSummaryCard() {
    return Obx(() => Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _summaryItem(
                  'Income',
                  controller.totalIncome.value,
                  AppColors.success,
                  Icons.arrow_upward,
                ),
              ),
              Container(
                width: 1,
                height: 50,
                color: AppColors.divider,
              ),
              Expanded(
                child: _summaryItem(
                  'Expenses',
                  controller.totalExpenses.value,
                  AppColors.error,
                  Icons.arrow_downward,
                ),
              ),
              Container(
                width: 1,
                height: 50,
                color: AppColors.divider,
              ),
              Expanded(
                child: _summaryItem(
                  'Balance',
                  controller.balance.value,
                  controller.balance.value >= 0
                      ? AppColors.success
                      : AppColors.error,
                  Icons.account_balance_wallet,
                ),
              ),
            ],
          ),
        ));
  }

  Widget _summaryItem(
      String label, double amount, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          AppHelpers.formatCurrency(amount),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildToggleBar() {
    return Container(
      color: AppColors.surface,
      child: Obx(() => Row(
            children: [
              Expanded(child: _toggleButton('All', 'all')),
              Expanded(child: _toggleButton('Income', 'income')),
              Expanded(child: _toggleButton('Expense', 'expense')),
            ],
          )),
    );
  }

  Widget _toggleButton(String label, String value) {
    final isSelected = controller.ledgerFilter.value == value;
    return InkWell(
      onTap: () => controller.filterLedger(value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color:
                isSelected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildLedgerEntry(LedgerEntryModel entry) {
    final isIncome = entry.type == 'income';
    final color = isIncome ? AppColors.success : AppColors.error;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0.5,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isIncome ? AppColors.approvedBg : AppColors.rejectedBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isIncome ? Icons.arrow_upward : Icons.arrow_downward,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.description ?? 'No description',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (entry.category != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            entry.category!,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        AppHelpers.formatDate(entry.date),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              '${isIncome ? '+' : '-'}${AppHelpers.formatCurrency(entry.amount)}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
