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
                            'Payment History',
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
                      '📜 View all your payment receipts',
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

          // ---- Receipt List ----
          Expanded(
            child: Obx(() {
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
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptCard(dynamic receipt) {
    // Get color for left border based on payment mode
    Color borderColor;
    Color iconBgColor;
    Color iconColor;

    switch (receipt.paymentMode.toLowerCase()) {
      case 'upi':
        borderColor = const Color(0xFF283593);
        iconBgColor = const Color(0xFFE8EAF6);
        iconColor = const Color(0xFF283593);
        break;
      case 'bank_transfer':
        borderColor = const Color(0xFF00695C);
        iconBgColor = const Color(0xFFE0F2F1);
        iconColor = const Color(0xFF00695C);
        break;
      case 'cheque':
        borderColor = const Color(0xFFE65100);
        iconBgColor = const Color(0xFFFFF3E0);
        iconColor = const Color(0xFFE65100);
        break;
      case 'online':
        borderColor = const Color(0xFF1565C0);
        iconBgColor = const Color(0xFFE3F2FD);
        iconColor = const Color(0xFF1565C0);
        break;
      default:
        borderColor = AppColors.primary;
        iconBgColor = AppColors.primaryLight;
        iconColor = AppColors.primary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: borderColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Icon with colored background
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.receipt_rounded,
                color: iconColor,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppHelpers.formatCurrency(receipt.amount),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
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
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  if (receipt.paidAt != null)
                    Text(
                      AppHelpers.formatDateTime(receipt.paidAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textHint,
                      ),
                    ),
                ],
              ),
            ),
            // Payment mode badge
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: textColor.withOpacity(0.15)),
      ),
      child: Text(
        mode.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

// ---- Custom Clipper for Curved Header ----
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


















