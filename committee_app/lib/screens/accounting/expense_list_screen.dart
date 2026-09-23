import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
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
  bool _visible = false;

  final List<String> _categories = [
    'all', 'maintenance', 'utilities', 'salary', 'repairs', 'security', 'other'
  ];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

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

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final total = _filtered.fold<double>(
        0, (sum, e) => sum + ((e['amount'] ?? 0) as num).toDouble());

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Expenses'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
            ),
          ),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.book),
            onPressed: () => Get.toNamed('/ledger'),
            tooltip: 'Ledger',
          ),
        ],
      ),
      floatingActionButton: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.8, end: 1.0),
        duration: const Duration(milliseconds: 500),
        curve: Curves.elasticOut,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: FloatingActionButton(
              onPressed: () async {
                await Get.toNamed('/add-expense');
                _loadExpenses();
              },
              backgroundColor: AppColors.accent,
              child: const Icon(Icons.add, color: Colors.white),
            ),
          );
        },
      ),
      body: Column(
        children: [
          // ─── Total expenses (glass‑morphic) ─────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textHint.withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Expenses',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '₹${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
          ),
          // ─── Category filters ────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppColors.surface,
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
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: selected
                            ? const LinearGradient(
                          colors: [AppColors.primary, AppColors.secondary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                            : const LinearGradient(
                          colors: [AppColors.background, AppColors.background],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? AppColors.primary : AppColors.divider,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        _capitalize(c),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          // ─── Expense list ────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_balance_outlined,
                      size: 56, color: AppColors.textHint),
                  SizedBox(height: 12),
                  Text('No expenses found',
                      style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadExpenses,
              color: AppColors.primary,
              child: AnimatedOpacity(
                opacity: _visible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _filtered.length,
                  itemBuilder: (_, i) =>
                      _buildExpenseTile(_filtered[i], i),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseTile(Map<String, dynamic> expense, int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textHint.withOpacity(0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border(
                left: BorderSide(color: AppColors.error, width: 4),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.receipt_long, color: AppColors.error, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense['title'] ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${_capitalize(expense['category'] ?? '')} - ${expense['date']?.toString().split('T')[0] ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (expense['vendor_name'] != null)
                        Text(
                          'Vendor: ${expense['vendor_name']}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  '₹${(expense['amount'] ?? 0).toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}











// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import '../../api/api_client.dart';
// import '../../utils/helpers.dart';
//
// class ExpenseListScreen extends StatefulWidget {
//   const ExpenseListScreen({super.key});
//
//   @override
//   State<ExpenseListScreen> createState() => _ExpenseListScreenState();
// }
//
// class _ExpenseListScreenState extends State<ExpenseListScreen> {
//   bool _isLoading = true;
//   List<dynamic> _expenses = [];
//   List<dynamic> _filtered = [];
//   String _categoryFilter = 'all';
//   final List<String> _categories = [
//     'all', 'maintenance', 'utilities', 'salary', 'repairs', 'security', 'other'
//   ];
//
//   @override
//   void initState() {
//     super.initState();
//     _loadExpenses();
//   }
//
//   // ✅ API CALL - accounting module use kar rahe hain
//   Future<void> _loadExpenses() async {
//     setState(() => _isLoading = true);
//     try {
//       final response = await ApiClient.get('accounting/expenses');
//       setState(() {
//         _expenses = response['data'] ?? [];
//         _applyFilter();
//       });
//     } catch (e) {
//       Get.snackbar('Error', 'Failed to load expenses');
//     } finally {
//       setState(() => _isLoading = false);
//     }
//   }
//
//   void _applyFilter() {
//     if (_categoryFilter == 'all') {
//       _filtered = _expenses;
//     } else {
//       _filtered =
//           _expenses.where((e) => e['category'] == _categoryFilter).toList();
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final total = _filtered.fold<double>(
//         0, (sum, e) => sum + ((e['amount'] ?? 0) as num).toDouble());
//
//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,
//       appBar: AppBar(
//         title: const Text('Expenses'),
//         backgroundColor: Colors.blue.shade700,
//         foregroundColor: Colors.white,
//         elevation: 0,
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.book),
//             onPressed: () => Get.toNamed('/ledger'),
//             tooltip: 'Ledger',
//           ),
//         ],
//       ),
//       floatingActionButton: FloatingActionButton(
//         onPressed: () async {
//           await Get.toNamed('/add-expense');
//           _loadExpenses();
//         },
//         backgroundColor: Colors.blue.shade700,
//         child: const Icon(Icons.add, color: Colors.white),
//       ),
//       body: Column(
//         children: [
//           Container(
//             width: double.infinity,
//             padding: const EdgeInsets.all(16),
//             color: Colors.blue.shade50,
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 const Text('Total Expenses',
//                     style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.grey)),
//                 Text('₹${total.toStringAsFixed(2)}',
//                     style: const TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.w800,
//                         color: Colors.red)),
//               ],
//             ),
//           ),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//             color: Colors.white,
//             child: SingleChildScrollView(
//               scrollDirection: Axis.horizontal,
//               child: Row(
//                 children: _categories.map((c) {
//                   final selected = _categoryFilter == c;
//                   return GestureDetector(
//                     onTap: () => setState(() {
//                       _categoryFilter = c;
//                       _applyFilter();
//                     }),
//                     child: Container(
//                       margin: const EdgeInsets.only(right: 8),
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 14, vertical: 8),
//                       decoration: BoxDecoration(
//                         color: selected
//                             ? Colors.blue.shade700
//                             : Colors.grey.shade200,
//                         borderRadius: BorderRadius.circular(20),
//                       ),
//                       child: Text(
//                         c.capitalizeFirst ?? c,
//                         style: TextStyle(
//                           fontSize: 12,
//                           fontWeight: FontWeight.w600,
//                           color: selected ? Colors.white : Colors.grey.shade700,
//                         ),
//                       ),
//                     ),
//                   );
//                 }).toList(),
//               ),
//             ),
//           ),
//           Expanded(
//             child: _isLoading
//                 ? const Center(child: CircularProgressIndicator())
//                 : _filtered.isEmpty
//                 ? const Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(Icons.account_balance_outlined,
//                       size: 56, color: Colors.grey),
//                   SizedBox(height: 12),
//                   Text('No expenses found',
//                       style: TextStyle(color: Colors.grey)),
//                 ],
//               ),
//             )
//                 : RefreshIndicator(
//               onRefresh: _loadExpenses,
//               child: ListView.builder(
//                 padding: const EdgeInsets.all(16),
//                 itemCount: _filtered.length,
//                 itemBuilder: (_, i) =>
//                     _buildExpenseTile(_filtered[i]),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildExpenseTile(Map<String, dynamic> expense) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 10),
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 4)],
//       ),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color: Colors.red.shade50,
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: const Icon(Icons.receipt_long, color: Colors.red, size: 20),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(expense['title'] ?? '',
//                     style: const TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.black87)),
//                 const SizedBox(height: 3),
//                 Text(
//                   '${(expense['category'] ?? '').toString().capitalizeFirst} - ${expense['date']?.toString().split('T')[0] ?? ''}',
//                   style: const TextStyle(
//                       fontSize: 12, color: Colors.grey),
//                 ),
//                 if (expense['vendor_name'] != null)
//                   Text('Vendor: ${expense['vendor_name']}',
//                       style: const TextStyle(
//                           fontSize: 11, color: Colors.grey)),
//               ],
//             ),
//           ),
//           Text(
//             '₹${(expense['amount'] ?? 0).toStringAsFixed(2)}',
//             style: const TextStyle(
//                 fontSize: 15,
//                 fontWeight: FontWeight.w700,
//                 color: Colors.red),
//           ),
//         ],
//       ),
//     );
//   }
// }