import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';

// ========== Consistent color palette (sunset theme) ==========
class NewColors {
  static const Color primary = Color(0xFF2C3E7A);
  static const Color primaryDark = Color(0xFF1A235A);
  static const Color accent = Color(0xFFFF6B35);
  static const Color accent2 = Color(0xFF38B2AC);
  static const Color background = Color(0xFFF9FAFB);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1A202C);
  static const Color textSecondary = Color(0xFF4A5568);
  static const Color textHint = Color(0xFFA0AEC0);
  static const Color divider = Color(0xFFE2E8F0);
  static const Color error = Color(0xFFE53E3E);
  static const Color success = Color(0xFF38A169);
  static const Color info = Color(0xFF3182CE);
  static const Color warning = Color(0xFFD69E2E);
  static const Color shadow = Color(0x1A000000);
}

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

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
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
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: NewColors.accent))
          : RefreshIndicator(
        onRefresh: _loadAnalytics,
        color: NewColors.accent,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Range chips (modern)
            _buildRangeChips(),
            const SizedBox(height: 20),

            // Stats row (glass cards)
            _buildStatsRow(),
            const SizedBox(height: 24),

            // Chart title + chart container
            _buildSectionTitle('Visitors Per Day'),
            const SizedBox(height: 12),
            _buildChartContainer(),
            const SizedBox(height: 24),

            // Type breakdown
            _buildSectionTitle('Visitors by Type'),
            const SizedBox(height: 12),
            _buildTypeBreakdownContainer(),
            const SizedBox(height: 24),

            // Summary footer
            _buildSummaryFooter(),
          ],
        ),
      ),
    );
  }

  // ---------- APP BAR (gradient) ----------
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [NewColors.primary, NewColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      title: const Text(
        'Visitor Analytics',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
    );
  }

  // ---------- RANGE CHIPS (accent active) ----------
  Widget _buildRangeChips() {
    return Row(
      children: [
        _rangeChip('7 Days', '7'),
        const SizedBox(width: 8),
        _rangeChip('14 Days', '14'),
        const SizedBox(width: 8),
        _rangeChip('30 Days', '30'),
        const SizedBox(width: 8),
        _rangeChip('90 Days', '90'),
      ],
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
            color: isActive ? NewColors.accent : NewColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? NewColors.accent : NewColors.divider,
              width: 1.2,
            ),
            boxShadow: isActive
                ? [
              BoxShadow(
                color: NewColors.accent.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : NewColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- STATS ROW (glass cards) ----------
  Widget _buildStatsRow() {
    return Row(
      children: [
        _statCard('Avg/Day', '${_analytics['avg_per_day'] ?? 0}', NewColors.accent),
        const SizedBox(width: 8),
        _statCard('Busiest Day', _analytics['busiest_day'] ?? '-', NewColors.warning),
        const SizedBox(width: 8),
        _statCard('Peak Hour', _analytics['busiest_hour'] ?? '-', NewColors.info),
      ],
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              color: NewColors.shadow,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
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
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: NewColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ---------- SECTION TITLE ----------
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: NewColors.textPrimary,
      ),
    );
  }

  // ---------- CHART CONTAINER (glass) ----------
  Widget _buildChartContainer() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: _dailyData.isEmpty
          ? const Center(
        child: Text(
          'No data available',
          style: TextStyle(color: NewColors.textHint),
        ),
      )
          : _buildLineChart(),
    );
  }

  // ---------- LINE CHART (CustomPaint – updated colours) ----------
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

  // ---------- TYPE BREAKDOWN CONTAINER ----------
  Widget _buildTypeBreakdownContainer() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: _typeBreakdown.isEmpty
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'No data available',
            style: TextStyle(color: NewColors.textHint),
          ),
        ),
      )
          : Column(
        children: _typeBreakdown.map((item) {
          return _buildTypeBar(Map<String, dynamic>.from(item));
        }).toList(),
      ),
    );
  }

  Widget _buildTypeBar(Map<String, dynamic> item) {
    final type = item['type'] ?? 'other';
    final count = (item['count'] ?? 0) as num;
    final total = _typeBreakdown.fold<num>(0, (sum, i) => sum + ((i['count'] ?? 0) as num));
    final pct = total > 0 ? count / total : 0.0;

    final colors = {
      'guest': NewColors.accent,
      'delivery': NewColors.warning,
      'staff': NewColors.info,
      'vendor': NewColors.accent2,
      'cab': NewColors.success,
    };
    final color = colors[type] ?? NewColors.textSecondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 70,
            child: Text(
              type[0].toUpperCase() + type.substring(1),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: NewColors.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pct.toDouble(),
                backgroundColor: NewColors.divider,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 40,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: NewColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- SUMMARY FOOTER (glass) ----------
  Widget _buildSummaryFooter() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: NewColors.accent.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: NewColors.accent.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            children: [
              Text(
                '${_analytics['total_visitors'] ?? 0}',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: NewColors.accent,
                ),
              ),
              const Text(
                'Total Visitors',
                style: TextStyle(fontSize: 12, color: NewColors.textSecondary),
              ),
            ],
          ),
          Container(width: 1, height: 40, color: NewColors.divider),
          Column(
            children: [
              Text(
                '${_analytics['total_checked_in'] ?? 0}',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: NewColors.success,
                ),
              ),
              const Text(
                'Checked In',
                style: TextStyle(fontSize: 12, color: NewColors.textSecondary),
              ),
            ],
          ),
          Container(width: 1, height: 40, color: NewColors.divider),
          Column(
            children: [
              Text(
                '${_analytics['total_rejected'] ?? 0}',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: NewColors.error,
                ),
              ),
              const Text(
                'Rejected',
                style: TextStyle(fontSize: 12, color: NewColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ================= LINE CHART PAINTER (updated colours) =================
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

    // Line stroke
    final paint = Paint()
      ..color = NewColors.accent
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Gradient fill
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [NewColors.accent.withOpacity(0.3), NewColors.accent.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    // Dot
    final dotPaint = Paint()
      ..color = NewColors.accent
      ..style = PaintingStyle.fill;

    // Grid lines (subtle)
    final gridPaint = Paint()
      ..color = NewColors.divider.withOpacity(0.6)
      ..strokeWidth = 0.5;

    // Draw horizontal grid lines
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
      canvas.drawCircle(Offset(x, y), 3.5, dotPaint);
    }

    // Fill under the curve
    fillPath.lineTo((data.length - 1) * step, size.height);
    fillPath.close();
    canvas.drawPath(fillPath, fillPaint);

    // Draw the line
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}











