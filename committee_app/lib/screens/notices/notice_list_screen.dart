import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class NoticeListScreen extends StatefulWidget {
  const NoticeListScreen({super.key});

  @override
  State<NoticeListScreen> createState() => _NoticeListScreenState();
}

class _NoticeListScreenState extends State<NoticeListScreen> {
  bool _isLoading = true;
  List<dynamic> _notices = [];

  // ✅ Helper method to capitalize first letter
  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  void initState() {
    super.initState();
    _loadNotices();
  }

  Future<void> _loadNotices() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/notices');
      if (!mounted) return;
      setState(() => _notices = response['data'] ?? []);
    } catch (e) {
      if (!mounted) return;
      AppHelpers.showError('Failed to load notices');
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteNotice(dynamic id) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete Notice'),
        content: const Text('Are you sure you want to delete this notice?'),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child:
            const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final response = await ApiClient.delete('committee/notices/$id');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Notice deleted');
        await _loadNotices();
      }
    } catch (e) {
      AppHelpers.showError('Failed to delete notice');
    }
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'urgent':
        return AppColors.error;
      case 'important':
        return AppColors.warning;
      case 'event':
        return AppColors.secondary;
      case 'maintenance':
        return AppColors.info;
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notices'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Get.toNamed('/notices/create'); // ✅ FIXED ROUTE
          if (mounted) _loadNotices();
        },
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notices.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.campaign_outlined,
                size: 56, color: AppColors.textHint),
            SizedBox(height: 12),
            Text('No notices yet',
                style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadNotices,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _notices.length,
          itemBuilder: (_, i) => _buildNoticeTile(_notices[i]),
        ),
      ),
    );
  }

  Widget _buildNoticeTile(Map<String, dynamic> notice) {
    final type = notice['type'] ?? 'general';
    final typeColor = _getTypeColor(type);

    // ✅ FIX: manually capitalize type using helper
    final displayType = _capitalize(type);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
        border: Border(left: BorderSide(color: typeColor, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
            child: Row(
              children: [
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: typeColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    displayType, // ✅ FIXED
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: typeColor,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  AppHelpers.formatDate(notice['created_at']),
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textHint),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'edit') {
                      Get.toNamed('/notices/create', arguments: notice)
                          ?.then((_) {
                        if (mounted) _loadNotices();
                      });
                    } else if (val == 'delete') {
                      _deleteNotice(notice['id']);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notice['title'] ?? 'Untitled',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  notice['content'] ?? '',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                if (notice['attachment_url'] != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.attach_file,
                          size: 14, color: AppColors.textHint),
                      const SizedBox(width: 4),
                      Text(
                        'Attachment',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.accent),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}