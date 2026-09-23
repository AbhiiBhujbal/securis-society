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
    if (notification['is_read'] != true) {
      _markRead(notification['id'], index);
    }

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

  String _getTypeEmoji(String? type) {
    switch (type) {
      case 'visitor': return '👤';
      case 'bill': return '💰';
      case 'complaint': return '⚠️';
      case 'notice': return '📢';
      case 'sos': return '🆘';
      case 'payment': return '💳';
      default: return '🔔';
    }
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
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Get.back(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Notifications',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        if (_unreadCount > 0)
                          TextButton(
                            onPressed: _markAllRead,
                            child: const Text(
                              'Mark all read',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white70,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '🔔 Stay updated',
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

          // ---- Notification List ----
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _notifications.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_off_outlined, size: 64, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text(
                    'No notifications yet',
                    style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
                  ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _fetchNotifications,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _notifications.length,
                itemBuilder: (context, index) {
                  final n = _notifications[index];
                  final isRead = n['is_read'] == true;
                  final color = _getNotificationColor(n['type']);
                  final emoji = _getTypeEmoji(n['type']);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isRead ? Colors.white : AppColors.primaryLight.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border(
                        left: BorderSide(color: color, width: 6),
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
                      onTap: () => _onNotificationTap(n, index),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  emoji,
                                  style: const TextStyle(fontSize: 22),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    n['title'] ?? 'Notification',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: isRead ? FontWeight.w400 : FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (n['body'] != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      n['body'],
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 4),
                                  Text(
                                    AppHelpers.formatDate(n['created_at']),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textHint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!isRead)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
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












