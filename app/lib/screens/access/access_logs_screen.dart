import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../controllers/access_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';

class AccessLogsScreen extends StatefulWidget {
  const AccessLogsScreen({super.key});

  @override
  State<AccessLogsScreen> createState() => _AccessLogsScreenState();
}

class _AccessLogsScreenState extends State<AccessLogsScreen> {
  final controller = Get.find<AccessController>();
  final _scrollController = ScrollController();
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    controller.fetchAccessLogs();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      controller.loadMoreLogs(date: _formattedDate);
    }
  }

  String? get _formattedDate {
    if (_selectedDate == null) return null;
    return DateFormat('yyyy-MM-dd').format(_selectedDate!);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
      controller.fetchAccessLogs(date: _formattedDate);
    }
  }

  void _clearDateFilter() {
    setState(() {
      _selectedDate = null;
    });
    controller.fetchAccessLogs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Access Logs',
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _pickDate,
            tooltip: 'Filter by date',
          ),
        ],
      ),
      body: Column(
        children: [
          // Date filter chip
          if (_selectedDate != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppColors.primary.withOpacity(0.05),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Showing logs for ${DateFormat('dd MMM yyyy').format(_selectedDate!)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _clearDateFilter,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.close, size: 14, color: AppColors.primary),
                          SizedBox(width: 4),
                          Text(
                            'Clear',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Log list
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const ShimmerLoading();
              }

              if (controller.accessLogs.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.history,
                  title: 'No Access Logs',
                  subtitle: _selectedDate != null
                      ? 'No logs found for the selected date'
                      : 'Access log entries will appear here',
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.fetchAccessLogs(
                    date: _formattedDate),
                color: AppColors.primary,
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: controller.accessLogs.length +
                      (controller.hasMoreLogs.value ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == controller.accessLogs.length) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primary),
                        ),
                      );
                    }

                    final log = controller.accessLogs[index];
                    return _LogEntryCard(log: log);
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ─── Log Entry Card ─────────────────────────────────────────
class _LogEntryCard extends StatelessWidget {
  final Map<String, dynamic> log;

  const _LogEntryCard({required this.log});

  @override
  Widget build(BuildContext context) {
    final String name = log['user_name'] ?? log['visitor_name'] ?? 'Unknown';
    final String accessPoint = log['access_point_name'] ?? '';
    final String direction = log['direction'] ?? 'entry';
    final String accessType = log['access_type'] ?? log['key_type'] ?? '';
    final String timestamp = log['created_at'] ?? log['timestamp'] ?? '';
    final String status = log['status'] ?? 'granted';
    final bool isEntry = direction.toLowerCase() == 'entry';
    final bool isManual = accessType == 'manual';
    final String? manualLoggedByName = log['manual_logged_by_name']?.toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Direction icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isEntry
                    ? AppColors.success.withOpacity(0.1)
                    : AppColors.info.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isEntry ? Icons.login : Icons.logout,
                color: isEntry ? AppColors.success : AppColors.info,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + status
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      StatusBadge(status: status),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Access point
                  if (accessPoint.isNotEmpty)
                    Text(
                      accessPoint,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),

                  // Manual access info
                  if (isManual && manualLoggedByName != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.pan_tool, size: 12, color: Colors.orange.shade700),
                        const SizedBox(width: 4),
                        Text(
                          'Manual - logged by $manualLoggedByName',
                          style: TextStyle(fontSize: 11, color: Colors.orange.shade700, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 6),

                  // Bottom row: access type + time
                  Row(
                    children: [
                      // Access type chip
                      if (accessType.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            accessType.replaceAll('_', ' ').toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      if (accessType.isNotEmpty) const SizedBox(width: 8),

                      // Direction label
                      Icon(
                        isEntry
                            ? Icons.arrow_downward
                            : Icons.arrow_upward,
                        size: 12,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        isEntry ? 'Entry' : 'Exit',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textHint,
                        ),
                      ),

                      const Spacer(),

                      // Timestamp
                      Icon(Icons.access_time,
                          size: 12, color: AppColors.textHint),
                      const SizedBox(width: 4),
                      Text(
                        AppHelpers.formatDateTime(timestamp),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textHint,
                        ),
                      ),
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
}
