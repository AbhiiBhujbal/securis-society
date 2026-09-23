import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class ComplaintReportScreen extends StatefulWidget {
  const ComplaintReportScreen({super.key});

  @override
  State<ComplaintReportScreen> createState() => _ComplaintReportScreenState();
}

class _ComplaintReportScreenState extends State<ComplaintReportScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _summary = {};
  List<dynamic> _byCategory = [];
  List<dynamic> _byMonth = [];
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
      final response = await ApiClient.get('complaints/analytics');
      setState(() {
        _summary = response['data']?['summary'] ?? {};
        _byCategory = response['data']?['by_category'] ?? [];
        _byMonth = response['data']?['by_month'] ?? [];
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
        title: const Text('Complaint Analytics'),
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
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadReport,
        color: AppColors.primary,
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
                // ─── Summary Stats (Row 1) ──────────────────
                Row(
                  children: [
                    _buildStat('Total', '${_summary['total'] ?? 0}',
                        AppColors.info, 0),
                    const SizedBox(width: 8),
                    _buildStat('Open', '${_summary['open'] ?? 0}',
                        AppColors.warning, 1),
                    const SizedBox(width: 8),
                    _buildStat('Resolved',
                        '${_summary['resolved'] ?? 0}', AppColors.success, 2),
                  ],
                ),
                const SizedBox(height: 10),
                // ─── Summary Stats (Row 2) ──────────────────
                Row(
                  children: [
                    _buildStat('Avg Resolution',
                        '${_summary['avg_hours'] ?? 0}h', AppColors.secondary, 3),
                    const SizedBox(width: 8),
                    _buildStat('SLA Met',
                        '${_summary['sla_met_pct'] ?? 0}%', AppColors.accent, 4),
                    const SizedBox(width: 8),
                    _buildStat('Overdue',
                        '${_summary['overdue'] ?? 0}', AppColors.error, 5),
                  ],
                ),
                const SizedBox(height: 24),

                // ─── By Category (Pie Chart) ──────────────
                const Text(
                  'By Category',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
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
                  child: _byCategory.isEmpty
                      ? const SizedBox(
                    height: 120,
                    child: Center(
                        child: Text('No data',
                            style: TextStyle(
                                color: AppColors.textHint))),
                  )
                      : Column(
                    children: [
                      SizedBox(
                        height: 180,
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 40,
                            sections: _buildPieSections(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: _byCategory
                            .asMap()
                            .entries
                            .map((e) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: _pieColors[
                                  e.key % _pieColors.length],
                                  borderRadius:
                                  BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${e.value['category'] ?? ''} (${e.value['count'] ?? 0})',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary),
                              ),
                            ],
                          );
                        })
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ─── Monthly Trend (Bar Chart) ──────────────
                const Text(
                  'Monthly Trend',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  height: 230,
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
                  child: _byMonth.isEmpty
                      ? const Center(
                      child: Text('No data',
                          style: TextStyle(color: AppColors.textHint)))
                      : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      barGroups: _byMonth
                          .asMap()
                          .entries
                          .map((e) => BarChartGroupData(
                        x: e.key,
                        barRods: [
                          BarChartRodData(
                            toY: (e.value['opened'] ?? 0)
                                .toDouble(),
                            color: AppColors.warning,
                            width: 10,
                            borderRadius:
                            const BorderRadius.vertical(
                                top: Radius.circular(3)),
                          ),
                          BarChartRodData(
                            toY: (e.value['resolved'] ?? 0)
                                .toDouble(),
                            color: AppColors.success,
                            width: 10,
                            borderRadius:
                            const BorderRadius.vertical(
                                top: Radius.circular(3)),
                          ),
                        ],
                      ))
                          .toList(),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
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
                              if (i >= 0 && i < _byMonth.length) {
                                return Padding(
                                  padding:
                                  const EdgeInsets.only(top: 6),
                                  child: Text(
                                    _byMonth[i]['label'] ?? '',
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
                      gridData: const FlGridData(
                          drawVerticalLine: false),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLegend('Opened', AppColors.warning),
                    const SizedBox(width: 20),
                    _buildLegend('Resolved', AppColors.success),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  final _pieColors = [
    AppColors.info,
    AppColors.warning,
    AppColors.error,
    AppColors.success,
    AppColors.secondary,
    AppColors.accent,
  ];

  List<PieChartSectionData> _buildPieSections() {
    final total = _byCategory.fold<double>(
        0, (sum, c) => sum + ((c['count'] ?? 0) as num).toDouble());
    if (total == 0) return [];
    return _byCategory.asMap().entries.map((e) {
      final count = (e.value['count'] ?? 0).toDouble();
      final pct = (count / total * 100);
      return PieChartSectionData(
        value: count,
        color: _pieColors[e.key % _pieColors.length],
        radius: 50,
        title: '${pct.toStringAsFixed(0)}%',
        titleStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget _buildStat(String label, String value, Color color, int index) {
    return Expanded(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.8, end: 1.0),
        duration: const Duration(milliseconds: 400),
        curve: Curves.elasticOut,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border(
                  left: BorderSide(color: color, width: 3),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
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
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}





