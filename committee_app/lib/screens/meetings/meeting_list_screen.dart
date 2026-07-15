import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';


class MeetingListScreen extends StatefulWidget {
  const MeetingListScreen({super.key});

  @override
  State<MeetingListScreen> createState() => _MeetingListScreenState();
}

class _MeetingListScreenState extends State<MeetingListScreen> {
  bool _isLoading = true;
  List<dynamic> _meetings = [];
  List<dynamic> _filtered = [];
  String _typeFilter = 'all';
  String _statusFilter = 'all';

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  void initState() {
    super.initState();
    _loadMeetings();
  }

  Future<void> _loadMeetings() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/meetings');
      if (!mounted) return;
      setState(() {
        _meetings = response['data'] ?? [];


        for (var meeting in _meetings) {
          print("Meeting: ${meeting['title']} | Status: ${meeting['status']}");
        }

        _applyFilters();
      });
    } catch (e) {
      if (!mounted) return;
      AppHelpers.showError('Failed to load meetings');
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  // void _applyFilters() {
  //   _filtered = _meetings.where((m) {
  //     final type = (m['meeting_type'] ?? m['type'] ?? '').toString();
  //     final status = (m['status'] ?? '').toString();
  //     if (_typeFilter != 'all' && type != _typeFilter) return false;
  //     if (_statusFilter != 'all' && status != _statusFilter) return false;
  //     return true;
  //   }).toList();
  // }

  void _applyFilters() {
    _filtered = _meetings.where((m) {
      final type = (m['meeting_type'] ?? m['type'] ?? '').toString();
      String status = (m['status'] ?? '').toString().toLowerCase().trim();

      if (_typeFilter != 'all' && type != _typeFilter) {
        return false;
      }

      if (_statusFilter != 'all') {
        // Scheduled button should show Upcoming meetings
        if (_statusFilter == 'scheduled') {
          return status == 'scheduled' || status == 'upcoming';
        }

        // In Progress button
        if (_statusFilter == 'in_progress') {
          return status == 'in_progress' ||
              status == 'in progress' ||
              status == 'ongoing';
        }

        // Completed button
        if (_statusFilter == 'completed') {
          return status == 'completed';
        }

        // Cancelled button
        if (_statusFilter == 'cancelled') {
          return status == 'cancelled' ||
              status == 'canceled';
        }

        return false;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Meetings'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Get.toNamed('/meetings/schedule'); // ✅ FIXED ROUTE
          if (mounted) _loadMeetings();
        },
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildChip('All', _typeFilter == 'all', () {
                        setState(() { _typeFilter = 'all'; _applyFilters(); });
                      }),
                      const SizedBox(width: 8),
                      _buildChip('AGM', _typeFilter == 'agm', () {
                        setState(() { _typeFilter = 'agm'; _applyFilters(); });
                      }),
                      const SizedBox(width: 8),
                      _buildChip('SGM', _typeFilter == 'sgm', () {
                        setState(() { _typeFilter = 'sgm'; _applyFilters(); });
                      }),
                      const SizedBox(width: 8),
                      _buildChip('Emergency', _typeFilter == 'emergency', () {
                        setState(() { _typeFilter = 'emergency'; _applyFilters(); });
                      }),
                      const SizedBox(width: 8),
                      _buildChip('Committee', _typeFilter == 'committee', () {
                        setState(() { _typeFilter = 'committee'; _applyFilters(); });
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildStatusChip('All', 'all'),
                      const SizedBox(width: 8),
                      _buildStatusChip('Scheduled', 'scheduled'),
                      const SizedBox(width: 8),
                      _buildStatusChip('In Progress', 'in_progress'),
                      const SizedBox(width: 8),
                      _buildStatusChip('Completed', 'completed'),
                      const SizedBox(width: 8),
                      _buildStatusChip('Cancelled', 'cancelled'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_busy,
                      size: 56, color: AppColors.textHint),
                  SizedBox(height: 12),
                  Text('No meetings found',
                      style:
                      TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadMeetings,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filtered.length,
                itemBuilder: (_, i) =>
                    _buildMeetingTile(_filtered[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String label, String value) {
    final selected = _statusFilter == value;
    return GestureDetector(
      onTap: () => setState(() {
        _statusFilter = value;
        _applyFilters();
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.secondary.withOpacity(0.15)
              : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppColors.secondary : AppColors.divider),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color:
            selected ? AppColors.secondary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildMeetingTile(Map<String, dynamic> meeting) {
    final type = (meeting['meeting_type'] ?? meeting['type'] ?? 'committee').toString();
    final status = (meeting['status'] ?? 'scheduled').toString();
    String displayStatus = _capitalize(status.replaceAll('_', ' '));

    return GestureDetector(
      // onTap: () => Get.toNamed('/meeting-detail', arguments: meeting),
      onTap: () {
        Get.toNamed(
          '/meetings/detail',
          arguments: meeting,
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.event,
                      color: AppColors.secondary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meeting['title'] ?? 'Meeting',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        AppHelpers.formatDateTime(meeting['meeting_date'] ?? meeting['date']),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        type.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppHelpers.getStatusBgColor(status),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        displayStatus,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppHelpers.getStatusColor(status),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (meeting['venue'] != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 14, color: AppColors.textHint),
                  const SizedBox(width: 4),
                  Text(meeting['venue'],
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}