import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/status_badge.dart';
import 'create_move_request_screen.dart';  // Import for navigation

class MoveRequestScreen extends StatefulWidget {
  const MoveRequestScreen({super.key});

  @override
  State<MoveRequestScreen> createState() => _MoveRequestScreenState();
}

class _MoveRequestScreenState extends State<MoveRequestScreen> {
  final isLoading = true.obs;
  final requests = <Map<String, dynamic>>[].obs;

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    isLoading.value = true;
    final response = await ApiClient.get('move-requests');
    if (response['success'] == true && response['data'] is List) {
      requests.value = (response['data'] as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    isLoading.value = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Move In/Out'),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result =
          await Get.to(() => const CreateMoveRequestScreen());
          if (result == true) _fetchRequests();
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Obx(() {
        if (isLoading.value && requests.isEmpty) {
          return const LoadingWidget(message: 'Loading move requests...');
        }

        if (requests.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.local_shipping_outlined,
            title: 'No Move Requests',
            subtitle: 'Move in/out requests will appear here',
            buttonText: 'Create Request',
            onButtonPressed: () async {
              final result =
              await Get.to(() => const CreateMoveRequestScreen());
              if (result == true) _fetchRequests();
            },
          );
        }

        return RefreshIndicator(
          onRefresh: _fetchRequests,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) =>
                _buildRequestCard(requests[index]),
          ),
        );
      }),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request) {
    final type = request['type'] ?? 'move_in';
    final flat = request['flat_number'] ?? '';
    final scheduledDate = AppHelpers.formatDate(
        request['scheduled_date']?.toString());
    final status = request['status'] ?? 'pending';
    final isMoveIn = type.toString().toLowerCase().contains('in');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showDetailDialog(request),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isMoveIn
                          ? AppColors.approvedBg
                          : AppColors.pendingBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isMoveIn ? Icons.login : Icons.logout,
                          size: 14,
                          color: isMoveIn
                              ? AppColors.approvedText
                              : AppColors.pendingText,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isMoveIn ? 'MOVE IN' : 'MOVE OUT',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isMoveIn
                                ? AppColors.approvedText
                                : AppColors.pendingText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  StatusBadge(status: status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.home_outlined,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'Flat: $flat',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.calendar_today,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'Scheduled: $scheduledDate',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              if (ApiClient.isPrimary &&
                  (status == 'pending' || status == 'approved')) ...[
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (status == 'pending')
                      TextButton.icon(
                        onPressed: () =>
                            _updateStatus(request, 'approved'),
                        icon: const Icon(Icons.check_circle_outline,
                            size: 18),
                        label: const Text('Approve'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.success,
                        ),
                      ),
                    if (status == 'approved')
                      TextButton.icon(
                        onPressed: () =>
                            _updateStatus(request, 'completed'),
                        icon: const Icon(Icons.done_all, size: 18),
                        label: const Text('Complete'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                        ),
                      ),
                    if (status == 'pending')
                      TextButton.icon(
                        onPressed: () =>
                            _updateStatus(request, 'rejected'),
                        icon: const Icon(Icons.cancel_outlined,
                            size: 18),
                        label: const Text('Reject'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showDetailDialog(Map<String, dynamic> request) {
    final type = request['type'] ?? 'move_in';
    final flat = request['flat_number'] ?? '';
    final scheduledDate = AppHelpers.formatDate(
        request['scheduled_date']?.toString());
    final scheduledTime =
    AppHelpers.formatTime(request['scheduled_time']?.toString());
    final status = request['status'] ?? 'pending';
    final movingCompany = request['moving_company'] ?? '';
    final vehicleNumber = request['vehicle_number'] ?? '';
    final elevatorRequired = request['elevator_required'] ?? false;
    final notes = request['notes'] ?? '';
    final residentName = request['resident_name'] ?? '';

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Move Request Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Get.back(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const Divider(height: 20),
                _buildDialogRow('Type',
                    type.toString().replaceAll('_', ' ').capitalizeFirst ?? ''),
                _buildDialogRow('Status',
                    status.toString().replaceAll('_', ' ').capitalizeFirst ?? ''),
                if (residentName.isNotEmpty)
                  _buildDialogRow('Resident', residentName),
                _buildDialogRow('Flat', flat),
                _buildDialogRow('Date', scheduledDate),
                if (scheduledTime.isNotEmpty)
                  _buildDialogRow('Time', scheduledTime),
                _buildDialogRow(
                    'Elevator', elevatorRequired == true ? 'Yes' : 'No'),
                if (movingCompany.isNotEmpty)
                  _buildDialogRow('Moving Company', movingCompany),
                if (vehicleNumber.isNotEmpty)
                  _buildDialogRow('Vehicle', vehicleNumber),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Notes',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notes,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Get.back(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDialogRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'N/A' : value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _updateStatus(
      Map<String, dynamic> request, String newStatus) async {
    final response = await ApiClient.put(
      'move-requests/${request['id']}/status',
      body: {'status': newStatus},
    );
    if (response['success'] == true) {
      AppHelpers.showSuccess(
          'Request ${newStatus.replaceAll('_', ' ')}');
      _fetchRequests();
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update request');
    }
  }
}