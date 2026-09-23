import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';
import '../../screens/home/committee_home.dart';

// ─── Color palette ──────────────────────────────────────────────
class CommitteeColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color tertiary = Color(0xFFF27121);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);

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

class GenerateBillsScreen extends StatefulWidget {
  const GenerateBillsScreen({super.key});

  @override
  State<GenerateBillsScreen> createState() => _GenerateBillsScreenState();
}

class _GenerateBillsScreenState extends State<GenerateBillsScreen>
    with SingleTickerProviderStateMixin {
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  bool _isLoading = false;
  bool _isPreviewing = false;
  Map<String, dynamic> _preview = {};

  Map<String, dynamic> _dashboardStats = {};
  bool _isLoadingStats = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _fetchDashboardStats();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // ─── (FUNCTIONALITY UNCHANGED) ──────────────────────────────────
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

  Future<void> _previewBills() async {
    setState(() => _isPreviewing = true);
    try {
      final response = await ApiClient.get(
        'maintenance/bills',
        params: {'month': '$_selectedMonth', 'year': '$_selectedYear'},
      );
      final List<dynamic> bills = response['data'] ?? [];
      double totalAmount = 0;
      int paidCount = 0, pendingCount = 0;
      for (var b in bills) {
        totalAmount += (b['total_amount'] ?? 0).toDouble();
        final status = b['status'] ?? '';
        if (status.toLowerCase() == 'paid') paidCount++;
        else if (status.toLowerCase() == 'pending') pendingCount++;
      }
      setState(() {
        _preview = {
          'bills': bills,
          'total_bills': bills.length,
          'total_amount': totalAmount,
          'paid_count': paidCount,
          'pending_count': pendingCount,
          'maintenance_amount': bills.isNotEmpty ? totalAmount / bills.length : 0,
        };
      });
      _animationController.forward(from: 0.0);
    } catch (e) {
      AppHelpers.showError('Failed to load preview: ${e.toString()}');
    } finally {
      setState(() => _isPreviewing = false);
    }
  }

  Future<void> _generateBills() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.post(
        'maintenance/generate',
        body: {'month': _selectedMonth, 'year': _selectedYear},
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

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CommitteeColors.background,
      appBar: AppBar(
        title: const Text('Generate Bills'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: CommitteeColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_dashboardStats.isNotEmpty || _isLoadingStats)
              _buildStatsSection(),
            const SizedBox(height: 20),

            // ─── Period Selection (improved) ──────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: CommitteeColors.cardGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: CommitteeColors.textHint.withOpacity(0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Billing Period',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: CommitteeColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Use a Row with labels above each dropdown
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Month',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: CommitteeColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<int>(
                              value: _selectedMonth,
                              isExpanded: true,
                              isDense: false,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: CommitteeColors.background,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              items: List.generate(12, (i) {
                                return DropdownMenuItem(
                                  value: i + 1,
                                  child: Text(
                                    _months[i],
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                );
                              }),
                              onChanged: (val) {
                                setState(() {
                                  _selectedMonth = val!;
                                  _preview = {};
                                });
                              },
                              style: const TextStyle(
                                fontSize: 14,
                                color: CommitteeColors.textPrimary,
                              ),
                              icon: const Icon(Icons.arrow_drop_down,
                                  color: CommitteeColors.primary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Year',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: CommitteeColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<int>(
                              value: _selectedYear,
                              isExpanded: true,
                              isDense: false,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: CommitteeColors.background,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              items: List.generate(3, (i) {
                                final yr = DateTime.now().year - 1 + i;
                                return DropdownMenuItem(
                                  value: yr,
                                  child: Text(
                                    '$yr',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                );
                              }),
                              onChanged: (val) {
                                setState(() {
                                  _selectedYear = val!;
                                  _preview = {};
                                });
                              },
                              style: const TextStyle(
                                fontSize: 14,
                                color: CommitteeColors.textPrimary,
                              ),
                              icon: const Icon(Icons.arrow_drop_down,
                                  color: CommitteeColors.primary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isPreviewing ? null : _previewBills,
                      icon: _isPreviewing
                          ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.preview),
                      label: const Text('Preview Bills'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CommitteeColors.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ─── Preview Section ──────────────────────────────────
            if (_preview.isNotEmpty)
              FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: CommitteeColors.cardGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: CommitteeColors.textHint.withOpacity(0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Preview Summary',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: CommitteeColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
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
                      const SizedBox(height: 16),
                      if (_preview['bills'] != null && (_preview['bills'] as List).isNotEmpty) ...[
                        const Text(
                          'Bills List',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: CommitteeColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...(_preview['bills'] as List).map((b) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.apartment,
                                      size: 16, color: CommitteeColors.textSecondary),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Flat ${b['flat_number'] ?? ''}',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ],
                              ),
                              Text(
                                AppHelpers.formatCurrency(b['total_amount']),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: CommitteeColors.primary,
                                ),
                              ),
                            ],
                          ),
                        )),
                      ] else
                        const Text(
                          'No bills found for this period',
                          style: TextStyle(
                              color: CommitteeColors.textSecondary),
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
                            backgroundColor: CommitteeColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── UI Helpers ──────────────────────────────────────────────────
  Widget _buildStatsSection() {
    final totalFlats = _dashboardStats['total_flats'] ?? 0;
    final occupied = _dashboardStats['occupied'] ?? 0;
    final pendingDues = _dashboardStats['pending_dues'] ?? 0;

    return _isLoadingStats
        ? const Center(child: CircularProgressIndicator())
        : Row(
      children: [
        _buildStatCard('Total Flats', '$totalFlats', Icons.apartment,
            CommitteeColors.primary),
        const SizedBox(width: 12),
        _buildStatCard('Occupied', '$occupied', Icons.people,
            CommitteeColors.secondary),
        const SizedBox(width: 12),
        _buildStatCard('Pending Dues',
            AppHelpers.formatCurrency(pendingDues), Icons.money_off,
            CommitteeColors.tertiary),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.9, end: 1.0),
        duration: const Duration(milliseconds: 400),
        curve: Curves.elasticOut,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: CommitteeColors.cardGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: CommitteeColors.textPrimary,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11,
                      color: CommitteeColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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
              style: const TextStyle(
                  fontSize: 14, color: CommitteeColors.textSecondary)),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: CommitteeColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}













