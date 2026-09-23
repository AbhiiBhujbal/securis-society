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
    // ✅ Ensure PaymentController is registered
    if (!Get.isRegistered<PaymentController>()) {
      Get.put(PaymentController());
    }

    controller.getBillDetail(billId);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ---- Curved Header ----
          ClipPath(
            clipper: _CurvedHeaderClipper(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A237E),
                    Color(0xFF0D47A1),
                    Color(0xFF1976D2),
                    Color(0xFF42A5F5),
                  ],
                  stops: [0.0, 0.3, 0.6, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Get.back(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Bill Details',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '📄 Maintenance bill details',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---- Main Content (scrollable) ----
          Expanded(
            child: Obx(() {
              if (controller.isDetailLoading.value) {
                return const LoadingWidget(message: 'Loading bill details...');
              }

              final bill = controller.selectedBill.value;
              if (bill == null) {
                return const Center(
                  child: Text(
                    'Bill not found',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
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
          ),
        ],
      ),
      // ---- Bottom Navigation Bar (payment buttons) ----
      bottomNavigationBar: Obx(() {
        final bill = controller.selectedBill.value;
        if (bill == null || bill.status == 'paid') return const SizedBox.shrink();
        final payCtrl = Get.find<PaymentController>();
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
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
                        backgroundColor: const Color(0xFFFF8F00), // Orange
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
        );
      }),
    );
  }

  // ---- Header Card ----
  Widget _buildHeader(dynamic bill) {
    return _buildCard(
      title: '📋 Bill Summary',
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
          _infoRow(Icons.home_outlined, '${bill.towerName ?? ''} - ${bill.flatNumber ?? ''}'),
        if (bill.dueDate != null) ...[
          const SizedBox(height: 8),
          _infoRow(
            Icons.calendar_today_outlined,
            'Due: ${AppHelpers.formatDate(bill.dueDate)}',
            valueColor: bill.isOverdue ? AppColors.error : null,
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
    );
  }

  // ---- Items Section ----
  Widget _buildItemsSection(dynamic bill) {
    return _buildCard(
      title: '🧾 Bill Breakdown',
      children: [
        if (bill.items.isEmpty)
          const Text(
            'No itemized details available',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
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
                      if (item.description != null && item.description!.isNotEmpty)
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
    );
  }

  // ---- Total Section ----
  Widget _buildTotalSection(dynamic bill) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          if (bill.penaltyAmount > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Subtotal',
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
                Text(
                  AppHelpers.formatCurrency(bill.totalAmount - bill.penaltyAmount),
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Penalty',
                  style: TextStyle(fontSize: 14, color: AppColors.error),
                ),
                Text(
                  AppHelpers.formatCurrency(bill.penaltyAmount),
                  style: const TextStyle(fontSize: 14, color: AppColors.error, fontWeight: FontWeight.w500),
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
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                AppHelpers.formatCurrency(bill.totalAmount),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Payment History Section ----
  Widget _buildPaymentSection(dynamic bill) {
    return _buildCard(
      title: '✅ Payment History',
      children: [
        _infoRow(
          Icons.calendar_today_outlined,
          'Paid on: ${AppHelpers.formatDateTime(bill.paidAt)}',
        ),
      ],
    );
  }

  // ---- Info Row Helper ----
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

  // ---- Reusable Card ----
  Widget _buildCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  // ---- Cash Payment Sheet (bottom sheet) ----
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
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '💳 Record Payment',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Amount: ${AppHelpers.formatCurrency(bill.totalAmount)}',
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Payment Method',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              StatefulBuilder(
                builder: (context, setLocalState) {
                  return Wrap(
                    spacing: 8,
                    children: ['cash', 'upi', 'bank_transfer', 'cheque'].map((mode) {
                      final isSelected = selectedMode == mode;
                      final icons = {
                        'cash': Icons.money,
                        'upi': Icons.qr_code_2,
                        'bank_transfer': Icons.account_balance,
                        'cheque': Icons.description,
                      };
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
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : AppColors.textSecondary,
                        ),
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
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                decoration: InputDecoration(
                  labelText: 'Notes (optional)',
                  prefixIcon: const Icon(Icons.note_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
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
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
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
}

// ========== Curved Header Clipper ==========
class _CurvedHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 30);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height + 10,
      size.width * 0.5,
      size.height - 15,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 20,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}






