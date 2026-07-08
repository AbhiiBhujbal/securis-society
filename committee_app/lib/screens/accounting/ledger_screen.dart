import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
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

  // ✅ API CALL - accounting module
  Future<void> _loadLedger() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient.get('accounting/ledger'),
        ApiClient.get('accounting/ledger/summary'),
      ]);
      setState(() {
        _entries = results[0]['data'] ?? [];
        _summary = results[1]['data'] ?? {};
      });
    } catch (e) {
      Get.snackbar('Error', 'Failed to load ledger');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('General Ledger'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadLedger,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: _buildSummaryItem(
                      'Income',
                      _summary['total_income'] ?? 0,
                      Colors.green,
                      Icons.arrow_downward,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: Colors.grey.shade300,
                  ),
                  Expanded(
                    child: _buildSummaryItem(
                      'Expenses',
                      _summary['total_expense'] ?? 0,
                      Colors.red,
                      Icons.arrow_upward,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: Colors.grey.shade300,
                  ),
                  Expanded(
                    child: _buildSummaryItem(
                      'Balance',
                      _summary['balance'] ?? 0,
                      (_summary['balance'] ?? 0) >= 0
                          ? Colors.green
                          : Colors.red,
                      Icons.account_balance_wallet,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _entries.isEmpty
                  ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.book_outlined,
                        size: 56, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('No ledger entries',
                        style: TextStyle(color: Colors.grey)),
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
          '₹${(amount ?? 0).toStringAsFixed(2)}',
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w800, color: color),
        ),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _buildLedgerEntry(Map<String, dynamic> entry) {
    final isIncome = entry['type'] == 'income';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 4)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (isIncome ? Colors.green : Colors.red).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isIncome ? Icons.arrow_downward : Icons.arrow_upward,
              color: isIncome ? Colors.green : Colors.red,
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
                        color: Colors.black87)),
                const SizedBox(height: 2),
                Text(
                  '${(entry['category'] ?? '').toString().capitalizeFirst} - ${entry['date']?.toString().split('T')[0] ?? ''}',
                  style: const TextStyle(
                      fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'} ₹${(entry['amount'] ?? 0).toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isIncome ? Colors.green : Colors.red,
            ),
          ),
        ],
      ),
    );
  }
}