import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class GenerateBillsScreen extends StatefulWidget {
  const GenerateBillsScreen({super.key});

  @override
  State<GenerateBillsScreen> createState() => _GenerateBillsScreenState();
}

class _GenerateBillsScreenState extends State<GenerateBillsScreen> {
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  bool _isLoading = false;
  bool _isPreviewing = false;
  Map<String, dynamic> _preview = {};
  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  Future<void> _previewBills() async {
    setState(() => _isPreviewing = true);
    try {
      final response = await ApiClient.get('committee/billing/preview', params: {
        'month': '$_selectedMonth',
        'year': '$_selectedYear',
      });
      setState(() {
        _preview = response['data'] ?? {};
      });
    } catch (e) {
      AppHelpers.showError('Failed to load preview');
    } finally {
      setState(() => _isPreviewing = false);
    }
  }

  Future<void> _generateBills() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.post('committee/billing/generate', body: {
        'month': _selectedMonth,
        'year': _selectedYear,
      });
      if (response['success'] == true) {
        final count = response['data']?['bills_generated'] ?? 0;
        AppHelpers.showSuccess('$count bills generated successfully');
        Get.back();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to generate bills');
      }
    } catch (e) {
      AppHelpers.showError('Failed to generate bills');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Generate Bills'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Month/Year selection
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
                  const Text(
                    'Select Billing Period',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // ─── FIXED ROW ────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          value: _selectedMonth,
                          isDense: true, // ✅ reduces vertical padding
                          decoration: InputDecoration(
                            labelText: 'Month',
                            filled: true,
                            fillColor: AppColors.background,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8), // ✅ less horizontal padding
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: List.generate(12, (i) {
                            return DropdownMenuItem(
                              value: i + 1,
                              child: Text(_months[i]),
                            );
                          }),
                          onChanged: (val) {
                            setState(() {
                              _selectedMonth = val!;
                              _preview = {};
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8), // ✅ reduced gap
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _selectedYear,
                          isDense: true,
                          decoration: InputDecoration(
                            labelText: 'Year',
                            filled: true,
                            fillColor: AppColors.background,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: List.generate(3, (i) {
                            final yr = DateTime.now().year - 1 + i;
                            return DropdownMenuItem(
                                value: yr, child: Text('$yr'));
                          }),
                          onChanged: (val) {
                            setState(() {
                              _selectedYear = val!;
                              _preview = {};
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isPreviewing ? null : _previewBills,
                      icon: _isPreviewing
                          ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.preview),
                      label: const Text('Preview Bills'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.accent,
                        side: const BorderSide(color: AppColors.accent),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Preview section
            if (_preview.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bill Preview',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildPreviewRow(
                        'Total Flats', '${_preview['total_flats'] ?? 0}'),
                    _buildPreviewRow('Bills to Generate',
                        '${_preview['bills_to_generate'] ?? 0}'),
                    _buildPreviewRow('Already Generated',
                        '${_preview['already_generated'] ?? 0}'),
                    const Divider(height: 24),
                    _buildPreviewRow(
                      'Maintenance per Flat',
                      AppHelpers.formatCurrency(_preview['maintenance_amount']),
                    ),
                    _buildPreviewRow(
                      'Total Amount',
                      AppHelpers.formatCurrency(_preview['total_amount']),
                      bold: true,
                    ),
                    const SizedBox(height: 8),
                    // Bill components
                    if (_preview['components'] != null)
                      ...(_preview['components'] as List).map((c) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '  ${c['name'] ?? ''}',
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary),
                              ),
                              Text(
                                AppHelpers.formatCurrency(c['amount']),
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary),
                              ),
                            ],
                          ),
                        );
                      }),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _generateBills,
                        icon: _isLoading
                            ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.receipt_long),
                        label: Text(
                          _isLoading ? 'Generating...' : 'Generate Bills',
                        ),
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
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style:
              const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}