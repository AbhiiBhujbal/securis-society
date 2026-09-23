import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';

// ─── Colour palette ──────────────────────────────────────────────
class ReportColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color tertiary = Color(0xFFF27121);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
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

  // ─── Fade‑in flag ──────────────────────────────────────────────
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadReport();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  // ─── Functionality (unchanged) ──────────────────────────────────
  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient.get('accounting/reports-dashboard'),
        ApiClient.get('complaints/analytics'),
      ]);

      setState(() {
        _kpis = results[0]['data'] ?? {};
        _revenueData = _kpis['revenue_trend'] ?? [];

        final analytics = results[1]['data'] ?? {};
        final monthlyTrend = analytics['monthly_trend'] ?? [];
        _complaintData = monthlyTrend.map((item) {
          return {
            'label': item['month'] ?? '',
            'count': (item['opened'] ?? 0).toDouble(),
          };
        }).toList();
      });
    } catch (e) {
      AppHelpers.showError('Failed to load reports: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReportColors.background,
      appBar: AppBar(
        title: const Text('Reports Dashboard'),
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
                // ─── KPI Cards ──────────────────────────────────
                Row(
                  children: [
                    _buildKpiCard('Collection Rate',
                        '${_kpis['collection_rate'] ?? 0}%', ReportColors.success),
                    const SizedBox(width: 10),
                    _buildKpiCard(
                      'Complaint Resolution',
                      '${_kpis['complaint_resolution'] ?? 0}%',
                      ReportColors.info,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildKpiCard(
                      'Avg Resolution Time',
                      '${_kpis['average_resolution_time'] ?? '-'}',
                      ReportColors.warning,
                    ),
                    const SizedBox(width: 10),
                    _buildKpiCard(
                      'Active Members',
                      '${_kpis['active_members'] ?? 0}',
                      ReportColors.secondary,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ─── Detailed Reports Links ──────────────────────
                const Text(
                  'Detailed Reports',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ReportColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _buildReportLink('Revenue Report', Icons.monetization_on,
                    ReportColors.success, '/revenue-report'),
                _buildReportLink('Complaint Analytics', Icons.analytics,
                    ReportColors.info, '/complaint-report'),
                _buildReportLink('Financial Report', Icons.bar_chart,
                    ReportColors.warning, '/financial-report'),
                const SizedBox(height: 24),

                // ─── Revenue Trend Chart ─────────────────────────
                const Text(
                  'Revenue Trend',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ReportColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  height: 220,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: ReportColors.cardGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: ReportColors.textHint.withOpacity(0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: _revenueData.isEmpty
                      ? const Center(
                      child: Text('No data',
                          style: TextStyle(
                              color: ReportColors.textHint)))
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
                                  color: ReportColors.textHint),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final i = v.toInt();
                              if (i >= 0 &&
                                  i < _revenueData.length) {
                                return Padding(
                                  padding:
                                  const EdgeInsets.only(top: 6),
                                  child: Text(
                                    _revenueData[i]['label'] ?? '',
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color:
                                        ReportColors.textHint),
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
                          spots: _revenueData
                              .asMap()
                              .entries
                              .map((e) => FlSpot(
                              e.key.toDouble(),
                              (e.value['amount'] ?? 0)
                                  .toDouble()))
                              .toList(),
                          isCurved: true,
                          color: ReportColors.success,
                          barWidth: 3,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: ReportColors.success
                                .withOpacity(0.1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ─── Complaint Trend Chart ───────────────────────
                const Text(
                  'Complaint Trend',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ReportColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  height: 220,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: ReportColors.cardGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: ReportColors.textHint.withOpacity(0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: _complaintData.isEmpty
                      ? const Center(
                      child: Text('No data',
                          style: TextStyle(
                              color: ReportColors.textHint)))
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
                            color: ReportColors.info,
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
                                  color: ReportColors.textHint),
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
                                        color:
                                        ReportColors.textHint),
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
      ),
    );
  }

  // ─── UI Helpers ──────────────────────────────────────────────────

  Widget _buildKpiCard(String label, String value, Color color) {
    return Expanded(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.9, end: 1.0),
        duration: const Duration(milliseconds: 400),
        curve: Curves.elasticOut,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.all(14),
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
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ReportColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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
          gradient: ReportColors.cardGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: ReportColors.textHint.withOpacity(0.1),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: ReportColors.textPrimary,
              ),
            ),
            const Spacer(),
            Icon(Icons.chevron_right,
                color: ReportColors.textHint, size: 20),
          ],
        ),
      ),
    );
  }

  // ─── Chart helpers ──────────────────────────────────────────────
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






