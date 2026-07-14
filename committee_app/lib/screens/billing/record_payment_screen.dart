import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

class RecordPaymentScreen extends StatefulWidget {
  const RecordPaymentScreen({super.key});

  @override
  State<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends State<RecordPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _receiptController = TextEditingController();
  final _notesController = TextEditingController();
  String? _selectedFlatId;
  String? _selectedBillId;
  String _paymentMode = 'upi';
  bool _isLoading = false;
  bool _isLoadingFlats = true;
  List<dynamic> _flats = [];
  List<dynamic> _pendingBills = [];

  @override
  void initState() {
    super.initState();
    _loadFlats();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) {
      _selectedFlatId = args['flat_id']?.toString();
      _selectedBillId = args['id']?.toString();
      _amountController.text = (args['amount'] ?? '').toString();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _receiptController.dispose();
    _notesController.dispose();
    super.dispose();
  }
  Future<void> _loadFlats() async {
    try {
      final response = await ApiClient.get('guard/flats');
    // /community/api/v1/society/1/towers/1/flats

      print("Flats API Response: $response");

      setState(() {
        _flats = response['data'] ?? [];
        _isLoadingFlats = false;
      });

      print("Flats Count: ${_flats.length}");
    } catch (e) {
      print("Load Flats Error: $e");
      setState(() => _isLoadingFlats = false);
    }
  }

  // Future<void> _loadFlats() async {
  //   try {
  //     final response = await ApiClient.get('committee/flats');
  //     setState(() {
  //       _flats = response['data'] ?? [];
  //       _isLoadingFlats = false;
  //     });
  //     if (_selectedFlatId != null) _loadPendingBills(_selectedFlatId!);
  //   } catch (e) {
  //     setState(() => _isLoadingFlats = false);
  //   }
  // }

  Future<void> _loadPendingBills(String flatId) async {
    try {
      final response = await ApiClient.get(
          'committee/billing/pending-bills',
          params: {'flat_id': flatId});
      setState(() {
        _pendingBills = response['data'] ?? [];
      });
    } catch (_) {}
  }

  Future<void> _recordPayment() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.post('committee/billing/record-payment', body: {
        'flat_id': _selectedFlatId,
        'bill_id': _selectedBillId,
        'amount': double.tryParse(_amountController.text) ?? 0,
        'payment_mode': _paymentMode,
        'receipt_number': _receiptController.text.trim(),
        'notes': _notesController.text.trim(),
      });
      if (response['success'] == true) {
        AppHelpers.showSuccess('Payment recorded successfully');
        Get.back();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to record payment');
      }
    } catch (e) {
      AppHelpers.showError('Failed to record payment');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Record Payment'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoadingFlats
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Payment Details',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary)),
                          const SizedBox(height: 16),
                          // Flat selection
                          DropdownButtonFormField<String>(
                            value: _selectedFlatId,
                            decoration: InputDecoration(
                              labelText: 'Select Flat',
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: _flats
                                .map((f) => DropdownMenuItem<String>(
                                      value: f['id'].toString(),
                                      child: Text(
                                          '${f['tower_name']} - ${f['flat_number']}'),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedFlatId = val;
                                _selectedBillId = null;
                              });
                              if (val != null) _loadPendingBills(val);
                            },
                            validator: (v) =>
                                v == null ? 'Please select a flat' : null,
                          ),
                          const SizedBox(height: 14),
                          // Bill selection
                          if (_pendingBills.isNotEmpty)
                            DropdownButtonFormField<String>(
                              value: _selectedBillId,
                              decoration: InputDecoration(
                                labelText: 'Select Bill',
                                filled: true,
                                fillColor: AppColors.background,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              items: _pendingBills
                                  .map((b) => DropdownMenuItem<String>(
                                        value: b['id'].toString(),
                                        child: Text(
                                            '${b['bill_month']} - ${AppHelpers.formatCurrency(b['amount'])}'),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                setState(() => _selectedBillId = val);
                                final bill = _pendingBills.firstWhereOrNull(
                                    (b) => b['id'].toString() == val);
                                if (bill != null) {
                                  _amountController.text =
                                      (bill['amount'] ?? '').toString();
                                }
                              },
                            ),
                          const SizedBox(height: 14),
                          // Amount
                          TextFormField(
                            controller: _amountController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Amount',
                              prefixText: '\u20B9 ',
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Enter amount';
                              if (double.tryParse(v) == null) return 'Invalid amount';
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          // Payment mode
                          DropdownButtonFormField<String>(
                            value: _paymentMode,
                            decoration: InputDecoration(
                              labelText: 'Payment Mode',
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: AppConstants.paymentModes
                                .map((m) => DropdownMenuItem(
                                      value: m,
                                      child: Text(m.capitalizeFirst ?? m),
                                    ))
                                .toList(),
                            onChanged: (val) =>
                                setState(() => _paymentMode = val ?? 'upi'),
                          ),
                          const SizedBox(height: 14),
                          // Receipt number
                          TextFormField(
                            controller: _receiptController,
                            decoration: InputDecoration(
                              labelText: 'Receipt / Transaction Number',
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          // Notes
                          TextFormField(
                            controller: _notesController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              labelText: 'Notes (optional)',
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _isLoading ? null : _recordPayment,
                              icon: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.check_circle),
                              label: Text(_isLoading
                                  ? 'Recording...'
                                  : 'Record Payment'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
