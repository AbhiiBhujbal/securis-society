import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/maintenance_controller.dart';
import '../../controllers/payment_controller.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/loading_widget.dart';

class BillDetailScreen extends StatelessWidget {
  final int billId;

  BillDetailScreen({super.key, required this.billId});

  final controller = Get.find<MaintenanceController>();

  @override
  Widget build(BuildContext context) {
    // ✅ FIX: Ensure PaymentController is registered before using it
    if (!Get.isRegistered<PaymentController>()) {
      Get.put(PaymentController());
    }

    controller.getBillDetail(billId);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Bill Details'),
      bottomNavigationBar: Obx(() {
        final bill = controller.selectedBill.value;
        if (bill == null || bill.status == 'paid') return const SizedBox.shrink();
        final payCtrl = Get.find<PaymentController>();
        return SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -2))],
            ),
            child: Obx(() => Row(
              children: [
                if (AppConstants.enableRazorpay)
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: payCtrl.isLoading.value ? null : () => payCtrl.initiatePayment(billId),
                        icon: payCtrl.isLoading.value
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.payment, color: Colors.white, size: 20),
                        label: Text(
                          'Pay Online \u20B9${bill.totalAmount}',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ),
                if (AppConstants.enableRazorpay) const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: payCtrl.isLoading.value ? null : () => _showCashPaymentSheet(bill),
                      icon: const Icon(Icons.account_balance_wallet, size: 20),
                      label: const Text(
                        'Pay Offline',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.success,
                        side: const BorderSide(color: AppColors.success),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ),
              ],
            )),
          ),
        );
      }),
      body: Obx(() {
        if (controller.isDetailLoading.value) {
          return const LoadingWidget(message: 'Loading bill details...');
        }

        final bill = controller.selectedBill.value;
        if (bill == null) {
          return const Center(
            child: Text('Bill not found',
                style: TextStyle(color: AppColors.textSecondary)),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(bill),
              const SizedBox(height: 16),
              _buildItemsSection(bill),
              const SizedBox(height: 16),
              _buildTotalSection(bill),
              if (bill.paidAt != null) ...[
                const SizedBox(height: 16),
                _buildPaymentSection(bill),
              ],
            ],
          ),
        );
      }),
    );
  }

  Widget _buildHeader(dynamic bill) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  bill.monthYearLabel,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                StatusBadge(
                  status: bill.isOverdue ? 'overdue' : bill.status,
                  fontSize: 12,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (bill.flatNumber != null || bill.towerName != null)
              _infoRow(
                Icons.home_outlined,
                '${bill.towerName ?? ''} - ${bill.flatNumber ?? ''}',
              ),
            if (bill.dueDate != null) ...[
              const SizedBox(height: 8),
              _infoRow(
                Icons.calendar_today_outlined,
                'Due: ${AppHelpers.formatDate(bill.dueDate)}',
                valueColor:
                bill.isOverdue ? AppColors.error : AppColors.textPrimary,
              ),
            ],
            if (bill.generatedAt != null) ...[
              const SizedBox(height: 8),
              _infoRow(
                Icons.access_time_outlined,
                'Generated: ${AppHelpers.formatDate(bill.generatedAt)}',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, {Color? valueColor}) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            fontSize: 14,
            color: valueColor ?? AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildItemsSection(dynamic bill) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bill Breakdown',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            if (bill.items.isEmpty)
              const Text(
                'No itemized details available',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              )
            else
              ...bill.items.map<Widget>((item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.headName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (item.description != null &&
                              item.description!.isNotEmpty)
                            Text(
                              item.description!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      AppHelpers.formatCurrency(item.amount),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              )),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalSection(dynamic bill) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: AppColors.primary.withOpacity(0.05),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (bill.penaltyAmount > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Subtotal',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    AppHelpers.formatCurrency(
                        bill.totalAmount - bill.penaltyAmount),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Penalty',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.error,
                    ),
                  ),
                  Text(
                    AppHelpers.formatCurrency(bill.penaltyAmount),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(),
              const SizedBox(height: 8),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Amount',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  AppHelpers.formatCurrency(bill.totalAmount),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showCashPaymentSheet(dynamic bill) {
    final payCtrl = Get.find<PaymentController>();
    String selectedMode = 'cash';
    final transactionIdCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Record Payment', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              Text('Amount: ${AppHelpers.formatCurrency(bill.totalAmount)}', style: const TextStyle(fontSize: 16, color: AppColors.primary, fontWeight: FontWeight.w600)),
              const SizedBox(height: 20),
              const Text('Payment Method', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              StatefulBuilder(
                builder: (context, setLocalState) {
                  return Wrap(
                    spacing: 8,
                    children: ['cash', 'upi', 'bank_transfer', 'cheque'].map((mode) {
                      final isSelected = selectedMode == mode;
                      final icons = {'cash': Icons.money, 'upi': Icons.qr_code_2, 'bank_transfer': Icons.account_balance, 'cheque': Icons.description};
                      return ChoiceChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icons[mode], size: 16, color: isSelected ? Colors.white : AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text(mode.replaceAll('_', ' ').toUpperCase()),
                          ],
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : AppColors.textSecondary),
                        onSelected: (_) => setLocalState(() => selectedMode = mode),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: transactionIdCtrl,
                decoration: InputDecoration(
                  labelText: 'Transaction ID / Reference (optional)',
                  hintText: 'e.g. UPI ref number',
                  prefixIcon: const Icon(Icons.receipt_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                decoration: InputDecoration(
                  labelText: 'Notes (optional)',
                  prefixIcon: const Icon(Icons.note_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Get.back();
                    payCtrl.recordCashPayment(
                      bill.id,
                      bill.totalAmount,
                      selectedMode,
                      transactionId: transactionIdCtrl.text.trim(),
                      notes: notesCtrl.text.trim(),
                    );
                  },
                  icon: const Icon(Icons.check_circle, color: Colors.white),
                  label: Text(
                    'Confirm Payment \u20B9${bill.totalAmount}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildPaymentSection(dynamic bill) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Payment History',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _infoRow(
              Icons.calendar_today_outlined,
              'Paid on: ${AppHelpers.formatDateTime(bill.paidAt)}',
            ),
          ],
        ),
      ),
    );
  }
}