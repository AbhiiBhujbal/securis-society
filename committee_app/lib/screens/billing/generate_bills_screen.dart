import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../screens/home/committee_home.dart';//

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
  Map<String, dynamic> _preview = {}; // will hold summary + list

  // Dashboard stats
  Map<String, dynamic> _dashboardStats = {};
  bool _isLoadingStats = false;

  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  void initState() {
    super.initState();
    _fetchDashboardStats();
  }

  // ─── Fetch dashboard stats ──────────────────────────────────────────
  Future<void> _fetchDashboardStats() async {
    setState(() => _isLoadingStats = true);
    try {
      final response = await ApiClient.get('committee/dashboard-stats');
      setState(() {
        _dashboardStats = response['data'] ?? {};
      });
    } catch (e) {
      AppHelpers.showError('Failed to load dashboard stats');
    } finally {
      setState(() => _isLoadingStats = false);
    }
  }

  // ─── Preview bills ──────────────────────────────────────────────────
  Future<void> _previewBills() async {
    setState(() => _isPreviewing = true);
    try {
      final response = await ApiClient.get(
        'maintenance/bills',
        params: {
          'month': '$_selectedMonth',
          'year': '$_selectedYear',
        },
      );

      // The API returns { data: [...] }
      final List<dynamic> bills = response['data'] ?? [];

      // Compute summary from the list
      final totalBills = bills.length;
      double totalAmount = 0;
      for (var b in bills) {
        totalAmount += (b['total_amount'] ?? 0).toDouble();
      }
      // Optional: count paid/pending if status exists
      int paidCount = 0;
      int pendingCount = 0;
      for (var b in bills) {
        final status = b['status'] ?? '';
        if (status.toLowerCase() == 'paid') paidCount++;
        else if (status.toLowerCase() == 'pending') pendingCount++;
      }

      setState(() {
        _preview = {
          'bills': bills,                     // full list
          'total_bills': totalBills,
          'total_amount': totalAmount,
          'paid_count': paidCount,
          'pending_count': pendingCount,
          // Keep compatibility with old fields (optional)
          'bills_to_generate': totalBills,
          'already_generated': 0,             // not available from this endpoint
          'maintenance_amount': totalBills > 0 ? (totalAmount / totalBills) : 0,
        };
      });
    } catch (e) {
      AppHelpers.showError('Failed to load preview: ${e.toString()}');
    } finally {
      setState(() => _isPreviewing = false);
    }
  }

  // ─── Generate bills ──────────────────────────────────────────────────
  Future<void> _generateBills() async {
    setState(() => _isLoading = true);
    try {
      // ⚠️ CONFIRM THIS ENDPOINT WITH YOUR BACKEND
      final response = await ApiClient.post(
        'maintenance/generate',   // or 'committee/billing/generate' etc.
        body: {
          'month': _selectedMonth,
          'year': _selectedYear,
        },
      );
      if (response['success'] == true) {
        final count = response['data']?['bills_generated'] ?? 0;

        AppHelpers.showSuccess('$count bills generated successfully');

        Get.offAll(() => const CommitteeHome());
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to generate bills');
      }
    } catch (e) {
      AppHelpers.showError('Failed to generate bills: ${e.toString()}');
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
            // ─── Dashboard Stats Card ──────────────────────────────────
            if (_dashboardStats.isNotEmpty || _isLoadingStats)
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                ),
                child: _isLoadingStats
                    ? const Center(child: CircularProgressIndicator())
                    : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dashboard Overview',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    _buildStatsRow('Total Flats', _dashboardStats['total_flats']),
                    _buildStatsRow('Occupied', _dashboardStats['occupied']),
                    _buildStatsRow('Pending Dues', _dashboardStats['pending_dues']),
                  ],
                ),
              ),

            // ─── Month/Year Selection ──────────────────────────────────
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
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          value: _selectedMonth,
                          isDense: true,
                          decoration: InputDecoration(
                            labelText: 'Month',
                            filled: true,
                            fillColor: AppColors.background,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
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
                      const SizedBox(width: 8),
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

            // ─── Preview Section ────────────────────────────────────────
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
                        'Total Bills', '${_preview['total_bills'] ?? 0}'),
                    _buildPreviewRow(
                        'Paid', '${_preview['paid_count'] ?? 0}'),
                    _buildPreviewRow(
                        'Pending', '${_preview['pending_count'] ?? 0}'),
                    const Divider(height: 24),
                    _buildPreviewRow(
                      'Average Maintenance',
                      AppHelpers.formatCurrency(_preview['maintenance_amount']),
                    ),
                    _buildPreviewRow(
                      'Total Amount',
                      AppHelpers.formatCurrency(_preview['total_amount']),
                      bold: true,
                    ),
                    const SizedBox(height: 12),
                    // Show list of bills (optional)
                    if (_preview['bills'] != null && (_preview['bills'] as List).isNotEmpty) ...[
                      const Text(
                        'Bills List',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...(_preview['bills'] as List).map((b) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Flat ${b['flat_number'] ?? ''}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            Text(
                              AppHelpers.formatCurrency(b['total_amount']),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      )),
                    ] else
                      const Text(
                        'No bills found for this period',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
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

  Widget _buildStatsRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          Text(
            value?.toString() ?? 'N/A',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}