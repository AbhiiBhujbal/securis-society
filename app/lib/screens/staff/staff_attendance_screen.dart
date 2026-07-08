import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/staff_controller.dart';
import '../../models/staff_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';

class StaffAttendanceScreen extends StatefulWidget {
  final StaffModel staff;

  const StaffAttendanceScreen({super.key, required this.staff});

  @override
  State<StaffAttendanceScreen> createState() => _StaffAttendanceScreenState();
}

class _StaffAttendanceScreenState extends State<StaffAttendanceScreen> {
  late final StaffController _controller;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  DateTime _focusedMonth = DateTime.now();

  @override
  void initState() {
    super.initState();
    _controller = Get.find<StaffController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchAttendance();
    });
  }

  void _fetchAttendance() {
    final startStr =
        '${_startDate.year}-${_startDate.month.toString().padLeft(2, '0')}-${_startDate.day.toString().padLeft(2, '0')}';
    final endStr =
        '${_endDate.year}-${_endDate.month.toString().padLeft(2, '0')}-${_endDate.day.toString().padLeft(2, '0')}';
    _controller.fetchAttendance(widget.staff.id, date: startStr);
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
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
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _fetchAttendance();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Attendance - ${widget.staff.name}',
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range),
            onPressed: _selectDateRange,
          ),
        ],
      ),
      body: Column(
        children: [
          // Date range display
          _buildDateRangeBar(),
          // Summary stats
          _buildSummaryStats(),
          // Calendar view
          _buildCalendarView(),
          // Attendance list
          Expanded(child: _buildAttendanceList()),
        ],
      ),
    );
  }

  Widget _buildDateRangeBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppColors.surface,
      child: InkWell(
        onTap: _selectDateRange,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.calendar_today,
                  size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                '${DateFormat('dd MMM yyyy').format(_startDate)} - ${DateFormat('dd MMM yyyy').format(_endDate)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.edit_outlined,
                  size: 16, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryStats() {
    return Obx(() {
      final records = _controller.attendanceList;
      final present = records.where((r) => r.status == 'present').length;
      final absent = records.where((r) => r.status == 'absent').length;
      final halfDay = records.where((r) => r.status == 'half_day').length;
      final leave = records.where((r) => r.status == 'leave').length;

      return Container(
        padding: const EdgeInsets.all(16),
        color: AppColors.surface,
        child: Row(
          children: [
            _buildStatItem('Present', present, AppColors.success),
            _buildStatDivider(),
            _buildStatItem('Absent', absent, AppColors.error),
            _buildStatDivider(),
            _buildStatItem('Half Day', halfDay, AppColors.warning),
            _buildStatDivider(),
            _buildStatItem('Leave', leave, AppColors.info),
          ],
        ),
      );
    });
  }

  Widget _buildStatItem(String label, int count, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(
      width: 1,
      height: 30,
      color: AppColors.divider,
    );
  }

  Widget _buildCalendarView() {
    return Obx(() {
      final records = _controller.attendanceList;
      // Build a map of date -> status
      final Map<String, String> dateStatusMap = {};
      for (final record in records) {
        if (record.attendanceDate != null) {
          dateStatusMap[record.attendanceDate!] = record.status;
        }
      }

      return Container(
        padding: const EdgeInsets.all(16),
        color: AppColors.surface,
        child: Column(
          children: [
            // Month navigation
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left,
                      color: AppColors.textPrimary),
                  onPressed: () {
                    setState(() {
                      _focusedMonth = DateTime(
                        _focusedMonth.year,
                        _focusedMonth.month - 1,
                      );
                    });
                  },
                ),
                Text(
                  DateFormat('MMMM yyyy').format(_focusedMonth),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right,
                      color: AppColors.textPrimary),
                  onPressed: () {
                    if (_focusedMonth.isBefore(DateTime.now())) {
                      setState(() {
                        _focusedMonth = DateTime(
                          _focusedMonth.year,
                          _focusedMonth.month + 1,
                        );
                      });
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Day headers
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
                  .map((d) => SizedBox(
                        width: 36,
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 6),
            // Calendar grid
            _buildCalendarGrid(dateStatusMap),
          ],
        ),
      );
    });
  }

  Widget _buildCalendarGrid(Map<String, String> dateStatusMap) {
    final firstDay =
        DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final lastDay =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0);
    final startWeekday = firstDay.weekday % 7;

    final days = <Widget>[];

    // Empty cells for days before the first of the month
    for (int i = 0; i < startWeekday; i++) {
      days.add(const SizedBox(width: 36, height: 36));
    }

    for (int day = 1; day <= lastDay.day; day++) {
      final date = DateTime(_focusedMonth.year, _focusedMonth.month, day);
      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final status = dateStatusMap[dateStr];

      Color? bgColor;
      Color textColor = AppColors.textPrimary;

      if (status != null) {
        switch (status) {
          case 'present':
            bgColor = AppColors.success;
            textColor = Colors.white;
            break;
          case 'absent':
            bgColor = AppColors.error;
            textColor = Colors.white;
            break;
          case 'half_day':
            bgColor = AppColors.warning;
            textColor = Colors.white;
            break;
          case 'leave':
            bgColor = AppColors.info;
            textColor = Colors.white;
            break;
        }
      }

      final isToday = date.year == DateTime.now().year &&
          date.month == DateTime.now().month &&
          date.day == DateTime.now().day;

      days.add(
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
            border: isToday && bgColor == null
                ? Border.all(color: AppColors.primary, width: 2)
                : null,
          ),
          child: Center(
            child: Text(
              day.toString(),
              style: TextStyle(
                fontSize: 13,
                fontWeight:
                    isToday ? FontWeight.w700 : FontWeight.normal,
                color: textColor,
              ),
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: (MediaQuery.of(context).size.width - 32 - 36 * 7) / 6,
      runSpacing: 4,
      children: days,
    );
  }

  Widget _buildAttendanceList() {
    return Obx(() {
      if (_controller.isAttendanceLoading.value) {
        return const LoadingWidget();
      }

      final records = _controller.attendanceList;
      if (records.isEmpty) {
        return const EmptyStateWidget(
          icon: Icons.event_note,
          title: 'No Attendance Records',
          subtitle: 'No attendance data for the selected period',
        );
      }

      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: records.length,
        itemBuilder: (context, index) {
          return _buildAttendanceCard(records[index]);
        },
      );
    });
  }

  Widget _buildAttendanceCard(StaffAttendanceModel record) {
    Color statusColor;
    IconData statusIcon;
    switch (record.status.toLowerCase()) {
      case 'present':
        statusColor = AppColors.success;
        statusIcon = Icons.check_circle;
        break;
      case 'absent':
        statusColor = AppColors.error;
        statusIcon = Icons.cancel;
        break;
      case 'half_day':
        statusColor = AppColors.warning;
        statusIcon = Icons.timelapse;
        break;
      case 'leave':
        statusColor = AppColors.info;
        statusIcon = Icons.event_busy;
        break;
      default:
        statusColor = AppColors.textSecondary;
        statusIcon = Icons.help_outline;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      elevation: 0.5,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(statusIcon, color: statusColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppHelpers.formatDate(record.attendanceDate),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (record.checkInTime != null) ...[
                        const Icon(Icons.login,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          AppHelpers.formatTime(record.checkInTime),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (record.checkInTime != null &&
                          record.checkOutTime != null)
                        const SizedBox(width: 12),
                      if (record.checkOutTime != null) ...[
                        const Icon(Icons.logout,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          AppHelpers.formatTime(record.checkOutTime),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                record.status.replaceAll('_', ' ').capitalizeFirst!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
