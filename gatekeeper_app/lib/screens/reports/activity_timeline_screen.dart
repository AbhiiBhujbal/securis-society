
import 'dart:async';
import 'package:flutter/material.dart';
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

class ActivityTimelineScreen extends StatefulWidget {
  const ActivityTimelineScreen({super.key});

  @override
  State<ActivityTimelineScreen> createState() => _ActivityTimelineScreenState();
}

class _ActivityTimelineScreenState extends State<ActivityTimelineScreen> {
  bool _isLoading = true;
  List<dynamic> _activities = [];
  String _filterType = 'all';
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadActivities();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _loadActivities());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
  Future<void> _loadActivities() async {
    try {
      final params = <String, String>{'limit': '50'};
      if (_filterType != 'all') params['type'] = _filterType;

      final response = await ApiClient.get('guard/activity-timeline', params: params);
      if (response['success'] == true && mounted) {
        setState(() {
          _activities = response['data'] ?? [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppHelpers.showError('Failed to load activities');
      }
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'visitor_in':
        return Icons.login;
      case 'visitor_out':
        return Icons.logout;
      case 'visitor_approved':
        return Icons.check_circle;
      case 'visitor_expected':
        return Icons.pending;
      case 'staff_in':
        return Icons.badge;
      case 'staff_out':
        return Icons.badge_outlined;
      case 'package':
        return Icons.inventory_2;
      case 'vehicle_in':
        return Icons.directions_car;
      case 'vehicle_out':
        return Icons.directions_car_outlined;
      case 'alert':
        return Icons.warning_amber;
      case 'emergency':
        return Icons.sos;
      default:
        return Icons.circle;
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'visitor_in':
        return NewColors.success;
      case 'visitor_out':
        return NewColors.info;
      case 'visitor_approved':
        return NewColors.accent;
      case 'visitor_expected':
        return NewColors.warning;
      case 'staff_in':
      case 'staff_out':
        return NewColors.accent2;
      case 'package':
        return NewColors.warning;
      case 'vehicle_in':
      case 'vehicle_out':
        return NewColors.primary;
      case 'alert':
        return NewColors.error;
      case 'emergency':
        return Colors.red;
      default:
        return NewColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Filter chips (modern)
          _buildFilterRow(),
          // Live indicator (refined)
          _buildLiveIndicator(),
          // Timeline
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: NewColors.accent))
                : _activities.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
              onRefresh: _loadActivities,
              color: NewColors.accent,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                itemCount: _activities.length,
                itemBuilder: (context, i) {
                  final activity = Map<String, dynamic>.from(_activities[i]);
                  final isLast = i == _activities.length - 1;
                  return _buildTimelineItem(activity, isLast);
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
        'Activity Timeline',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
    );
  }

  // ---------- FILTER ROW (refined chips) ----------
  Widget _buildFilterRow() {
    return Container(
      color: NewColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _filterChip('All', 'all'),
            _filterChip('Visitors', 'visitor'),
            _filterChip('Staff', 'staff'),
            _filterChip('Packages', 'package'),
            _filterChip('Vehicles', 'vehicle'),
            _filterChip('Alerts', 'alert'),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, String value) {
    final isActive = _filterType == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          setState(() => _filterType = value);
          _loadActivities();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isActive ? NewColors.accent : NewColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? NewColors.accent : NewColors.divider,
              width: 1.2,
            ),
          ),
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
    );
  }

  // ---------- LIVE INDICATOR (refined) ----------
  Widget _buildLiveIndicator() {
    return Container(
      color: NewColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: NewColors.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            'Live  -  Auto-refreshing every 30s',
            style: TextStyle(fontSize: 11, color: NewColors.textHint),
          ),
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
          Icon(Icons.timeline, size: 56, color: NewColors.textHint),
          const SizedBox(height: 12),
          Text(
            'No activities yet',
            style: TextStyle(fontSize: 15, color: NewColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------- TIMELINE ITEM (glass‑morphism) ----------
  Widget _buildTimelineItem(Map<String, dynamic> activity, bool isLast) {
    final type = activity['type'] ?? 'other';
    final description = activity['description'] ?? '';
    final person = activity['person_name'] ?? '';
    final time = activity['created_at'] ?? '';
    final details = activity['details'] ?? '';
    final icon = _typeIcon(type);
    final color = _typeColor(type);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline vertical line + icon
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: NewColors.divider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Content card (glass)
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          description.isNotEmpty ? description : person,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: NewColors.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        AppHelpers.timeAgo(time),
                        style: const TextStyle(fontSize: 11, color: NewColors.textHint),
                      ),
                    ],
                  ),
                  if (person.isNotEmpty && description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        person,
                        style: const TextStyle(fontSize: 12, color: NewColors.textSecondary),
                      ),
                    ),
                  if (details.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        details,
                        style: const TextStyle(fontSize: 12, color: NewColors.textHint),
                      ),
                    ),
                  if (time.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        AppHelpers.formatDateTime(time),
                        style: const TextStyle(fontSize: 11, color: NewColors.textHint),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}















