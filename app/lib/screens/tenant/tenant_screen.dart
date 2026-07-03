import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/status_badge.dart';

class TenantScreen extends StatefulWidget {
  const TenantScreen({super.key});

  @override
  State<TenantScreen> createState() => _TenantScreenState();
}

class _TenantScreenState extends State<TenantScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final isLoading = true.obs;
  final documents = <Map<String, dynamic>>[].obs;
  final rentPayments = <Map<String, dynamic>>[].obs;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _fetchDocuments();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) return;
    switch (_tabController.index) {
      case 0:
        _fetchDocuments();
        break;
      case 1:
        _fetchRentPayments();
        break;
    }
  }

  Future<void> _fetchDocuments() async {
    isLoading.value = true;
    final response = await ApiClient.get('tenant/documents');
    if (response['success'] == true && response['data'] is List) {
      documents.value = (response['data'] as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    isLoading.value = false;
  }

  Future<void> _fetchRentPayments() async {
    isLoading.value = true;
    final response = await ApiClient.get('tenant/rent-payments');
    if (response['success'] == true && response['data'] is List) {
      rentPayments.value = (response['data'] as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    isLoading.value = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Tenant Management'),
      body: Column(
        children: [
          Container(
            color: AppColors.primary,
            child: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              tabs: const [
                Tab(text: 'Documents'),
                Tab(text: 'Rent Payments'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildDocumentsTab(),
                _buildRentTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Documents Tab ────────────────────────────────────────

  Widget _buildDocumentsTab() {
    return Obx(() {
      if (isLoading.value && documents.isEmpty) {
        return const LoadingWidget(message: 'Loading documents...');
      }

      if (documents.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.description_outlined,
          title: 'No Documents',
          subtitle: 'Tenant documents will appear here',
          buttonText: 'Upload Document',
          onButtonPressed: _uploadDocument,
        );
      }

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              onPressed: _uploadDocument,
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload Document'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchDocuments,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: documents.length,
                itemBuilder: (context, index) =>
                    _buildDocumentCard(documents[index]),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildDocumentCard(Map<String, dynamic> doc) {
    final type = doc['type'] ?? doc['document_type'] ?? 'document';
    final status = doc['status'] ?? 'pending';
    final expiryDate = doc['expiry_date'];
    final fileName = doc['file_name'] ?? doc['title'] ?? 'Document';

    final bool isExpired = expiryDate != null &&
        DateTime.tryParse(expiryDate.toString())
                ?.isBefore(DateTime.now()) ==
            true;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _getDocTypeColor(type).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _getDocTypeIcon(type),
                color: _getDocTypeColor(type),
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          type.toString().replaceAll('_', ' ').capitalizeFirst ??
                              type,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      StatusBadge(
                        status: status == 'verified' ? 'approved' : status,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fileName,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (expiryDate != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.event,
                          size: 14,
                          color: isExpired
                              ? AppColors.error
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Expires: ${AppHelpers.formatDate(expiryDate.toString())}',
                          style: TextStyle(
                            fontSize: 12,
                            color: isExpired
                                ? AppColors.error
                                : AppColors.textSecondary,
                            fontWeight: isExpired
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getDocTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'id_proof':
      case 'identity':
        return Icons.badge;
      case 'agreement':
      case 'rental_agreement':
        return Icons.handshake;
      case 'police_verification':
        return Icons.local_police;
      case 'address_proof':
        return Icons.home;
      default:
        return Icons.description;
    }
  }

  Color _getDocTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'id_proof':
      case 'identity':
        return AppColors.primary;
      case 'agreement':
      case 'rental_agreement':
        return AppColors.success;
      case 'police_verification':
        return AppColors.warning;
      case 'address_proof':
        return AppColors.info;
      default:
        return AppColors.textSecondary;
    }
  }

  void _uploadDocument() {
    AppHelpers.showInfo('Upload document feature coming soon');
  }

  // ─── Rent Payments Tab ────────────────────────────────────

  Widget _buildRentTab() {
    return Obx(() {
      if (isLoading.value && rentPayments.isEmpty) {
        return const LoadingWidget(message: 'Loading payments...');
      }

      if (rentPayments.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.payments_outlined,
          title: 'No Rent Payments',
          subtitle: 'Rent payment records will appear here',
          buttonText: 'Record Payment',
          onButtonPressed: _recordPayment,
        );
      }

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              onPressed: _recordPayment,
              icon: const Icon(Icons.add),
              label: const Text('Record Payment'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchRentPayments,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: rentPayments.length,
                itemBuilder: (context, index) =>
                    _buildRentCard(rentPayments[index]),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildRentCard(Map<String, dynamic> payment) {
    final month = payment['month'] ?? '';
    final year = payment['year'] ?? '';
    final amount = payment['amount'];
    final status = payment['status'] ?? 'pending';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withOpacity(0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.calendar_month,
                  color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$month $year',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppHelpers.formatCurrency(amount),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            StatusBadge(status: status),
          ],
        ),
      ),
    );
  }

  void _recordPayment() {
    AppHelpers.showInfo('Record payment feature coming soon');
  }
}
