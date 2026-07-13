import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class RevenueReportScreen extends StatefulWidget {
  const RevenueReportScreen({super.key});

  @override
  State<RevenueReportScreen> createState() => _RevenueReportScreenState();
}

class _RevenueReportScreenState extends State<RevenueReportScreen> {
  bool _isLoading = true;
  String _period = 'monthly';
  Map<String, dynamic> _summary = {};
  List<dynamic> _chartData = [];

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {

    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/billing/overview',
          params: {'period': _period});
      setState(() {
        final data = response['data'] ?? {};

        _summary = _period == 'monthly'
            ? (data['monthly'] ?? {})
            : (data['yearly'] ?? {});

        _chartData = [];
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Revenue Report'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadReport,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Period toggle
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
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
                    // Summary
                    Row(
                      children: [
                        _buildSummary(
                          'This Month Transactions',
                          _summary['this_month_transactions'] ?? 0,
                          AppColors.info,
                        ),

                        _buildSummary(
                          'Collected',
                          _summary['total_collected'] ?? 0,
                          AppColors.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _buildSummary(
                          'Pending',
                          _summary['total_pending'] ?? 0,
                          AppColors.warning,
                        ),

                        _buildSummary(
                          'Overdue',
                          _summary['overdue'] ?? 0,
                          AppColors.error,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Chart
                    const Text('Collection Trend',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      height: 260,
                      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
                      ),
                      child: _chartData.isEmpty
                          ? const Center(
                              child: Text('No data available',
                                  style: TextStyle(color: AppColors.textHint)))
                          : LineChart(
                              LineChartData(
                                gridData: FlGridData(drawVerticalLine: false),
                                titlesData: FlTitlesData(
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 48,
                                      getTitlesWidget: (v, _) => Text(
                                        _fmtAmt(v),
                                        style: const TextStyle(
                                            fontSize: 10,
                                            color: AppColors.textHint),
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
                                                  color: AppColors.textHint),
                                            ),
                                          );
                                        }
                                        return const SizedBox.shrink();
                                      },
                                    ),
                                  ),
                                  topTitles: const AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false)),
                                ),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: _chartData
                                        .asMap()
                                        .entries
                                        .map((e) => FlSpot(
                                            e.key.toDouble(),
                                            (e.value['billed'] ?? 0)
                                                .toDouble()))
                                        .toList(),
                                    isCurved: true,
                                    color: AppColors.info,
                                    barWidth: 2,
                                    dotData: const FlDotData(show: false),
                                    dashArray: [6, 4],
                                  ),
                                  LineChartBarData(
                                    spots: _chartData
                                        .asMap()
                                        .entries
                                        .map((e) => FlSpot(
                                            e.key.toDouble(),
                                            (e.value['collected'] ?? 0)
                                                .toDouble()))
                                        .toList(),
                                    isCurved: true,
                                    color: AppColors.success,
                                    barWidth: 3,
                                    dotData: const FlDotData(show: false),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color:
                                          AppColors.success.withOpacity(0.1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),
                    // Legend
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildLegend('Billed', AppColors.info),
                        const SizedBox(width: 20),
                        _buildLegend('Collected', AppColors.success),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildToggle(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textSecondary,
                )),
          ),
        ),
      ),
    );
  }

  Widget _buildSummary(String label, dynamic amount, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(AppHelpers.formatCurrency(amount),
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(String label, Color color) {
    return Row(
      children: [
        Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }

  String _fmtAmt(double v) {
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}
