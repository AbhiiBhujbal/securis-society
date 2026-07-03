import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/notice_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';

class NoticeDetailScreen extends StatefulWidget {
  final int noticeId;

  const NoticeDetailScreen({super.key, required this.noticeId});

  @override
  State<NoticeDetailScreen> createState() => _NoticeDetailScreenState();
}

class _NoticeDetailScreenState extends State<NoticeDetailScreen> {
  late final NoticeController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<NoticeController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.getNoticeDetail(widget.noticeId);
    });
  }

  int get noticeId => widget.noticeId;

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Notice Details'),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const LoadingWidget(message: 'Loading notice...');
        }

        final notice = controller.selectedNotice.value;
        if (notice == null) {
          return const Center(
            child: Text('Notice not found',
                style: TextStyle(color: AppColors.textSecondary)),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(notice),
              const SizedBox(height: 16),
              _buildContent(notice),
              const SizedBox(height: 16),
              _buildFooter(notice),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildHeader(dynamic notice) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (notice.type != null) ...[
              _buildTypeBadge(notice.type!),
              const SizedBox(height: 12),
            ],
            Text(
              notice.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (notice.postedByName != null) ...[
                  const Icon(Icons.person_outline,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    notice.postedByName!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
                const Icon(Icons.access_time,
                    size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  AppHelpers.formatDateTime(notice.createdAt),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            if (notice.expiresAt != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.event_busy,
                    size: 16,
                    color: notice.isExpired
                        ? AppColors.error
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    notice.isExpired
                        ? 'Expired on ${AppHelpers.formatDate(notice.expiresAt)}'
                        : 'Expires on ${AppHelpers.formatDate(notice.expiresAt)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: notice.isExpired
                          ? AppColors.error
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTypeBadge(String type) {
    Color bgColor;
    Color textColor;
    IconData icon;

    switch (type.toLowerCase()) {
      case 'urgent':
      case 'emergency':
        bgColor = AppColors.rejectedBg;
        textColor = AppColors.rejectedText;
        icon = Icons.warning_amber;
        break;
      case 'event':
        bgColor = const Color(0xFFE8EAF6);
        textColor = const Color(0xFF283593);
        icon = Icons.event;
        break;
      case 'maintenance':
        bgColor = AppColors.pendingBg;
        textColor = AppColors.pendingText;
        icon = Icons.build_outlined;
        break;
      default:
        bgColor = const Color(0xFFE3F2FD);
        textColor = const Color(0xFF1565C0);
        icon = Icons.info_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            type.capitalizeFirst ?? type,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(dynamic notice) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: Text(
            notice.content ?? 'No content available',
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.textPrimary,
              height: 1.6,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(dynamic notice) {
    return Center(
      child: Text(
        'Notice #${notice.id}',
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.textHint,
        ),
      ),
    );
  }
}
