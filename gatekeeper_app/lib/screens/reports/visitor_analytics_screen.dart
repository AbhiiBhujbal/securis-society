import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class VisitorAnalyticsScreen extends StatefulWidget {
  const VisitorAnalyticsScreen({super.key});

  @override
  State<VisitorAnalyticsScreen> createState() => _VisitorAnalyticsScreenState();
}

class _VisitorAnalyticsScreenState extends State<VisitorAnalyticsScreen> {
  bool _isLoading = true;
  String _selectedRange = '7';
  Map<String, dynamic> _analytics = {};
  List<dynamic> _dailyData = [];
  List<dynamic> _typeBreakdown = [];

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('guard/visitor-analytics', params: {
        'days': _selectedRange,
      });
      if (response['success'] == true) {
        final data = response['data'] ?? {};
        setState(() {
          _analytics = data;
          _dailyData = data['daily_visitors'] ?? [];
          _typeBreakdown = data['type_breakdown'] ?? [];
        });
      }
    } catch (e) {
      AppHelpers.showError('Failed to load analytics');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Visitor Analytics', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : RefreshIndicator(
              onRefresh: _loadAnalytics,
              color: AppColors.accent,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Date range selector
                  Row(
                    children: [
                      _rangeChip('7 Days', '7'),
                      const SizedBox(width: 8),
                      _rangeChip('14 Days', '14'),
                      const SizedBox(width: 8),
                      _rangeChip('30 Days', '30'),
                      const SizedBox(width: 8),
                      _rangeChip('90 Days', '90'),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Stats row
                  Row(
                    children: [
                      _statCard('Avg/Day', '${_analytics['avg_per_day'] ?? 0}', AppColors.accent),
                      const SizedBox(width: 8),
                      _statCard('Busiest Day', _analytics['busiest_day'] ?? '-', AppColors.warning),
                      const SizedBox(width: 8),
                      _statCard('Peak Hour', _analytics['busiest_hour'] ?? '-', AppColors.info),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Daily visitors chart
                  const Text(
                    'Visitors Per Day',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 200,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                    ),
                    child: _dailyData.isEmpty
                        ? const Center(child: Text('No data available', style: TextStyle(color: AppColors.textHint)))
                        : _buildLineChart(),
                  ),
                  const SizedBox(height: 24),

                  // By type
                  const Text(
                    'Visitors by Type',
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
                    child: _typeBreakdown.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Text('No data available', style: TextStyle(color: AppColors.textHint)),
                            ),
                          )
                        : Column(
                            children: List.generate(_typeBreakdown.length, (i) {
                              final item = Map<String, dynamic>.from(_typeBreakdown[i]);
                              return _buildTypeBar(item);
                            }),
                          ),
                  ),
                  const SizedBox(height: 24),

                  // Total summary
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.accent.withOpacity(0.2)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text(
                              '${_analytics['total_visitors'] ?? 0}',
                              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.accent),
                            ),
                            const Text('Total Visitors', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                        Container(width: 1, height: 40, color: AppColors.divider),
                        Column(
                          children: [
                            Text(
                              '${_analytics['total_checked_in'] ?? 0}',
                              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.success),
                            ),
                            const Text('Checked In', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                        Container(width: 1, height: 40, color: AppColors.divider),
                        Column(
                          children: [
                            Text(
                              '${_analytics['total_rejected'] ?? 0}',
                              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.error),
                            ),
                            const Text('Rejected', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _rangeChip(String label, String value) {
    final isActive = _selectedRange == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _selectedRange = value);
          _loadAnalytics();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? AppColors.accent : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isActive ? AppColors.accent : AppColors.divider),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  // Simple line chart using CustomPaint
  Widget _buildLineChart() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _LineChartPainter(_dailyData),
        );
      },
    );
  }

  Widget _buildTypeBar(Map<String, dynamic> item) {
    final type = item['type'] ?? 'other';
    final count = (item['count'] ?? 0) as num;
    final total = _typeBreakdown.fold<num>(0, (sum, i) => sum + ((i['count'] ?? 0) as num));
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
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 70,
            child: Text(
              type[0].toUpperCase() + type.substring(1),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct.toDouble(),
                backgroundColor: AppColors.divider,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 40,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<dynamic> data;
  _LineChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final maxVal = data.fold<num>(1, (max, d) {
      final v = (d['count'] ?? 0) as num;
      return v > max ? v : max;
    });

    final paint = Paint()
      ..color = AppColors.accent
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.accent.withOpacity(0.3), AppColors.accent.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final dotPaint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.fill;

    final gridPaint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 0.5;

    // Grid lines
    for (int i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final path = Path();
    final fillPath = Path();
    final step = data.length > 1 ? size.width / (data.length - 1) : size.width;

    for (int i = 0; i < data.length; i++) {
      final x = i * step;
      final val = (data[i]['count'] ?? 0) as num;
      final y = size.height - (val / maxVal * size.height * 0.85) - (size.height * 0.05);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }

      // Draw dot
      canvas.drawCircle(Offset(x, y), 3, dotPaint);
    }

    // Fill
    fillPath.lineTo((data.length - 1) * step, size.height);
    fillPath.close();
    canvas.drawPath(fillPath, fillPaint);

    // Line
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
