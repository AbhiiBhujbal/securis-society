import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class DashboardReportScreen extends StatefulWidget {
  const DashboardReportScreen({super.key});

  @override
  State<DashboardReportScreen> createState() => _DashboardReportScreenState();
}

class _DashboardReportScreenState extends State<DashboardReportScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _kpis = {};
  List<dynamic> _revenueData = [];
  List<dynamic> _complaintData = [];

  @override
  void initState() {
    super.initState();
    _loadReport();
  }
  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient.get('accounting/reports-dashboard'),   // index 0
        ApiClient.get('complaints/analytics'),           // index 1  ✅
      ]);

      setState(() {
        _kpis = results[0]['data'] ?? {};
        _revenueData = _kpis['revenue_trend'] ?? [];

        // ✅ Use analytics data for complaint trend
        final analytics = results[1]['data'] ?? {};
        final monthlyTrend = analytics['monthly_trend'] ?? [];

        // Convert to chart format {label, count}
        _complaintData = monthlyTrend.map((item) {
          return {
            'label': item['month'] ?? '',
            'count': (item['opened'] ?? 0).toDouble(),   // or 'resolved'
          };
        }).toList();
      });
    } catch (e) {
      AppHelpers.showError('Failed to load reports: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Future<void> _loadReport() async {
  //   setState(() => _isLoading = true);
  //   try {
  //     final results = await Future.wait([
  //       ApiClient.get('accounting/reports-dashboard'),
  //       ApiClient.get('committee/recent-complaints'),
  //     ]);
  //     setState(() {
  //       _kpis = results[0]['data'] ?? {};
  //       _revenueData = _kpis['revenue_trend'] ?? [];
  //       _complaintData = results[2]['data'] ?? [];
  //     });
  //   } catch (e) {
  //     AppHelpers.showError('Failed to load reports');
  //   } finally {
  //     setState(() => _isLoading = false);
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Reports Dashboard'),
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
                    // KPI cards
                    Row(
                      children: [
                        _buildKpiCard('Collection Rate',
                            '${_kpis['collection_rate'] ?? 0}%', AppColors.success),
                        const SizedBox(width: 10),
                        _buildKpiCard(
                          'Complaint Resolution',
                          '${_kpis['complaint_resolution'] ?? 0}%',
                          AppColors.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _buildKpiCard(
                          'Avg Resolution Time',
                          '${_kpis['average_resolution_time'] ?? '-'}',
                          AppColors.warning,
                        ),
                        const SizedBox(width: 10),
                        _buildKpiCard(
                          'Active Members',
                          '${_kpis['active_members'] ?? 0}',
                          AppColors.secondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Quick links
                    const Text('Detailed Reports',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 12),
                    _buildReportLink('Revenue Report', Icons.monetization_on,
                        AppColors.success, '/revenue-report'),
                    _buildReportLink('Complaint Analytics', Icons.analytics,
                        AppColors.info, '/complaint-report'),
                    _buildReportLink('Financial Report', Icons.bar_chart,
                        AppColors.warning, '/financial-report'),
                    const SizedBox(height: 24),
                    // Revenue trend
                    const Text('Revenue Trend',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      height: 220,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
                      ),
                      child: _revenueData.isEmpty
                          ? const Center(
                              child: Text('No data',
                                  style: TextStyle(color: AppColors.textHint)))
                          : LineChart(
                              LineChartData(
                                gridData: FlGridData(
                                  drawVerticalLine: false,
                                  horizontalInterval: _getMaxRevenue() / 4,
                                ),
                                titlesData: FlTitlesData(
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 44,
                                      getTitlesWidget: (v, _) => Text(
                                        _shortAmount(v),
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
                                        if (i >= 0 && i < _revenueData.length) {
                                          return Padding(
                                            padding: const EdgeInsets.only(top: 6),
                                            child: Text(
                                              _revenueData[i]['label'] ?? '',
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
                                      sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false)),
                                ),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: _revenueData
                                        .asMap()
                                        .entries
                                        .map((e) => FlSpot(
                                            e.key.toDouble(),
                                            (e.value['amount'] ?? 0)
                                                .toDouble()))
                                        .toList(),
                                    isCurved: true,
                                    color: AppColors.success,
                                    barWidth: 3,
                                    dotData: const FlDotData(show: false),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: AppColors.success.withOpacity(0.1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 24),
                    // Complaint trend
                    const Text('Complaint Trend',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      height: 220,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
                      ),
                      child: _complaintData.isEmpty
                          ? const Center(
                              child: Text('No data',
                                  style: TextStyle(color: AppColors.textHint)))
                          : BarChart(
                              BarChartData(
                                alignment: BarChartAlignment.spaceAround,
                                barGroups: _complaintData
                                    .asMap()
                                    .entries
                                    .map((e) => BarChartGroupData(
                                          x: e.key,
                                          barRods: [
                                            BarChartRodData(
                                              toY: (e.value['count'] ?? 0)
                                                  .toDouble(),
                                              color: AppColors.info,
                                              width: 16,
                                              borderRadius:
                                                  const BorderRadius.vertical(
                                                      top: Radius.circular(4)),
                                            ),
                                          ],
                                        ))
                                    .toList(),
                                titlesData: FlTitlesData(
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 32,
                                      getTitlesWidget: (v, _) => Text(
                                        v.toInt().toString(),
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
                                        if (i >= 0 &&
                                            i < _complaintData.length) {
                                          return Padding(
                                            padding:
                                                const EdgeInsets.only(top: 6),
                                            child: Text(
                                              _complaintData[i]['label'] ?? '',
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
                                      sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false)),
                                ),
                                borderData: FlBorderData(show: false),
                                gridData: const FlGridData(
                                    drawVerticalLine: false),
                              ),
                            ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildKpiCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildReportLink(
      String title, IconData icon, Color color, String route) {
    return GestureDetector(
      onTap: () => Get.toNamed(route),
      child: Container(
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
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Text(title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
            const Spacer(),
            const Icon(Icons.chevron_right,
                color: AppColors.textHint, size: 20),
          ],
        ),
      ),
    );
  }

  double _getMaxRevenue() {
    double max = 100;
    for (final d in _revenueData) {
      final v = (d['amount'] ?? 0).toDouble();
      if (v > max) max = v;
    }
    return max * 1.2;
  }

  String _shortAmount(double v) {
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}
