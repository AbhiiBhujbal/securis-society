import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class DailyReportScreen extends StatefulWidget {
  const DailyReportScreen({super.key});

  @override
  State<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends State<DailyReportScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _report = {};
  List<dynamic> _visitorBreakdown = [];
  List<dynamic> _peakHours = [];

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('guard/daily-report', params: {
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      });
      if (response['success'] == true) {
        final data = response['data'] ?? {};
        setState(() {
          _report = data;
          _visitorBreakdown = data['visitor_breakdown'] ?? [];
          _peakHours = data['peak_hours'] ?? [];
        });
      }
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
        title: const Text('Daily Report', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              AppHelpers.showInfo('Generating shareable report...');
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : RefreshIndicator(
              onRefresh: _loadReport,
              color: AppColors.accent,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Date header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: AppColors.headerGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: AppColors.accent, size: 20),
                        const SizedBox(width: 10),
                        Text(
                          DateFormat('EEEE, dd MMMM yyyy').format(DateTime.now()),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Summary cards
                  Row(
                    children: [
                      _summaryCard('Total\nVisitors', '${_report['total_visitors'] ?? 0}', Icons.people, AppColors.accent),
                      const SizedBox(width: 10),
                      _summaryCard('Staff\nPresent', '${_report['staff_present'] ?? 0}', Icons.badge, AppColors.info),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _summaryCard('Packages\nReceived', '${_report['packages_received'] ?? 0}', Icons.inventory_2, AppColors.warning),
                      const SizedBox(width: 10),
                      _summaryCard('Incidents', '${_report['incidents'] ?? 0}', Icons.report_problem, AppColors.error),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Visitor breakdown
                  const Text(
                    'Visitor Breakdown by Type',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                    ),
                    child: _visitorBreakdown.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Text('No visitor data', style: TextStyle(color: AppColors.textHint)),
                            ),
                          )
                        : Column(
                            children: List.generate(_visitorBreakdown.length, (i) {
                              final item = Map<String, dynamic>.from(_visitorBreakdown[i]);
                              return _buildBreakdownBar(item);
                            }),
                          ),
                  ),
                  const SizedBox(height: 24),

                  // Peak hours
                  const Text(
                    'Peak Hours',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                    ),
                    child: _peakHours.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Text('No peak hour data', style: TextStyle(color: AppColors.textHint)),
                            ),
                          )
                        : Column(
                            children: List.generate(_peakHours.length, (i) {
                              final hour = Map<String, dynamic>.from(_peakHours[i]);
                              return _buildHourBar(hour);
                            }),
                          ),
                  ),
                  const SizedBox(height: 24),

                  // Share button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        AppHelpers.showInfo('Report sharing coming soon');
                      },
                      icon: const Icon(Icons.share),
                      label: const Text('Share Report', style: TextStyle(fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.accent,
                        side: const BorderSide(color: AppColors.accent),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _summaryCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color),
                  ),
                  Text(
                    label,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownBar(Map<String, dynamic> item) {
    final type = item['type'] ?? 'other';
    final count = (item['count'] ?? 0) as num;
    final total = (_report['total_visitors'] ?? 1) as num;
    final pct = total > 0 ? count / total : 0.0;

    final colors = {
      'guest': AppColors.accent,
      'delivery': AppColors.warning,
      'staff': AppColors.info,
      'vendor': AppColors.secondary,
      'cab': AppColors.success,
    };
    final color = colors[type] ?? AppColors.textSecondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                type[0].toUpperCase() + type.substring(1),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              Text(
                '$count (${(pct * 100).round()}%)',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct.toDouble(),
              backgroundColor: AppColors.divider,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHourBar(Map<String, dynamic> hour) {
    final label = hour['hour'] ?? '';
    final count = (hour['count'] ?? 0) as num;
    final maxCount = _peakHours.fold<num>(0, (max, h) {
      final c = (h['count'] ?? 0) as num;
      return c > max ? c : max;
    });
    final pct = maxCount > 0 ? count / maxCount : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct.toDouble(),
                backgroundColor: AppColors.divider,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                minHeight: 20,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 30,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
