import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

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
        return AppColors.warning;
      case 'afternoon':
        return AppColors.accent;
      case 'night':
        return AppColors.secondary;
      default:
        return AppColors.primary;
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Shifts', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: () => Get.toNamed('/handover'),
            child: const Text('Handover', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : RefreshIndicator(
              onRefresh: _loadShifts,
              color: AppColors.accent,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Current shift
                  if (_currentShift != null) ...[
                    const Text(
                      'Current Shift',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    _buildCurrentShiftCard(),
                    const SizedBox(height: 28),
                  ],

                  // Upcoming shifts
                  const Text(
                    'Upcoming Shifts',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),

                  if (_upcomingShifts.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.event_busy, size: 40, color: AppColors.textHint),
                            const SizedBox(height: 8),
                            Text('No upcoming shifts', style: TextStyle(color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    )
                  else
                    ...List.generate(_upcomingShifts.length, (i) {
                      final shift = Map<String, dynamic>.from(_upcomingShifts[i]);
                      return _buildShiftCard(shift);
                    }),
                ],
              ),
            ),
    );
  }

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
          colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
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
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppHelpers.formatTime(start)} - ${AppHelpers.formatTime(end)}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: clockedIn ? AppColors.success.withOpacity(0.1) : AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  clockedIn ? 'ACTIVE' : 'NOT STARTED',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: clockedIn ? AppColors.success : AppColors.warning,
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
                backgroundColor: clockedIn ? AppColors.warning : AppColors.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftCard(Map<String, dynamic> shift) {
    final type = shift['shift_type'] ?? 'morning';
    final date = shift['date'] ?? '';
    final start = shift['start_time'] ?? '';
    final end = shift['end_time'] ?? '';
    final status = shift['status'] ?? 'scheduled';
    final color = _shiftColor(type);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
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
            child: Icon(_shiftIcon(type), color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${type[0].toUpperCase()}${type.substring(1)} Shift',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  '${AppHelpers.formatDate(date)}  |  ${AppHelpers.formatTime(start)} - ${AppHelpers.formatTime(end)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppHelpers.getStatusBgColor(status),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppHelpers.getStatusColor(status)),
            ),
          ),
        ],
      ),
    );
  }
}
