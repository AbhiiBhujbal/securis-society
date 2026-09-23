import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

// ─── LOCAL COLOUR EXTENSION (for gradient) ──────────────────────
class RecordColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color divider = Color(0xFFE5E7EB);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
  );
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white, Color(0xFFF8F9FE)],
  );
}

String capitalizeFirst(String? str) {
  if (str == null || str.isEmpty) return '';
  return str[0].toUpperCase() + str.substring(1);
}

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

  // ─── Fade‑in ────────────────────────────────────────────────────
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) {
      _selectedFlatId = args['flat_id']?.toString();
      _selectedBillId = args['bill_id']?.toString();
      _amountController.text = (args['amount'] ?? '').toString();
    }
    _loadFlats();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _receiptController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // ─── Data loading (unchanged) ──────────────────────────────────
  Future<void> _loadFlats() async {
    try {
      final response = await ApiClient.get('committee/occupied-flats');
      setState(() {
        _flats = response['data'] ?? [];
        _isLoadingFlats = false;
      });
      if (_selectedFlatId != null) _loadPendingBills(_selectedFlatId!);
    } catch (e) {
      setState(() => _isLoadingFlats = false);
    }
  }

  Future<void> _loadPendingBills(String flatId) async {
    try {
      final response = await ApiClient.get(
        'committee/pending-bills/$flatId',
      );
      final bills = response['data'] ?? [];
      setState(() {
        _pendingBills = bills;
      });
    } catch (e) {
      print(e);
    }
  }

  Future<void> _recordPayment() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.post(
        'maintenance/pay/$_selectedBillId',
        body: {
          'amount': double.tryParse(_amountController.text) ?? 0,
          'payment_mode': _paymentMode,
          'transaction_id': _receiptController.text.trim(),
          'notes': _notesController.text.trim(),
        },
      );
      if (response['success'] == true) {
        AppHelpers.showSuccess('Payment recorded successfully');
        Navigator.pop(context);
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to record payment');
      }
    } catch (e) {
      AppHelpers.showError('Failed to record payment');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RecordColors.background,
      appBar: AppBar(
        title: const Text('Record Payment'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: RecordColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
      ),
      body: _isLoadingFlats
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: AnimatedOpacity(
          opacity: _visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: Form(
            key: _formKey,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.9, end: 1.0),
              duration: const Duration(milliseconds: 400),
              curve: Curves.elasticOut,
              builder: (context, scale, child) {
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: RecordColors.cardGradient,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: RecordColors.textHint.withOpacity(0.15),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Payment Details',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: RecordColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        // ─── Flat selection ────────────────────
                        DropdownButtonFormField<String>(
                          value: _flats.any((f) => f['flat_id'].toString() == _selectedFlatId)
                              ? _selectedFlatId
                              : null,
                          decoration: InputDecoration(
                            labelText: 'Select Flat',
                            filled: true,
                            fillColor: RecordColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                          items: _flats
                              .map((f) => DropdownMenuItem<String>(
                            value: f['flat_id'].toString(),
                            child: Text(
                                '${f['tower_name']} - ${f['flat_number']}'),
                          ))
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedFlatId = val;
                              _selectedBillId = null;
                              _pendingBills = [];
                            });
                            if (val != null) _loadPendingBills(val);
                          },
                          validator: (v) =>
                          v == null ? 'Please select a flat' : null,
                        ),
                        const SizedBox(height: 14),

                        // ─── Bill selection ────────────────────
                        if (_pendingBills.isNotEmpty)
                          DropdownButtonFormField<String>(
                            value: _pendingBills.any((b) => b['bill_id'].toString() == _selectedBillId)
                                ? _selectedBillId
                                : null,
                            decoration: InputDecoration(
                              labelText: 'Select Bill',
                              filled: true,
                              fillColor: RecordColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                            ),
                            items: _pendingBills
                                .map((b) => DropdownMenuItem<String>(
                              value: b['bill_id'].toString(),
                              child: Text(
                                  '${b['month']} Month - ${AppHelpers.formatCurrency(b['total_amount'])}'),
                            ))
                                .toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedBillId = val;
                              });
                              final bill = _pendingBills.firstWhereOrNull(
                                    (b) => b['bill_id'].toString() == val,
                              );
                              if (bill != null) {
                                _amountController.text =
                                    (bill['total_amount'] ?? '').toString();
                              }
                            },
                          ),
                        if (_pendingBills.isEmpty && _selectedFlatId != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: RecordColors.background,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Text(
                                'No pending bills for this flat',
                                style: TextStyle(
                                  color: RecordColors.textHint,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),

                        // ─── Amount ────────────────────────────
                        TextFormField(
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Amount',
                            prefixText: '\u20B9 ',
                            filled: true,
                            fillColor: RecordColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Enter amount';
                            if (double.tryParse(v) == null) return 'Invalid amount';
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        // ─── Payment mode ──────────────────────
                        DropdownButtonFormField<String>(
                          value: _paymentMode,
                          decoration: InputDecoration(
                            labelText: 'Payment Mode',
                            filled: true,
                            fillColor: RecordColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                          items: AppConstants.paymentModes
                              .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(capitalizeFirst(m) ?? m),
                          ))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _paymentMode = val ?? 'upi'),
                        ),
                        const SizedBox(height: 14),

                        // ─── Receipt number ────────────────────
                        TextFormField(
                          controller: _receiptController,
                          decoration: InputDecoration(
                            labelText: 'Receipt / Transaction Number',
                            filled: true,
                            fillColor: RecordColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // ─── Notes ─────────────────────────────
                        TextFormField(
                          controller: _notesController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Notes (optional)',
                            filled: true,
                            fillColor: RecordColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // ─── Submit button ─────────────────────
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
                                    strokeWidth: 2,
                                    color: Colors.white))
                                : const Icon(Icons.check_circle),
                            label: Text(_isLoading
                                ? 'Recording...'
                                : 'Record Payment'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: RecordColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}














