import 'dart:async';
import 'package:flutter/material.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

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
        return AppColors.success;
      case 'visitor_out':
        return AppColors.info;
      case 'visitor_approved':
        return AppColors.accent;
      case 'visitor_expected':
        return AppColors.warning;
      case 'staff_in':
      case 'staff_out':
        return AppColors.secondary;
      case 'package':
        return AppColors.warning;
      case 'vehicle_in':
      case 'vehicle_out':
        return AppColors.primary;
      case 'alert':
        return AppColors.error;
      case 'emergency':
        return Colors.red;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Activity Timeline', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Filter chips
          Container(
            color: AppColors.surface,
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
          ),

          // Live indicator
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Live  -  Auto-refreshing every 30s',
                  style: TextStyle(fontSize: 11, color: AppColors.textHint),
                ),
              ],
            ),
          ),

          // Timeline
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : _activities.isEmpty
                ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.timeline, size: 56, color: AppColors.textHint),
                  const SizedBox(height: 12),
                  Text('No activities yet', style: TextStyle(fontSize: 15, color: AppColors.textSecondary)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadActivities,
              color: AppColors.accent,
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
            color: isActive ? AppColors.accent : AppColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isActive ? AppColors.accent : AppColors.divider),
          ),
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
    );
  }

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
          // Timeline line + dot
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppColors.divider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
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
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        AppHelpers.timeAgo(time),
                        style: const TextStyle(fontSize: 11, color: AppColors.textHint),
                      ),
                    ],
                  ),
                  if (person.isNotEmpty && description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(person, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ),
                  if (details.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(details, style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                    ),
                  if (time.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        AppHelpers.formatDateTime(time),
                        style: const TextStyle(fontSize: 11, color: AppColors.textHint),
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