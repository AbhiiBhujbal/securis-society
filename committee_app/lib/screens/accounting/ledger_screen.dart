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
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadLedger();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('General Ledger'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF6C2BD9), //
                Color(0xFFE94057), //
              ],
            ),
          ),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.push_pin, color: Colors.white, size: 22),
            onPressed: () {
              Get.snackbar(
                'Pin',
                'Pin feature coming soon!',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: AppColors.info,
                colorText: Colors.white,
              );
            },
            tooltip: 'Pin',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadLedger,
        color: AppColors.primary,
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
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
                      AppColors.primary,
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
                        size: 56, color: AppColors.textHint),
                    SizedBox(height: 12),
                    Text('No ledger entries',
                        style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              )
                  : RefreshIndicator(
                onRefresh: _loadLedger,
                color: AppColors.primary,
                child: AnimatedOpacity(
                  opacity: _visible ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _entries.length,
                    itemBuilder: (_, i) =>
                        _buildLedgerEntry(_entries[i], i),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, dynamic amount, Color color, IconData icon) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.8, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.elasticOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Column(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(height: 4),
              Text(
                '₹${(amount ?? 0).toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLedgerEntry(Map<String, dynamic> entry, int index) {
    final isIncome = entry['type'] == 'income';
    final color = isIncome ? AppColors.success : AppColors.error;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 6,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border(
                left: BorderSide(color: color, width: 4),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                    color: color,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry['title'] ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${(entry['category'] ?? '').toString().capitalizeFirst} - ${entry['date']?.toString().split('T')[0] ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${isIncome ? '+' : '-'} ₹${(entry['amount'] ?? 0).toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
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
// class LedgerScreen extends StatefulWidget {
//   const LedgerScreen({super.key});
//
//   @override
//   State<LedgerScreen> createState() => _LedgerScreenState();
// }
//
// class _LedgerScreenState extends State<LedgerScreen> {
//   bool _isLoading = true;
//   List<dynamic> _entries = [];
//   Map<String, dynamic> _summary = {};
//
//   @override
//   void initState() {
//     super.initState();
//     _loadLedger();
//   }
//
//   // ✅ API CALL - accounting module
//   Future<void> _loadLedger() async {
//     setState(() => _isLoading = true);
//     try {
//       final results = await Future.wait([
//         ApiClient.get('accounting/ledger'),
//         ApiClient.get('accounting/ledger/summary'),
//       ]);
//       setState(() {
//         _entries = results[0]['data'] ?? [];
//         _summary = results[1]['data'] ?? {};
//       });
//     } catch (e) {
//       Get.snackbar('Error', 'Failed to load ledger');
//     } finally {
//       setState(() => _isLoading = false);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,
//       appBar: AppBar(
//         title: const Text('General Ledger'),
//         backgroundColor: Colors.blue.shade700,
//         foregroundColor: Colors.white,
//         elevation: 0,
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : RefreshIndicator(
//         onRefresh: _loadLedger,
//         child: Column(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(16),
//               color: Colors.white,
//               child: Row(
//                 children: [
//                   Expanded(
//                     child: _buildSummaryItem(
//                       'Income',
//                       _summary['total_income'] ?? 0,
//                       Colors.green,
//                       Icons.arrow_downward,
//                     ),
//                   ),
//                   Container(
//                     width: 1,
//                     height: 40,
//                     color: Colors.grey.shade300,
//                   ),
//                   Expanded(
//                     child: _buildSummaryItem(
//                       'Expenses',
//                       _summary['total_expense'] ?? 0,
//                       Colors.red,
//                       Icons.arrow_upward,
//                     ),
//                   ),
//                   Container(
//                     width: 1,
//                     height: 40,
//                     color: Colors.grey.shade300,
//                   ),
//                   Expanded(
//                     child: _buildSummaryItem(
//                       'Balance',
//                       _summary['balance'] ?? 0,
//                       (_summary['balance'] ?? 0) >= 0
//                           ? Colors.green
//                           : Colors.red,
//                       Icons.account_balance_wallet,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             Expanded(
//               child: _entries.isEmpty
//                   ? const Center(
//                 child: Column(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     Icon(Icons.book_outlined,
//                         size: 56, color: Colors.grey),
//                     SizedBox(height: 12),
//                     Text('No ledger entries',
//                         style: TextStyle(color: Colors.grey)),
//                   ],
//                 ),
//               )
//                   : ListView.builder(
//                 padding: const EdgeInsets.all(16),
//                 itemCount: _entries.length,
//                 itemBuilder: (_, i) =>
//                     _buildLedgerEntry(_entries[i]),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildSummaryItem(
//       String label, dynamic amount, Color color, IconData icon) {
//     return Column(
//       children: [
//         Icon(icon, size: 16, color: color),
//         const SizedBox(height: 4),
//         Text(
//           '₹${(amount ?? 0).toStringAsFixed(2)}',
//           style: TextStyle(
//               fontSize: 14, fontWeight: FontWeight.w800, color: color),
//         ),
//         Text(label,
//             style: const TextStyle(
//                 fontSize: 11, color: Colors.grey)),
//       ],
//     );
//   }
//
//   Widget _buildLedgerEntry(Map<String, dynamic> entry) {
//     final isIncome = entry['type'] == 'income';
//     return Container(
//       margin: const EdgeInsets.only(bottom: 8),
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
//               color: (isIncome ? Colors.green : Colors.red).withOpacity(0.12),
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: Icon(
//               isIncome ? Icons.arrow_downward : Icons.arrow_upward,
//               color: isIncome ? Colors.green : Colors.red,
//               size: 18,
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(entry['title'] ?? '',
//                     style: const TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.black87)),
//                 const SizedBox(height: 2),
//                 Text(
//                   '${(entry['category'] ?? '').toString().capitalizeFirst} - ${entry['date']?.toString().split('T')[0] ?? ''}',
//                   style: const TextStyle(
//                       fontSize: 12, color: Colors.grey),
//                 ),
//               ],
//             ),
//           ),
//           Text(
//             '${isIncome ? '+' : '-'} ₹${(entry['amount'] ?? 0).toStringAsFixed(2)}',
//             style: TextStyle(
//               fontSize: 14,
//               fontWeight: FontWeight.w700,
//               color: isIncome ? Colors.green : Colors.red,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }