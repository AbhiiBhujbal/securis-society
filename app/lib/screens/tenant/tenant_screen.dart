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
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ---- Curved Header ----
          ClipPath(
            clipper: _CurvedHeaderClipper(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A237E),
                    Color(0xFF0D47A1),
                    Color(0xFF1976D2),
                    Color(0xFF42A5F5),
                  ],
                  stops: [0.0, 0.3, 0.6, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 4),
                        const Text(
                          'Tenant Management',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '📄 Manage tenant records',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---- Capsule Tab Bar ----
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.divider, width: 1),
              ),
            ),
            child: ValueListenableBuilder(
              valueListenable: _tabController.animation!,
              builder: (context, animation, child) {
                final labels = ['Documents', 'Rent Payments'];
                return Row(
                  children: List.generate(2, (index) {
                    final isSelected = _tabController.index == index;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => _tabController.animateTo(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                              colors: [Color(0xFF0D47A1), Color(0xFF42A5F5)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            )
                                : null,
                            borderRadius: BorderRadius.circular(30),
                            border: isSelected
                                ? null
                                : Border.all(color: AppColors.divider, width: 1),
                            boxShadow: isSelected
                                ? [
                              BoxShadow(
                                color: const Color(0xFF0D47A1).withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            ]
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              labels[index],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                color: isSelected ? Colors.white : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),

          // ---- Tab Content ----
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
              label: const Text('📤 Upload Document'),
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

  // ---- Document Card with left border ----
  Widget _buildDocumentCard(Map<String, dynamic> doc) {
    final type = doc['type'] ?? doc['document_type'] ?? 'document';
    final status = doc['status'] ?? 'pending';
    final expiryDate = doc['expiry_date'];
    final fileName = doc['file_name'] ?? doc['title'] ?? 'Document';

    final bool isExpired = expiryDate != null &&
        DateTime.tryParse(expiryDate.toString())
            ?.isBefore(DateTime.now()) ==
            true;

    final docColor = _getDocTypeColor(type);
    final statusColor = status == 'verified' ? AppColors.success : AppColors.warning;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: docColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: docColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _getDocTypeIcon(type),
                color: docColor,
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
              label: const Text('💰 Record Payment'),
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

  // ---- Rent Payment Card with left border ----
  Widget _buildRentCard(Map<String, dynamic> payment) {
    final month = payment['month'] ?? '';
    final year = payment['year'] ?? '';
    final amount = payment['amount'];
    final status = payment['status'] ?? 'pending';

    // Determine border color based on status
    Color borderColor;
    switch (status.toLowerCase()) {
      case 'paid':
        borderColor = AppColors.success;
        break;
      case 'pending':
        borderColor = AppColors.warning;
        break;
      case 'overdue':
        borderColor = AppColors.error;
        break;
      default:
        borderColor = AppColors.textSecondary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: borderColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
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

// ---- Curved Header Clipper ----
class _CurvedHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 30);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height + 10,
      size.width * 0.5,
      size.height - 15,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 20,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}










