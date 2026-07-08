import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';

class ExpenseListScreen extends StatefulWidget {
  const ExpenseListScreen({super.key});

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  bool _isLoading = true;
  List<dynamic> _expenses = [];
  List<dynamic> _filtered = [];
  String _categoryFilter = 'all';
  final List<String> _categories = [
    'all', 'maintenance', 'utilities', 'salary', 'repairs', 'security', 'other'
  ];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  // ✅ API CALL - accounting module use kar rahe hain
  Future<void> _loadExpenses() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('accounting/expenses');
      setState(() {
        _expenses = response['data'] ?? [];
        _applyFilter();
      });
    } catch (e) {
      Get.snackbar('Error', 'Failed to load expenses');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilter() {
    if (_categoryFilter == 'all') {
      _filtered = _expenses;
    } else {
      _filtered =
          _expenses.where((e) => e['category'] == _categoryFilter).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _filtered.fold<double>(
        0, (sum, e) => sum + ((e['amount'] ?? 0) as num).toDouble());

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Expenses'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.book),
            onPressed: () => Get.toNamed('/ledger'),
            tooltip: 'Ledger',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Get.toNamed('/add-expense');
          _loadExpenses();
        },
        backgroundColor: Colors.blue.shade700,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Expenses',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey)),
                Text('₹${total.toStringAsFixed(2)}',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.red)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((c) {
                  final selected = _categoryFilter == c;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _categoryFilter = c;
                      _applyFilter();
                    }),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.blue.shade700
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        c.capitalizeFirst ?? c,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_balance_outlined,
                      size: 56, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('No expenses found',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadExpenses,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filtered.length,
                itemBuilder: (_, i) =>
                    _buildExpenseTile(_filtered[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseTile(Map<String, dynamic> expense) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.receipt_long, color: Colors.red, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(expense['title'] ?? '',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87)),
                const SizedBox(height: 3),
                Text(
                  '${(expense['category'] ?? '').toString().capitalizeFirst} - ${expense['date']?.toString().split('T')[0] ?? ''}',
                  style: const TextStyle(
                      fontSize: 12, color: Colors.grey),
                ),
                if (expense['vendor_name'] != null)
                  Text('Vendor: ${expense['vendor_name']}',
                      style: const TextStyle(
                          fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          Text(
            '₹${(expense['amount'] ?? 0).toStringAsFixed(2)}',
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.red),
          ),
        ],
      ),
    );
  }
}