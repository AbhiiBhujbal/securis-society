import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class BillColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color error = Color(0xFFEF4444);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
  );
}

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

  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadBills();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBills() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('maintenance/bills');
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
      backgroundColor: BillColors.background,
      appBar: AppBar(
        title: const Text('All Bills'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: BillColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: BillColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: BillColors.textHint.withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by flat or name...',
                    hintStyle: const TextStyle(color: BillColors.textHint),
                    prefixIcon: const Icon(Icons.search, color: BillColors.textHint),
                    filled: true,
                    fillColor: BillColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (_) => setState(() => _applyFilters()),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('All', _statusFilter == 'all', () {
                        setState(() {
                          _statusFilter = 'all';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildFilterChip('Pending', _statusFilter == 'pending', () {
                        setState(() {
                          _statusFilter = 'pending';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildFilterChip('Paid', _statusFilter == 'paid', () {
                        setState(() {
                          _statusFilter = 'paid';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildFilterChip('Overdue', _statusFilter == 'overdue', () {
                        setState(() {
                          _statusFilter = 'overdue';
                          _applyFilters();
                        });
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long,
                      size: 56, color: BillColors.textHint),
                  const SizedBox(height: 12),
                  const Text('No bills found',
                      style: TextStyle(color: BillColors.textSecondary)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadBills,
              color: BillColors.primary,
              child: AnimatedOpacity(
                opacity: _visible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _filtered.length,
                  itemBuilder: (_, i) => _buildBillTile(_filtered[i], i),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
            colors: [BillColors.primary, BillColors.secondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : const LinearGradient(
            colors: [BillColors.background, BillColors.background],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? BillColors.primary : BillColors.divider,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : BillColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildBillTile(Map<String, dynamic> bill, int index) {
    final status = bill['status'] ?? 'pending';
    String displayStatus = status.isNotEmpty
        ? status[0].toUpperCase() + status.substring(1)
        : status;

    // ─── No background colour (transparent) ──────────────────────

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: GestureDetector(
            onTap: () => Get.toNamed('/record-payment', arguments: bill),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              // No color set → transparent → shows scaffold background
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      status == 'paid' ? Icons.check_circle : Icons.receipt,
                      color: _getStatusColor(status),
                      size: 18,
                    ),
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
                            color: BillColors.textSecondary,
                          ),
                        ),
                        if (status == 'overdue')
                          Text(
                            'Due: ${AppHelpers.formatDate(bill['due_date'])}',
                            style: const TextStyle(
                                fontSize: 11, color: BillColors.error),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppHelpers.formatCurrency(bill['total_amount']),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: BillColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: _getStatusColor(status),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          displayStatus,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'paid':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'overdue':
        return Colors.red;
      default:
        return BillColors.textSecondary;
    }
  }
}











