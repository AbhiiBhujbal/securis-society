import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/maintenance_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';

class PaymentHistoryScreen extends StatelessWidget {
  PaymentHistoryScreen({super.key});

  final controller = Get.find<MaintenanceController>();

  @override
  Widget build(BuildContext context) {
    controller.fetchReceipts();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Payment History'),
      body: Obx(() {
        if (controller.isReceiptsLoading.value &&
            controller.receipts.isEmpty) {
          return const LoadingWidget(message: 'Loading receipts...');
        }

        if (controller.receipts.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.receipt_outlined,
            title: 'No Receipts',
            subtitle: 'Your payment receipts will appear here',
            buttonText: 'Refresh',
            onButtonPressed: () => controller.fetchReceipts(),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.fetchReceipts(),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: controller.receipts.length +
                (controller.hasMoreReceipts.value ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == controller.receipts.length) {
                controller.loadMoreReceipts();
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  ),
                );
              }

              final receipt = controller.receipts[index];
              return _buildReceiptCard(receipt);
            },
          ),
        );
      }),
    );
  }

  Widget _buildReceiptCard(dynamic receipt) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.approvedBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.receipt,
                color: AppColors.approvedText,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppHelpers.formatCurrency(receipt.amount),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (receipt.monthYear != null)
                    Text(
                      receipt.monthYear!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  if (receipt.paidAt != null)
                    Text(
                      AppHelpers.formatDateTime(receipt.paidAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            _buildModeBadge(receipt.paymentMode),
          ],
        ),
      ),
    );
  }

  Widget _buildModeBadge(String mode) {
    Color bgColor;
    Color textColor;

    switch (mode.toLowerCase()) {
      case 'upi':
        bgColor = const Color(0xFFE8EAF6);
        textColor = const Color(0xFF283593);
        break;
      case 'bank_transfer':
        bgColor = const Color(0xFFE0F2F1);
        textColor = const Color(0xFF00695C);
        break;
      case 'cheque':
        bgColor = const Color(0xFFFFF3E0);
        textColor = const Color(0xFFE65100);
        break;
      case 'online':
        bgColor = const Color(0xFFE3F2FD);
        textColor = const Color(0xFF1565C0);
        break;
      default:
        bgColor = Colors.grey.shade100;
        textColor = AppColors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        mode.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}
