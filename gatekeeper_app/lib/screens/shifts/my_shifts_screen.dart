import 'package:flutter/material.dart';
import 'package:get/get.dart';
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

class MyShiftsScreen extends StatefulWidget {
  const MyShiftsScreen({super.key});

  @override
  State<MyShiftsScreen> createState() => _MyShiftsScreenState();
}

class _MyShiftsScreenState extends State<MyShiftsScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _currentShift;
  List<dynamic> _upcomingShifts = [];
  bool _isClocking = false;

  @override
  void initState() {
    super.initState();
    _loadShifts();
  }

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
  Future<void> _loadShifts() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient.get('guard/current-shift'),
        ApiClient.get('guard/upcoming-shifts'),
      ]);
      setState(() {
        if (results[0]['success'] == true) _currentShift = results[0]['data'];
        if (results[1]['success'] == true) _upcomingShifts = results[1]['data'] ?? [];
      });
    } catch (e) {
      AppHelpers.showError('Failed to load shifts');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _clockAction(String action) async {
    setState(() => _isClocking = true);
    try {
      final response = await ApiClient.post('guard/$action', body: {
        'shift_id': _currentShift?['id'],
      });
      if (response['success'] == true) {
        AppHelpers.showSuccess('${action == 'clock-in' ? 'Clocked in' : 'Clocked out'} successfully');
        _loadShifts();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed');
      }
    } catch (e) {
      AppHelpers.showError('Action failed');
    } finally {
      setState(() => _isClocking = false);
    }
  }

  Color _shiftColor(String type) {
    switch (type.toLowerCase()) {
      case 'morning':
        return NewColors.warning;
      case 'afternoon':
        return NewColors.accent;
      case 'night':
        return NewColors.accent2;
      default:
        return NewColors.primary;
    }
  }

  IconData _shiftIcon(String type) {
    switch (type.toLowerCase()) {
      case 'morning':
        return Icons.wb_sunny;
      case 'afternoon':
        return Icons.wb_cloudy;
      case 'night':
        return Icons.nightlight_round;
      default:
        return Icons.schedule;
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
        onRefresh: _loadShifts,
        color: NewColors.accent,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Current shift
            if (_currentShift != null) ...[
              _buildSectionTitle('Current Shift'),
              const SizedBox(height: 12),
              _buildCurrentShiftCard(),
              const SizedBox(height: 28),
            ],

            // Upcoming shifts
            _buildSectionTitle('Upcoming Shifts'),
            const SizedBox(height: 12),

            if (_upcomingShifts.isEmpty)
              _buildEmptyState()
            else
              ..._upcomingShifts.map((shift) {
                return _buildShiftCard(Map<String, dynamic>.from(shift));
              }).toList(),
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
        'My Shifts',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
      actions: [
        TextButton(
          onPressed: () => Get.toNamed('/handover'),
          child: Text(
            'Handover',
            style: TextStyle(
              color: NewColors.accent,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ],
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

  // ---------- EMPTY STATE ----------
  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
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
      child: Center(
        child: Column(
          children: [
            Icon(Icons.event_busy, size: 40, color: NewColors.textHint),
            const SizedBox(height: 8),
            Text(
              'No upcoming shifts',
              style: TextStyle(color: NewColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- CURRENT SHIFT CARD (glass + subtle gradient) ----------
  Widget _buildCurrentShiftCard() {
    final shift = _currentShift!;
    final type = shift['shift_type'] ?? 'morning';
    final start = shift['start_time'] ?? '';
    final end = shift['end_time'] ?? '';
    final clockedIn = shift['clocked_in'] == true;
    final color = _shiftColor(type);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.15), color.withOpacity(0.05), Colors.white.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_shiftIcon(type), color: color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${type[0].toUpperCase()}${type.substring(1)} Shift',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppHelpers.formatTime(start)} - ${AppHelpers.formatTime(end)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: NewColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: clockedIn
                      ? NewColors.success.withOpacity(0.12)
                      : NewColors.warning.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  clockedIn ? 'ACTIVE' : 'NOT STARTED',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: clockedIn ? NewColors.success : NewColors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isClocking ? null : () => _clockAction(clockedIn ? 'clock-out' : 'clock-in'),
              icon: _isClocking
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Icon(clockedIn ? Icons.logout : Icons.login),
              label: Text(
                clockedIn ? 'Clock Out' : 'Clock In',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: clockedIn ? NewColors.warning : NewColors.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
                shadowColor: (clockedIn ? NewColors.warning : NewColors.success).withOpacity(0.3),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- UPCOMING SHIFT CARD (glass) ----------
  Widget _buildShiftCard(Map<String, dynamic> shift) {
    final type = shift['shift_type'] ?? 'morning';
    final date = shift['date'] ?? '';
    final start = shift['start_time'] ?? '';
    final end = shift['end_time'] ?? '';
    final status = shift['status'] ?? 'scheduled';
    final color = _shiftColor(type);

    // Status color mapping
    Color statusColor;
    Color statusBgColor;
    switch (status) {
      case 'completed':
        statusColor = NewColors.success;
        statusBgColor = NewColors.success.withOpacity(0.12);
        break;
      case 'cancelled':
        statusColor = NewColors.error;
        statusBgColor = NewColors.error.withOpacity(0.12);
        break;
      default: // scheduled
        statusColor = NewColors.warning;
        statusBgColor = NewColors.warning.withOpacity(0.12);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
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
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_shiftIcon(type), color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${type[0].toUpperCase()}${type.substring(1)} Shift',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: NewColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${AppHelpers.formatDate(date)}  |  ${AppHelpers.formatTime(start)} - ${AppHelpers.formatTime(end)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: NewColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: statusBgColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}








