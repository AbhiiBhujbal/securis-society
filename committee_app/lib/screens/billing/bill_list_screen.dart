import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class BillListScreen extends StatefulWidget {
  const BillListScreen({super.key});

  @override
  State<BillListScreen> createState() => _BillListScreenState();
}

class _BillListScreenState extends State<BillListScreen> {
  bool _isLoading = true;
  List<dynamic> _bills = [];
  List<dynamic> _filtered = [];
  String _statusFilter = 'all';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadBills();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBills() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/billing/bills');
      setState(() {
        _bills = response['data'] ?? [];
        _applyFilters();
      });
    } catch (e) {
      AppHelpers.showError('Failed to load bills');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    _filtered = _bills.where((b) {
      if (_statusFilter != 'all' && b['status'] != _statusFilter) return false;
      if (_searchController.text.isNotEmpty) {
        final q = _searchController.text.toLowerCase();
        final flat = (b['flat_number'] ?? '').toString().toLowerCase();
        final name = (b['resident_name'] ?? '').toString().toLowerCase();
        if (!flat.contains(q) && !name.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('All Bills'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by flat number or name...',
                    hintStyle: const TextStyle(color: AppColors.textHint),
                    prefixIcon:
                        const Icon(Icons.search, color: AppColors.textHint),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (_) => setState(() => _applyFilters()),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildChip('All', _statusFilter == 'all', () {
                      setState(() { _statusFilter = 'all'; _applyFilters(); });
                    }),
                    const SizedBox(width: 8),
                    _buildChip('Pending', _statusFilter == 'pending', () {
                      setState(() { _statusFilter = 'pending'; _applyFilters(); });
                    }),
                    const SizedBox(width: 8),
                    _buildChip('Paid', _statusFilter == 'paid', () {
                      setState(() { _statusFilter = 'paid'; _applyFilters(); });
                    }),
                    const SizedBox(width: 8),
                    _buildChip('Overdue', _statusFilter == 'overdue', () {
                      setState(() { _statusFilter = 'overdue'; _applyFilters(); });
                    }),
                  ],
                ),
              ],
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
                            Icon(Icons.receipt_long,
                                size: 56, color: AppColors.textHint),
                            SizedBox(height: 12),
                            Text('No bills found',
                                style:
                                    TextStyle(color: AppColors.textSecondary)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadBills,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) => _buildBillTile(_filtered[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.background,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBillTile(Map<String, dynamic> bill) {
    final status = bill['status'] ?? 'pending';
    return GestureDetector(
      onTap: () => Get.toNamed('/record-payment', arguments: bill),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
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
                color: AppHelpers.getStatusColor(status).withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.receipt,
                  color: AppHelpers.getStatusColor(status), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Flat ${bill['flat_number'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${bill['resident_name'] ?? ''} - ${bill['bill_month'] ?? ''}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                  if (status == 'overdue')
                    Text(
                      'Due: ${AppHelpers.formatDate(bill['due_date'])}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.error),
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppHelpers.formatCurrency(bill['amount']),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppHelpers.getStatusBgColor(status),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    status.capitalizeFirst ?? status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppHelpers.getStatusColor(status),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
