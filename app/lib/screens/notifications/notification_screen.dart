import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    setState(() => _isLoading = true);
    final response = await ApiClient.get('notifications', params: {'limit': '50'});
    if (response['success'] == true) {
      final data = response['data'];
      final list = data is Map ? (data['notifications'] ?? []) : (data is List ? data : []);
      _notifications = (list as List).map((e) => Map<String, dynamic>.from(e)).toList();
      _unreadCount = _notifications.where((n) => n['is_read'] != true).length;
    }
    setState(() => _isLoading = false);
  }

  Future<void> _markRead(int id, int index) async {
    await ApiClient.put('notifications/$id');
    setState(() {
      _notifications[index]['is_read'] = true;
      _unreadCount = _notifications.where((n) => n['is_read'] != true).length;
    });
  }

  Future<void> _markAllRead() async {
    await ApiClient.put('notifications/read-all');
    setState(() {
      for (var n in _notifications) {
        n['is_read'] = true;
      }
      _unreadCount = 0;
    });
    AppHelpers.showSuccess('All notifications marked as read');
  }

  void _onNotificationTap(Map<String, dynamic> notification, int index) {
    // Mark as read
    if (notification['is_read'] != true) {
      _markRead(notification['id'], index);
    }

    // Navigate based on type
    final refType = notification['reference_type'];
    final refId = notification['reference_id'];
    if (refType == 'visitor' && refId != null) {
      Get.toNamed('/visitors/detail', arguments: refId);
    } else if (refType == 'bill' && refId != null) {
      Get.toNamed('/bills/detail', arguments: refId);
    } else if (refType == 'complaint' && refId != null) {
      Get.toNamed('/complaints/detail', arguments: refId);
    } else if (refType == 'notice' && refId != null) {
      Get.toNamed('/notices/detail', arguments: refId);
    }
  }

  IconData _getNotificationIcon(String? type) {
    switch (type) {
      case 'visitor': return Icons.person_outline;
      case 'bill': return Icons.receipt_long;
      case 'complaint': return Icons.report_problem_outlined;
      case 'notice': return Icons.campaign_outlined;
      case 'sos': return Icons.emergency;
      case 'payment': return Icons.payment;
      default: return Icons.notifications_outlined;
    }
  }

  Color _getNotificationColor(String? type) {
    switch (type) {
      case 'visitor': return AppColors.info;
      case 'bill': return AppColors.warning;
      case 'complaint': return AppColors.error;
      case 'notice': return AppColors.primary;
      case 'sos': return Colors.red;
      case 'payment': return AppColors.success;
      default: return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        title: 'Notifications',
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Mark all read', style: TextStyle(fontSize: 13)),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_off_outlined, size: 64, color: AppColors.textHint),
                      const SizedBox(height: 16),
                      Text('No notifications yet',
                          style: TextStyle(fontSize: 16, color: AppColors.textSecondary)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchNotifications,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _notifications.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) {
                      final n = _notifications[index];
                      final isRead = n['is_read'] == true;
                      final iconColor = _getNotificationColor(n['type']);

                      return ListTile(
                        onTap: () => _onNotificationTap(n, index),
                        tileColor: isRead ? null : AppColors.primaryLight.withOpacity(0.3),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: iconColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(_getNotificationIcon(n['type']), color: iconColor, size: 22),
                        ),
                        title: Text(
                          n['title'] ?? 'Notification',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isRead ? FontWeight.w400 : FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (n['body'] != null)
                              Text(
                                n['body'],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              AppHelpers.formatDate(n['created_at']),
                              style: TextStyle(fontSize: 11, color: AppColors.textHint),
                            ),
                          ],
                        ),
                        trailing: !isRead
                            ? Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              )
                            : null,
                      );
                    },
                  ),
                ),
    );
  }
}
