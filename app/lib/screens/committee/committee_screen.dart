import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/status_badge.dart';
import 'meeting_detail_screen.dart';
import 'schedule_meeting_screen.dart';

class CommitteeScreen extends StatefulWidget {
  const CommitteeScreen({super.key});

  @override
  State<CommitteeScreen> createState() => _CommitteeScreenState();
}

class _CommitteeScreenState extends State<CommitteeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final isLoading = true.obs;
  final members = <Map<String, dynamic>>[].obs;
  final documents = <Map<String, dynamic>>[].obs;
  final meetings = <Map<String, dynamic>>[].obs;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _fetchMembers();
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
        _fetchMembers();
        break;
      case 1:
        _fetchDocuments();
        break;
      case 2:
        _fetchMeetings();
        break;
    }
  }

  Future<void> _fetchMembers() async {
    isLoading.value = true;
    final response = await ApiClient.get('committee/members');
    if (response['success'] == true && response['data'] is List) {
      members.value = (response['data'] as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    isLoading.value = false;
  }

  Future<void> _fetchDocuments() async {
    isLoading.value = true;
    final response = await ApiClient.get('committee/documents');
    if (response['success'] == true && response['data'] is List) {
      documents.value = (response['data'] as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    isLoading.value = false;
  }

  Future<void> _fetchMeetings() async {
    isLoading.value = true;
    final response = await ApiClient.get('committee/meetings');
    if (response['success'] == true && response['data'] is List) {
      meetings.value = (response['data'] as List)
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
                          'Committee',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Spacer(),
                        if (ApiClient.isPrimary)
                          IconButton(
                            icon: const Icon(Icons.add, color: Colors.white),
                            onPressed: () => Get.to(() => const ScheduleMeetingScreen()),
                            tooltip: 'Schedule Meeting',
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '🏛️ Society committee',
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

          // ---- Capsule Tab Bar with ValueListenableBuilder (FIXED) ----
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
                return Row(
                  children: List.generate(3, (index) {
                    final labels = ['Members', 'Documents', 'Meetings'];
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
                _buildMembersTab(),
                _buildDocumentsTab(),
                _buildMeetingsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Members Tab ──────────────────────────────────────────

  Widget _buildMembersTab() {
    return Obx(() {
      if (isLoading.value && members.isEmpty) {
        return const LoadingWidget(message: 'Loading members...');
      }

      if (members.isEmpty) {
        return const EmptyStateWidget(
          icon: Icons.people_outline,
          title: 'No Members',
          subtitle: 'Committee members will appear here',
        );
      }

      return RefreshIndicator(
        onRefresh: _fetchMembers,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: members.length,
          itemBuilder: (context, index) =>
              _buildMemberCard(members[index]),
        ),
      );
    });
  }

  // ---- Member Card with left border (primary) ----
  Widget _buildMemberCard(Map<String, dynamic> member) {
    final name = member['name'] ?? 'Unknown';
    final designation = member['designation'] ?? '';
    final flat = member['flat_number'] ?? '';
    final phone = member['phone'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.primary, width: 6),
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
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.primaryLight,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (designation.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      designation,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (flat.isNotEmpty) ...[
                        const Icon(Icons.home_outlined,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          flat,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (phone.isNotEmpty) ...[
                        const Icon(Icons.phone_outlined,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          phone,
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
            if (ApiClient.isPrimary)
              IconButton(
                icon: const Icon(Icons.remove_circle_outline,
                    color: AppColors.error, size: 22),
                onPressed: () => _confirmRemoveMember(member),
                tooltip: 'Remove',
              ),
          ],
        ),
      ),
    );
  }

  void _confirmRemoveMember(Map<String, dynamic> member) {
    Get.defaultDialog(
      title: 'Remove Member',
      middleText:
      'Are you sure you want to remove ${member['name']} from the committee?',
      textConfirm: 'Remove',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.error,
      onConfirm: () async {
        Get.back();
        final response = await ApiClient.delete(
            'committee/members/${member['id']}');
        if (response['success'] == true) {
          AppHelpers.showSuccess('Member removed');
          _fetchMembers();
        } else {
          AppHelpers.showError(
              response['message'] ?? 'Failed to remove member');
        }
      },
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
          subtitle: 'Society documents will appear here',
          buttonText: ApiClient.isPrimary ? 'Upload Document' : null,
          onButtonPressed:
          ApiClient.isPrimary ? () => _showUploadDialog() : null,
        );
      }

      final grouped = _groupDocumentsByCategory(documents);

      return RefreshIndicator(
        onRefresh: _fetchDocuments,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (ApiClient.isPrimary)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: OutlinedButton.icon(
                  onPressed: _showUploadDialog,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Upload Document'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ...grouped.entries.map((entry) => _buildDocumentGroup(
                entry.key, entry.value)),
          ],
        ),
      );
    });
  }

  Map<String, List<Map<String, dynamic>>> _groupDocumentsByCategory(
      List<Map<String, dynamic>> docs) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final doc in docs) {
      final category = (doc['category'] ?? 'other').toString();
      grouped.putIfAbsent(category, () => []).add(doc);
    }
    return grouped;
  }

  String _categoryDisplayName(String category) {
    switch (category.toLowerCase()) {
      case 'rules':
        return 'Rules & Regulations';
      case 'bylaws':
        return 'Bylaws';
      case 'circular':
        return 'Circulars';
      case 'minutes':
        return 'Meeting Minutes';
      case 'financial':
        return 'Financial Documents';
      default:
        return category.capitalizeFirst ?? category;
    }
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'rules':
        return Icons.gavel;
      case 'bylaws':
        return Icons.menu_book;
      case 'circular':
        return Icons.campaign;
      case 'minutes':
        return Icons.note_alt;
      case 'financial':
        return Icons.account_balance;
      default:
        return Icons.insert_drive_file;
    }
  }

  // ---- Document Group (section header with count) ----
  Widget _buildDocumentGroup(
      String category, List<Map<String, dynamic>> docs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Icon(_categoryIcon(category),
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                _categoryDisplayName(category),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${docs.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        ...docs.map((doc) => _buildDocumentTile(doc)),
        const Divider(height: 24),
      ],
    );
  }

  // ---- Document Tile with left border (info color) ----
  Widget _buildDocumentTile(Map<String, dynamic> doc) {
    final title = doc['title'] ?? doc['file_name'] ?? 'Document';
    final uploadedAt = AppHelpers.formatDate(doc['created_at']?.toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(color: AppColors.info, width: 4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withOpacity(0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.picture_as_pdf,
              color: AppColors.error, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          uploadedAt,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.visibility_outlined,
                  size: 20, color: AppColors.info),
              onPressed: () => _viewDocument(doc),
              tooltip: 'View',
            ),
            IconButton(
              icon: const Icon(Icons.download_outlined,
                  size: 20, color: AppColors.primary),
              onPressed: () => _downloadDocument(doc),
              tooltip: 'Download',
            ),
          ],
        ),
      ),
    );
  }

  void _viewDocument(Map<String, dynamic> doc) {
    AppHelpers.showInfo('Opening document...');
  }

  void _downloadDocument(Map<String, dynamic> doc) {
    AppHelpers.showInfo('Downloading document...');
  }

  void _showUploadDialog() {
    AppHelpers.showInfo('Upload document feature coming soon');
  }

  // ─── Meetings Tab ─────────────────────────────────────────

  Widget _buildMeetingsTab() {
    return Obx(() {
      if (isLoading.value && meetings.isEmpty) {
        return const LoadingWidget(message: 'Loading meetings...');
      }

      if (meetings.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.event_outlined,
          title: 'No Meetings',
          subtitle: 'Scheduled meetings will appear here',
          buttonText: ApiClient.isPrimary ? 'Schedule Meeting' : null,
          onButtonPressed: ApiClient.isPrimary
              ? () => Get.to(() => const ScheduleMeetingScreen())
              : null,
        );
      }

      return RefreshIndicator(
        onRefresh: _fetchMeetings,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: meetings.length,
          itemBuilder: (context, index) =>
              _buildMeetingCard(meetings[index]),
        ),
      );
    });
  }

  // ---- Meeting Card with left border based on status ----
  Widget _buildMeetingCard(Map<String, dynamic> meeting) {
    final title = meeting['title'] ?? 'Meeting';
    final type = meeting['meeting_type'] ?? '';
    final date = AppHelpers.formatDateTime(meeting['meeting_date']?.toString());
    final venue = meeting['venue'] ?? '';
    final status = meeting['status'] ?? 'scheduled';

    // Left border colour based on status
    Color borderColor;
    switch (status.toLowerCase()) {
      case 'scheduled':
        borderColor = AppColors.info;
        break;
      case 'completed':
        borderColor = AppColors.success;
        break;
      case 'cancelled':
        borderColor = AppColors.error;
        break;
      default:
        borderColor = AppColors.warning;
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
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Get.to(
                () => MeetingDetailScreen(meetingId: meeting['id'])),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildTypeBadge(type),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  StatusBadge(status: status),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.calendar_today,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              if (venue.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text(
                      venue,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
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

  Widget _buildTypeBadge(String type) {
    Color bgColor;
    Color textColor;
    switch (type.toLowerCase()) {
      case 'agm':
        bgColor = AppColors.primaryLight;
        textColor = AppColors.primaryDark;
        break;
      case 'sgm':
        bgColor = const Color(0xFFE8F5E9);
        textColor = const Color(0xFF2E7D32);
        break;
      case 'emergency':
        bgColor = AppColors.rejectedBg;
        textColor = AppColors.rejectedText;
        break;
      default:
        bgColor = const Color(0xFFFFF3E0);
        textColor = const Color(0xFFE65100);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        type.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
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




