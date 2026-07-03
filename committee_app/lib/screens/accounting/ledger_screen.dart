import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class LedgerScreen extends StatefulWidget {
  const LedgerScreen({super.key});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  bool _isLoading = true;
  List<dynamic> _entries = [];
  Map<String, dynamic> _summary = {};

  @override
  void initState() {
    super.initState();
    _loadLedger();
  }

  Future<void> _loadLedger() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient.get('committee/ledger'),
        ApiClient.get('committee/ledger/summary'),
      ]);
      setState(() {
        _entries = results[0]['data'] ?? [];
        _summary = results[1]['data'] ?? {};
      });
    } catch (e) {
      AppHelpers.showError('Failed to load ledger');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('General Ledger'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadLedger,
              child: Column(
                children: [
                  // Summary bar
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: AppColors.surface,
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildSummaryItem(
                            'Income',
                            _summary['total_income'] ?? 0,
                            AppColors.success,
                            Icons.arrow_downward,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: AppColors.divider,
                        ),
                        Expanded(
                          child: _buildSummaryItem(
                            'Expenses',
                            _summary['total_expense'] ?? 0,
                            AppColors.error,
                            Icons.arrow_upward,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: AppColors.divider,
                        ),
                        Expanded(
                          child: _buildSummaryItem(
                            'Balance',
                            _summary['balance'] ?? 0,
                            (_summary['balance'] ?? 0) >= 0
                                ? AppColors.success
                                : AppColors.error,
                            Icons.account_balance_wallet,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Ledger entries
                  Expanded(
                    child: _entries.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.book_outlined,
                                    size: 56, color: AppColors.textHint),
                                SizedBox(height: 12),
                                Text('No ledger entries',
                                    style: TextStyle(
                                        color: AppColors.textSecondary)),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _entries.length,
                            itemBuilder: (_, i) =>
                                _buildLedgerEntry(_entries[i]),
                          ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryItem(
      String label, dynamic amount, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(height: 4),
        Text(
          AppHelpers.formatCurrency(amount),
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w800, color: color),
        ),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildLedgerEntry(Map<String, dynamic> entry) {
    final isIncome = entry['type'] == 'income';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (isIncome ? AppColors.success : AppColors.error)
                  .withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isIncome ? Icons.arrow_downward : Icons.arrow_upward,
              color: isIncome ? AppColors.success : AppColors.error,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry['title'] ?? '',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(
                  '${(entry['category'] ?? '').toString().capitalizeFirst} - ${AppHelpers.formatDate(entry['date'])}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'} ${AppHelpers.formatCurrency(entry['amount'])}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isIncome ? AppColors.success : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}
