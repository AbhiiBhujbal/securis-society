import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';

class ReceiptScreen extends StatefulWidget {
  final int paymentId;
  const ReceiptScreen({super.key, required this.paymentId});

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  Map<String, dynamic>? _receipt;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReceipt();
  }

  Future<void> _loadReceipt() async {
    final response = await ApiClient.get('maintenance/receipts', params: {
      'payment_id': widget.paymentId.toString(),
    });

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List && data.isNotEmpty) {
        _receipt = Map<String, dynamic>.from(data.first);
      } else if (data is Map) {
        _receipt = Map<String, dynamic>.from(data);
      }
    }
    setState(() => _isLoading = false);
  }

  void _shareReceipt() {
    if (_receipt == null) return;
    final text = 'Payment Receipt\n'
        'Receipt #: ${_receipt!['receipt_number'] ?? '-'}\n'
        'Amount: Rs.${_receipt!['amount'] ?? '0'}\n'
        'Date: ${_receipt!['payment_date'] ?? '-'}\n'
        'Mode: ${_receipt!['payment_mode'] ?? '-'}\n'
        'Society: ${ApiClient.societyName ?? '-'}\n'
        'Flat: ${ApiClient.flatNumber ?? '-'}\n'
        '\n- Securis Smart Society';
    Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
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
                child: Row(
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
                        'Payment Receipt',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    if (_receipt != null)
                      IconButton(
                        icon: const Icon(Icons.share, color: Colors.white),
                        onPressed: _shareReceipt,
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ---- Main Content ----
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _receipt == null
                ? const Center(child: Text('Receipt not found'))
                : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _buildReceiptCard(),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Receipt Card with left border (success green) ----
  Widget _buildReceiptCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.success, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Success icon
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.approvedBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: AppColors.success, size: 36),
          ),
          const SizedBox(height: 16),
          const Text(
            '✅ Payment Successful',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 24),

          // Amount
          Text(
            '₹ ${_receipt!['amount'] ?? '0'}',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),

          const Divider(),
          const SizedBox(height: 12),

          _receiptRow('📋 Receipt Number', _receipt!['receipt_number'] ?? '-'),
          _receiptRow('📅 Payment Date', _receipt!['payment_date'] ?? '-'),
          _receiptRow('💳 Payment Mode', (_receipt!['payment_mode'] ?? '-').toString().toUpperCase()),
          _receiptRow('🆔 Transaction ID', _receipt!['transaction_id'] ?? '-'),
          _receiptRow('🏢 Society', ApiClient.societyName ?? '-'),
          _receiptRow('🏠 Flat', '${ApiClient.towerName ?? ''} - ${ApiClient.flatNumber ?? ''}'),

          const SizedBox(height: 24),

          // Go to Home button (orange)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Get.offAllNamed('/home'),
              icon: const Icon(Icons.home, color: Colors.white),
              label: const Text('🏠 Go to Home', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF8F00),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
                shadowColor: const Color(0xFFFF8F00).withOpacity(0.3),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ---- Curved Header Clipper ----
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




