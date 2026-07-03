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
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Payment Receipt',
        actions: [
          if (_receipt != null)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _shareReceipt,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _receipt == null
              ? const Center(child: Text('Receipt not found'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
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
                          const Text('Payment Successful',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.success)),
                          const SizedBox(height: 24),

                          // Amount
                          Text('Rs.${_receipt!['amount'] ?? '0'}',
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                          const SizedBox(height: 24),

                          const Divider(),
                          const SizedBox(height: 12),

                          _receiptRow('Receipt Number', _receipt!['receipt_number'] ?? '-'),
                          _receiptRow('Payment Date', _receipt!['payment_date'] ?? '-'),
                          _receiptRow('Payment Mode', (_receipt!['payment_mode'] ?? '-').toString().toUpperCase()),
                          _receiptRow('Transaction ID', _receipt!['transaction_id'] ?? '-'),
                          _receiptRow('Society', ApiClient.societyName ?? '-'),
                          _receiptRow('Flat', '${ApiClient.towerName ?? ''} - ${ApiClient.flatNumber ?? ''}'),

                          const SizedBox(height: 24),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => Get.offAllNamed('/home'),
                              icon: const Icon(Icons.home, color: Colors.white),
                              label: const Text('Go to Home', style: TextStyle(color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
