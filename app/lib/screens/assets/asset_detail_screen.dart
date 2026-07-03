import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';

class AssetDetailScreen extends StatefulWidget {
  final dynamic assetId;

  const AssetDetailScreen({super.key, required this.assetId});

  @override
  State<AssetDetailScreen> createState() => _AssetDetailScreenState();
}

class _AssetDetailScreenState extends State<AssetDetailScreen> {
  final isLoading = true.obs;
  final asset = Rxn<Map<String, dynamic>>();

  @override
  void initState() {
    super.initState();
    _fetchAssetDetail();
  }

  Future<void> _fetchAssetDetail() async {
    isLoading.value = true;
    final response = await ApiClient.get('assets/${widget.assetId}');
    if (response['success'] == true && response['data'] != null) {
      asset.value = Map<String, dynamic>.from(response['data']);
    }
    isLoading.value = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Asset Details',
        actions: [
          if (ApiClient.isPrimary)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: _onMenuAction,
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 18, color: AppColors.textPrimary),
                      SizedBox(width: 8),
                      Text('Edit Asset'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'maintenance',
                  child: Row(
                    children: [
                      Icon(Icons.build,
                          size: 18, color: AppColors.textPrimary),
                      SizedBox(width: 8),
                      Text('Add Maintenance Log'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'amc',
                  child: Row(
                    children: [
                      Icon(Icons.assignment,
                          size: 18, color: AppColors.textPrimary),
                      SizedBox(width: 8),
                      Text('Add AMC Contract'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Obx(() {
        if (isLoading.value) {
          return const LoadingWidget(message: 'Loading asset details...');
        }

        final data = asset.value;
        if (data == null) {
          return const Center(
            child: Text('Asset not found',
                style: TextStyle(color: AppColors.textSecondary)),
          );
        }

        return RefreshIndicator(
          onRefresh: _fetchAssetDetail,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAssetInfo(data),
                const SizedBox(height: 16),
                _buildStatusSection(data),
                const SizedBox(height: 16),
                _buildVendorInfo(data),
                const SizedBox(height: 16),
                _buildServiceHistory(data),
                const SizedBox(height: 16),
                _buildAmcContracts(data),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildAssetInfo(Map<String, dynamic> data) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    data['name'] ?? 'Asset',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                StatusBadge(status: data['status'] ?? 'active'),
              ],
            ),
            const Divider(height: 24),
            _buildDetailRow(
                'Category',
                (data['category'] ?? '').toString().replaceAll('_', ' ')
                    .capitalizeFirst ?? ''),
            _buildDetailRow(
                'Serial Number', data['serial_number'] ?? 'N/A'),
            _buildDetailRow(
                'Location', data['location'] ?? 'N/A'),
            _buildDetailRow('Purchase Date',
                AppHelpers.formatDate(data['purchase_date']?.toString())),
            _buildDetailRow('Purchase Cost',
                AppHelpers.formatCurrency(data['purchase_cost'])),
            _buildDetailRow('Warranty End',
                AppHelpers.formatDate(data['warranty_end']?.toString())),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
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

  Widget _buildStatusSection(Map<String, dynamic> data) {
    final status = data['status'] ?? 'active';
    Color statusColor;
    switch (status.toString().toLowerCase()) {
      case 'active':
        statusColor = AppColors.success;
        break;
      case 'under_maintenance':
        statusColor = AppColors.warning;
        break;
      case 'out_of_order':
        statusColor = AppColors.error;
        break;
      case 'decommissioned':
        statusColor = AppColors.textSecondary;
        break;
      default:
        statusColor = AppColors.info;
    }

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: statusColor,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Status: ${status.toString().replaceAll('_', ' ').capitalizeFirst}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVendorInfo(Map<String, dynamic> data) {
    final vendor = data['vendor'];
    if (vendor == null) return const SizedBox.shrink();

    final vendorData = vendor is Map ? Map<String, dynamic>.from(vendor) : null;
    if (vendorData == null) return const SizedBox.shrink();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.store_outlined,
                    size: 18, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'Vendor Information',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildDetailRow('Name', vendorData['name'] ?? 'N/A'),
            _buildDetailRow('Contact', vendorData['phone'] ?? 'N/A'),
            _buildDetailRow('Email', vendorData['email'] ?? 'N/A'),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceHistory(Map<String, dynamic> data) {
    final logs = data['maintenance_logs'];
    final List<Map<String, dynamic>> logList = logs is List
        ? logs.map((e) => Map<String, dynamic>.from(e)).toList()
        : [];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.engineering,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                const Text(
                  'Service History',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${logList.length} records',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (logList.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    'No maintenance records',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              ...logList.map((log) => _buildMaintenanceLogTile(log)),
          ],
        ),
      ),
    );
  }

  Widget _buildMaintenanceLogTile(Map<String, dynamic> log) {
    final type = log['type'] ?? 'maintenance';
    final description = log['description'] ?? '';
    final date = AppHelpers.formatDate(log['service_date']?.toString());
    final cost = log['cost'];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                type == 'repair' ? Icons.handyman : Icons.build_circle,
                size: 16,
                color: AppColors.info,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  type.toString().replaceAll('_', ' ').capitalizeFirst ?? type,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                date,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (cost != null) ...[
            const SizedBox(height: 4),
            Text(
              'Cost: ${AppHelpers.formatCurrency(cost)}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAmcContracts(Map<String, dynamic> data) {
    final contracts = data['amc_contracts'];
    final List<Map<String, dynamic>> contractList = contracts is List
        ? contracts
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : [];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.assignment_outlined,
                    size: 18, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'AMC Contracts',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (contractList.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    'No AMC contracts',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              ...contractList.map((contract) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                contract['vendor_name'] ??
                                    contract['title'] ??
                                    'AMC Contract',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            StatusBadge(
                                status: contract['status'] ?? 'active'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.date_range,
                                size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              '${AppHelpers.formatDate(contract['start_date']?.toString())} - ${AppHelpers.formatDate(contract['end_date']?.toString())}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (contract['cost'] != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Cost: ${AppHelpers.formatCurrency(contract['cost'])}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  void _onMenuAction(String action) {
    switch (action) {
      case 'edit':
        AppHelpers.showInfo('Edit asset coming soon');
        break;
      case 'maintenance':
        _showAddMaintenanceDialog();
        break;
      case 'amc':
        AppHelpers.showInfo('Add AMC contract coming soon');
        break;
    }
  }

  void _showAddMaintenanceDialog() {
    final descController = TextEditingController();
    String logType = 'maintenance';

    Get.defaultDialog(
      title: 'Add Maintenance Log',
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              value: logType,
              decoration: InputDecoration(
                labelText: 'Type',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: const [
                DropdownMenuItem(
                    value: 'maintenance', child: Text('Maintenance')),
                DropdownMenuItem(value: 'repair', child: Text('Repair')),
                DropdownMenuItem(
                    value: 'inspection', child: Text('Inspection')),
              ],
              onChanged: (v) {
                if (v != null) logType = v;
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Description...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
      textConfirm: 'Save',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.primary,
      onConfirm: () async {
        if (descController.text.trim().isEmpty) {
          AppHelpers.showError('Please enter a description');
          return;
        }
        Get.back();
        final response = await ApiClient.post(
          'assets/${widget.assetId}/maintenance',
          body: {
            'type': logType,
            'description': descController.text.trim(),
            'service_date': DateTime.now().toIso8601String(),
          },
        );
        if (response['success'] == true) {
          AppHelpers.showSuccess('Maintenance log added');
          _fetchAssetDetail();
        } else {
          AppHelpers.showError(
              response['message'] ?? 'Failed to add log');
        }
        descController.dispose();
      },
    );
  }
}
