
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
  static const Color surfaceTinted = Color(0xFFF1F3F5);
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

class StaffAttendanceScreen extends StatefulWidget {
  const StaffAttendanceScreen({super.key});

  @override
  State<StaffAttendanceScreen> createState() => _StaffAttendanceScreenState();
}

class _StaffAttendanceScreenState extends State<StaffAttendanceScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = true;
  List<dynamic> _attendance = [];
  int _present = 0;
  int _absent = 0;
  int _late = 0;

  @override
  void initState() {
    super.initState();
    _loadAttendance();
  }

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
  Future<void> _loadAttendance() async {
    setState(() => _isLoading = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final response = await ApiClient.get('guard/staff-attendance', params: {'date': dateStr});
      if (response['success'] == true) {
        final list = response['data'] ?? [];
        setState(() {
          _attendance = list;
          _present = list.where((a) => a['status'] == 'present').length;
          _absent = list.where((a) => a['status'] == 'absent').length;
          _late = list.where((a) => a['status'] == 'late').length;
        });
      }
    } catch (e) {
      AppHelpers.showError('Failed to load attendance');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: NewColors.accent),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadAttendance();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Date picker + stats (glass)
          _buildDateAndStats(),
          // Table header
          _buildTableHeader(),
          // List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: NewColors.accent))
                : _attendance.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
              onRefresh: _loadAttendance,
              color: NewColors.accent,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _attendance.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: NewColors.divider),
                itemBuilder: (context, i) {
                  final a = Map<String, dynamic>.from(_attendance[i]);
                  return _buildRow(a);
                },
              ),
            ),
          ),
        ],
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
        'Staff Attendance',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
    );
  }

  // ---------- DATE PICKER + STATS (glass) ----------
  Widget _buildDateAndStats() {
    return Container(
      color: NewColors.surface,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.8),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: NewColors.divider),
                boxShadow: [
                  BoxShadow(
                    color: NewColors.shadow,
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today, size: 18, color: NewColors.accent),
                  const SizedBox(width: 10),
                  Text(
                    DateFormat('EEEE, dd MMM yyyy').format(_selectedDate),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: NewColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_drop_down, color: NewColors.textHint),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Stats badges (glass)
          Row(
            children: [
              _statBadge('Present', '$_present', NewColors.success),
              const SizedBox(width: 8),
              _statBadge('Absent', '$_absent', NewColors.error),
              const SizedBox(width: 8),
              _statBadge('Late', '$_late', NewColors.warning),
              const SizedBox(width: 8),
              _statBadge('Total', '${_attendance.length}', NewColors.primary),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBadge(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.15)),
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
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- TABLE HEADER (refined) ----------
  Widget _buildTableHeader() {
    return Container(
      color: NewColors.surfaceTinted,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: const Row(
        children: [
          Expanded(flex: 3, child: Text('Name', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: NewColors.textSecondary))),
          Expanded(flex: 2, child: Text('Type', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: NewColors.textSecondary))),
          Expanded(flex: 2, child: Text('In', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: NewColors.textSecondary))),
          Expanded(flex: 2, child: Text('Out', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: NewColors.textSecondary))),
          Expanded(flex: 2, child: Text('Status', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: NewColors.textSecondary))),
        ],
      ),
    );
  }

  // ---------- EMPTY STATE ----------
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.fact_check_outlined, size: 56, color: NewColors.textHint),
          const SizedBox(height: 12),
          Text(
            'No attendance data',
            style: TextStyle(fontSize: 15, color: NewColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------- ROW (refined) ----------
  Widget _buildRow(Map<String, dynamic> a) {
    final name = a['staff_name'] ?? a['name'] ?? 'Unknown';
    final type = a['staff_type'] ?? '';
    final checkIn = a['check_in_time'] ?? a['check_in'] ?? '-';
    final checkOut = a['check_out_time'] ?? a['check_out'] ?? '-';
    final status = a['status'] ?? 'absent';

    // Status color mapping
    Color statusColor;
    Color statusBgColor;
    switch (status) {
      case 'present':
        statusColor = NewColors.success;
        statusBgColor = NewColors.success.withOpacity(0.12);
        break;
      case 'late':
        statusColor = NewColors.warning;
        statusBgColor = NewColors.warning.withOpacity(0.12);
        break;
      case 'absent':
        statusColor = NewColors.error;
        statusBgColor = NewColors.error.withOpacity(0.12);
        break;
      default:
        statusColor = NewColors.textSecondary;
        statusBgColor = NewColors.textSecondary.withOpacity(0.1);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: NewColors.textPrimary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              type.isNotEmpty ? type[0].toUpperCase() + type.substring(1) : '-',
              style: const TextStyle(
                fontSize: 12,
                color: NewColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              checkIn != '-' ? AppHelpers.formatTime(checkIn) : '-',
              style: const TextStyle(
                fontSize: 12,
                color: NewColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              checkOut != '-' ? AppHelpers.formatTime(checkOut) : '-',
              style: const TextStyle(
                fontSize: 12,
                color: NewColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: statusBgColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                status.toUpperCase(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}







