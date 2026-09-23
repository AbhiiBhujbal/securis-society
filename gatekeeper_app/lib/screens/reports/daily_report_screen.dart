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

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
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
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: NewColors.accent))
          : RefreshIndicator(
        onRefresh: _loadReport,
        color: NewColors.accent,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Date header (modern wave‑like)
            _buildDateHeader(),
            const SizedBox(height: 20),

            // Summary cards (2x2 grid with glass effect)
            _buildSummaryGrid(),
            const SizedBox(height: 24),

            // Visitor breakdown
            _buildSectionTitle('Visitor Breakdown by Type'),
            const SizedBox(height: 12),
            _buildBreakdownContainer(),

            const SizedBox(height: 24),

            // Peak hours
            _buildSectionTitle('Peak Hours'),
            const SizedBox(height: 12),
            _buildPeakHoursContainer(),

            const SizedBox(height: 24),

            // Share button (modern)
            _buildShareButton(),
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
        'Daily Report',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
      actions: [
        IconButton(
          icon: const Icon(Icons.share, color: Colors.white),
          onPressed: () {
            AppHelpers.showInfo('Generating shareable report...');
          },
        ),
      ],
    );
  }

  // ---------- DATE HEADER (gradient card) ----------
  Widget _buildDateHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [NewColors.primary, NewColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: NewColors.primary.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_today, color: Colors.white.withOpacity(0.8), size: 20),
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
    );
  }

  // ---------- SUMMARY CARDS (2x2 grid with glass effect) ----------
  Widget _buildSummaryGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.2,
      children: [
        _buildGlassSummaryCard('Total Visitors', '${_report['total_visitors'] ?? 0}', Icons.people, NewColors.accent),
        _buildGlassSummaryCard('Staff Present', '${_report['staff_present'] ?? 0}', Icons.badge, NewColors.info),
        _buildGlassSummaryCard('Packages', '${_report['packages_received'] ?? 0}', Icons.inventory_2, NewColors.warning),
        _buildGlassSummaryCard('Incidents', '${_report['incidents'] ?? 0}', Icons.report_problem, NewColors.error),
      ],
    );
  }

  Widget _buildGlassSummaryCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: NewColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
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

  // ---------- BREAKDOWN CONTAINER ----------
  Widget _buildBreakdownContainer() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: NewColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: _visitorBreakdown.isEmpty
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'No visitor data',
            style: TextStyle(color: NewColors.textHint),
          ),
        ),
      )
          : Column(
        children: _visitorBreakdown.map((item) {
          return _buildBreakdownBar(Map<String, dynamic>.from(item));
        }).toList(),
      ),
    );
  }

  Widget _buildBreakdownBar(Map<String, dynamic> item) {
    final type = item['type'] ?? 'other';
    final count = (item['count'] ?? 0) as num;
    final total = (_report['total_visitors'] ?? 1) as num;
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
                style: const TextStyle(fontSize: 12, color: NewColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct.toDouble(),
              backgroundColor: NewColors.divider,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- PEAK HOURS CONTAINER ----------
  Widget _buildPeakHoursContainer() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: NewColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: _peakHours.isEmpty
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'No peak hour data',
            style: TextStyle(color: NewColors.textHint),
          ),
        ),
      )
          : Column(
        children: _peakHours.map((hour) {
          return _buildHourBar(Map<String, dynamic>.from(hour));
        }).toList(),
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
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: NewColors.textSecondary),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct.toDouble(),
                backgroundColor: NewColors.divider,
                valueColor: const AlwaysStoppedAnimation<Color>(NewColors.accent),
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

  // ---------- SHARE BUTTON (modern) ----------
  Widget _buildShareButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: () {
          AppHelpers.showInfo('Report sharing coming soon');
        },
        icon: Icon(Icons.share, color: NewColors.accent),
        label: Text(
          'Share Report',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: NewColors.accent,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: NewColors.accent, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}












