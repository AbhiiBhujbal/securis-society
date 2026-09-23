import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

// ─── LOCAL COLOUR PALETTE ────────────────────────────────────────
class ReportColors {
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
  static const Color error = Color(0xFFEF4444);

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

class FinancialReportScreen extends StatefulWidget {
  const FinancialReportScreen({super.key});

  @override
  State<FinancialReportScreen> createState() => _FinancialReportScreenState();
}

class _FinancialReportScreenState extends State<FinancialReportScreen> {
  bool _isLoading = true;
  String _period = 'monthly';
  Map<String, dynamic> _report = {};
  List<dynamic> _chartData = [];

  // ─── Fade‑in ────────────────────────────────────────────────────
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadReport();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('accounting/summary',
          params: {'period': _period});
      setState(() {
        _report = response['data'] ?? {};
        _chartData = _report['chart_data'] ?? [];
      });
    } catch (e) {
      AppHelpers.showError('Failed to load report');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReportColors.background,
      appBar: AppBar(
        title: const Text('Financial Report'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: ReportColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadReport,
        color: ReportColors.primary,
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
                // ─── Period toggle (animated pill) ────────────
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: ReportColors.surface,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: ReportColors.textHint.withOpacity(0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      _buildToggle('Monthly', _period == 'monthly', () {
                        setState(() => _period = 'monthly');
                        _loadReport();
                      }),
                      _buildToggle('Yearly', _period == 'yearly', () {
                        setState(() => _period = 'yearly');
                        _loadReport();
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ─── Summary cards ─────────────────────────────
                Row(
                  children: [
                    _buildSummaryCard('Total Income',
                        _report['total_income'] ?? 0, ReportColors.success),
                    const SizedBox(width: 12),
                    _buildSummaryCard('Total Expense',
                        _report['total_expenses'] ?? 0, ReportColors.error),
                  ],
                ),
                const SizedBox(height: 12),

                // ─── Net Balance ───────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: ReportColors.cardGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: ReportColors.textHint.withOpacity(0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text('Net Balance',
                          style: TextStyle(
                              fontSize: 13,
                              color: ReportColors.textSecondary)),
                      const SizedBox(height: 4),
                      Text(
                        AppHelpers.formatCurrency(_report['balance'] ?? 0),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: (_report['balance'] ?? 0) >= 0
                              ? ReportColors.success
                              : ReportColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ─── Revenue vs Expenses chart ─────────────────
                const Text(
                  'Revenue vs Expenses',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: ReportColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  height: 250,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: ReportColors.cardGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: ReportColors.textHint.withOpacity(0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: _chartData.isEmpty
                      ? const Center(
                      child: Text('No data available',
                          style: TextStyle(color: ReportColors.textHint)))
                      : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: _getMaxY(),
                      barGroups: _buildBarGroups(),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 50,
                            getTitlesWidget: (v, _) => Text(
                              _formatAmount(v),
                              style: const TextStyle(
                                  fontSize: 10,
                                  color: ReportColors.textHint),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final i = v.toInt();
                              if (i >= 0 && i < _chartData.length) {
                                return Padding(
                                  padding:
                                  const EdgeInsets.only(top: 6),
                                  child: Text(
                                    _chartData[i]['label'] ?? '',
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color: ReportColors.textHint),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: _getMaxY() / 4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ─── Legend ────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLegend('Income', ReportColors.success),
                    const SizedBox(width: 24),
                    _buildLegend('Expense', ReportColors.error),
                  ],
                ),
                const SizedBox(height: 24),

                // ─── Expense Breakdown ─────────────────────────
                if (_report['breakdown'] != null) ...[
                  const Text(
                    'Expense Breakdown',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: ReportColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...(_report['breakdown'] as List).map((item) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: ReportColors.cardGradient,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: ReportColors.textHint.withOpacity(0.08),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item['category'] ?? '',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: ReportColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            AppHelpers.formatCurrency(item['amount']),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: ReportColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Toggle button (animated pill) ─────────────────────────────
  Widget _buildToggle(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
              colors: [ReportColors.primary, ReportColors.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
                : const LinearGradient(
              colors: [Colors.transparent, Colors.transparent],
            ),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : ReportColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Summary card (glass‑morphic with spring scale) ──────────
  Widget _buildSummaryCard(String title, dynamic amount, Color color) {
    return Expanded(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.9, end: 1.0),
        duration: const Duration(milliseconds: 400),
        curve: Curves.elasticOut,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: ReportColors.cardGradient,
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
                  Text(title,
                      style: const TextStyle(
                          fontSize: 12, color: ReportColors.textSecondary)),
                  const SizedBox(height: 6),
                  Text(
                    AppHelpers.formatCurrency(amount),
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800, color: color),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Chart helpers ──────────────────────────────────────────────
  List<BarChartGroupData> _buildBarGroups() {
    return _chartData.asMap().entries.map((e) {
      final income = (e.value['income'] ?? 0).toDouble();
      final expense = (e.value['expense'] ?? 0).toDouble();
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: income,
            color: ReportColors.success,
            width: 12,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
          BarChartRodData(
            toY: expense,
            color: ReportColors.error,
            width: 12,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    }).toList();
  }

  double _getMaxY() {
    double max = 100;
    for (final d in _chartData) {
      final income = (d['income'] ?? 0).toDouble();
      final expense = (d['expense'] ?? 0).toDouble();
      if (income > max) max = income;
      if (expense > max) max = expense;
    }
    return max * 1.2;
  }

  String _formatAmount(double v) {
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }

  Widget _buildLegend(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: ReportColors.textSecondary,
          ),
        ),
      ],
    );
  }
}













