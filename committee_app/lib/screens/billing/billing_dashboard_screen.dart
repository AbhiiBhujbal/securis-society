import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

// ─── LOCAL COLOUR PALETTE ────────────────────────────────────────
class BillingColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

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

class BillingDashboardScreen extends StatefulWidget {
  const BillingDashboardScreen({super.key});

  @override
  State<BillingDashboardScreen> createState() => _BillingDashboardScreenState();
}

class _BillingDashboardScreenState extends State<BillingDashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _overview = {};
  List<dynamic> _recentPayments = [];

  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient.get('committee/billing/overview'),
        ApiClient.get('committee/billing/recent-payments', params: {'limit': '10'}),
      ]);

      setState(() {
        _overview = results[0]['data']['monthly'] ?? {};
        _recentPayments = results[1]['data'] ?? [];
      });
    } catch (e) {
      AppHelpers.showError('Failed to load billing data');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ─── Status colour helper ──────────────────────────────────────
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return BillingColors.success;
      case 'pending':
        return BillingColors.warning;
      case 'overdue':
        return BillingColors.error;
      default:
        return BillingColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BillingColors.background,
      appBar: AppBar(
        title: const Text('Billing Dashboard'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: BillingColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => Get.toNamed('/generate-bills'),
            tooltip: 'Generate Bills',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadData,
        color: BillingColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: AnimatedOpacity(
            opacity: _visible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Revenue overview cards ─────────────────────
                Row(
                  children: [
                    _buildAmountCard(
                      'Total Collected',
                      _overview['total_collected'] ?? 0,
                      Icons.account_balance_wallet,
                      BillingColors.success,
                      index: 0,
                    ),
                    const SizedBox(width: 12),
                    _buildAmountCard(
                      'Pending',
                      _overview['total_pending'] ?? 0,
                      Icons.pending,
                      BillingColors.warning,
                      index: 1,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildAmountCard(
                      'Overdue',
                      _overview['total_overdue'] ?? 0,
                      Icons.error_outline,
                      BillingColors.error,
                      index: 2,
                    ),
                    const SizedBox(width: 12),
                    _buildAmountCard(
                      'This Month',
                      _overview['paid_transactions'] ?? 0,
                      Icons.calendar_today,
                      BillingColors.info,
                      isCurrency: false,
                      index: 3,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // ─── Quick action buttons ──────────────────────
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                          'Generate Bills', Icons.receipt, () {
                        Get.toNamed('/generate-bills');
                      }),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildActionBtn(
                          'Record Payment', Icons.payment, () {
                        Get.toNamed('/record-payment');
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionBtn(
                          'All Bills', Icons.list_alt, () {
                        Get.toNamed('/bill-list');
                      }),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildActionBtn(
                          'Financial Report', Icons.bar_chart, () {
                        Get.toNamed('/financial-report');
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // ─── Collection Rate ──────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: BillingColors.cardGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: BillingColors.textHint.withOpacity(0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Collection Rate',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: BillingColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildProgressBar(
                        'This Month',
                        (_overview['collection_rate'] ?? 0).toDouble(),
                        BillingColors.success,
                      ),
                      const SizedBox(height: 10),
                      _buildProgressBar(
                        'Overall',
                        (_overview['overall_rate'] ?? 0).toDouble(),
                        BillingColors.info,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // ─── Recent payments ──────────────────────────
                const Text(
                  'Recent Payments',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: BillingColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (_recentPayments.isEmpty)
                  _buildEmpty('No recent payments')
                else
                  ..._recentPayments
                      .asMap()
                      .entries
                      .map((entry) => _buildPaymentTile(entry.value, entry.key)),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Amount Card ──────────────────────────────────────────────
  Widget _buildAmountCard(
      String title,
      dynamic amount,
      IconData icon,
      Color color, {
        bool isCurrency = true,
        required int index,
      }) {
    return Expanded(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.8, end: 1.0),
        duration: const Duration(milliseconds: 400),
        curve: Curves.elasticOut,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: BillingColors.cardGradient,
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
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isCurrency
                        ? AppHelpers.formatCurrency(amount)
                        : amount.toString(),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: BillingColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(title,
                      style: const TextStyle(
                          fontSize: 12, color: BillingColors.textSecondary)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Quick Action Button ──────────────────────────────────────
  Widget _buildActionBtn(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: BillingColors.cardGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: BillingColors.textHint.withOpacity(0.1),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: BillingColors.accent),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: BillingColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Progress Bar ────────────────────────────────────────────
  Widget _buildProgressBar(String label, double percent, Color color) {
    final pct = percent.clamp(0, 100);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 13, color: BillingColors.textSecondary)),
            Text('${pct.toStringAsFixed(0)}%',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: pct / 100,
            backgroundColor: color.withOpacity(0.12),
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  // ─── Payment Tile (status‑color coded) ──────────────────────
  Widget _buildPaymentTile(Map<String, dynamic> payment, int index) {
    final status = payment['status'] ?? '';
    final statusColor = _getStatusColor(status);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: BillingColors.cardGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: statusColor.withOpacity(0.08),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Icon container – colour matches status
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    status == 'paid' ? Icons.check_circle : Icons.payment,
                    color: statusColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Flat ${payment['flat_number'] ?? ''}',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600, color: BillingColors.textPrimary),
                      ),
                      const SizedBox(height: 3),
                      // Status text – colour matches status
                      Text(
                        status.isNotEmpty ? status[0].toUpperCase() + status.substring(1) : '',
                        style: TextStyle(
                          fontSize: 12,
                          color: statusColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Amount – colour matches status
                Text(
                  AppHelpers.formatCurrency(payment['total_amount']),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmpty(String msg) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: BillingColors.cardGradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: BillingColors.textHint.withOpacity(0.08),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
          child: Text(msg,
              style: const TextStyle(color: BillingColors.textHint, fontSize: 13))),
    );
  }
}



