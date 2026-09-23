import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/notice_controller.dart';
import '../../models/notice_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import 'notice_detail_screen.dart';

class NoticeListScreen extends StatelessWidget {
  NoticeListScreen({super.key});

  final controller = Get.put(NoticeController());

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
                            'Notices & Polls',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '📢 Stay informed',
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

          // ---- Tab Bar (capsule style) ----
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Obx(() => Row(
              children: [
                Expanded(
                  child: _tabButton(
                    label: 'Notices',
                    index: 0,
                    icon: Icons.notifications_active_rounded,
                  ),
                ),
                Expanded(
                  child: _tabButton(
                    label: 'Polls',
                    index: 1,
                    icon: Icons.poll_rounded,
                  ),
                ),
              ],
            )),
          ),

          // ---- Content ----
          Expanded(
            child: Obx(() {
              if (controller.selectedTabIndex.value == 0) {
                return _buildNoticesTab();
              } else {
                return _buildPollsTab();
              }
            }),
          ),
        ],
      ),
    );
  }

  // ---- Tab Button with capsule style ----
  Widget _tabButton({
    required String label,
    required int index,
    required IconData icon,
  }) {
    final isSelected = controller.selectedTabIndex.value == index;
    return GestureDetector(
      onTap: () => controller.selectedTabIndex.value = index,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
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
              : Border.all(color: Colors.grey.shade300, width: 1),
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
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : AppColors.textSecondary,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Notices Tab ----
  Widget _buildNoticesTab() {
    return Obx(() {
      if (controller.isLoading.value && controller.notices.isEmpty) {
        return const LoadingWidget(message: 'Loading notices...');
      }

      if (controller.notices.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.notifications_none,
          title: 'No Notices',
          subtitle: 'Society notices will appear here',
          buttonText: 'Refresh',
          onButtonPressed: () => controller.refreshNotices(),
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.refreshNotices(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.notices.length + (controller.hasMore.value ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == controller.notices.length) {
              controller.loadMore();
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }

            final notice = controller.notices[index];
            return _buildNoticeCard(notice);
          },
        ),
      );
    });
  }

  // ---- Notice Card with left border ----
  Widget _buildNoticeCard(NoticeModel notice) {
    // Determine border color based on type
    Color borderColor;
    switch (notice.type?.toLowerCase()) {
      case 'urgent':
      case 'emergency':
        borderColor = AppColors.error;
        break;
      case 'event':
        borderColor = const Color(0xFF283593);
        break;
      case 'maintenance':
        borderColor = AppColors.warning;
        break;
      default:
        borderColor = AppColors.primary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: borderColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Get.to(() => NoticeDetailScreen(noticeId: notice.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (notice.type != null) ...[
                    _buildTypeBadge(notice.type!),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      notice.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (notice.content != null && notice.content!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  notice.content!,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (notice.postedByName != null)
                    Row(
                      children: [
                        const Icon(Icons.person_outline,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          notice.postedByName!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  Text(
                    AppHelpers.timeAgo(notice.createdAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- Type Badge (pill) ----
  Widget _buildTypeBadge(String type) {
    Color bgColor;
    Color textColor;
    IconData icon;

    switch (type.toLowerCase()) {
      case 'urgent':
      case 'emergency':
        bgColor = AppColors.rejectedBg;
        textColor = AppColors.rejectedText;
        icon = Icons.warning_amber_rounded;
        break;
      case 'event':
        bgColor = const Color(0xFFE8EAF6);
        textColor = const Color(0xFF283593);
        icon = Icons.event_available;
        break;
      case 'maintenance':
        bgColor = AppColors.pendingBg;
        textColor = AppColors.pendingText;
        icon = Icons.build_rounded;
        break;
      default:
        bgColor = const Color(0xFFE3F2FD);
        textColor = const Color(0xFF1565C0);
        icon = Icons.info_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            type.capitalizeFirst ?? type,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // ---- Polls Tab ----
  Widget _buildPollsTab() {
    return Obx(() {
      if (controller.isPollsLoading.value && controller.polls.isEmpty) {
        return const LoadingWidget(message: 'Loading polls...');
      }

      if (controller.polls.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.poll_outlined,
          title: 'No Polls',
          subtitle: 'Society polls will appear here',
          buttonText: 'Refresh',
          onButtonPressed: () => controller.fetchPolls(),
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.fetchPolls(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.polls.length,
          itemBuilder: (context, index) {
            final poll = controller.polls[index];
            return _buildPollCard(poll);
          },
        ),
      );
    });
  }

  // ---- Poll Card (with left border based on status) ----
  Widget _buildPollCard(PollModel poll) {
    final borderColor = poll.isExpired ? AppColors.textHint : AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: borderColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.poll_rounded, color: AppColors.primary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    poll.question,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${poll.totalVotes} vote${poll.totalVotes != 1 ? 's' : ''}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            ...poll.options.map((option) {
              if (poll.hasVoted || poll.isExpired) {
                return _buildPollResult(poll, option);
              } else {
                return _buildPollOption(poll, option);
              }
            }),
            if (poll.isExpired) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'This poll has expired',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ---- Poll Option (unvoted) ----
  Widget _buildPollOption(PollModel poll, PollOptionModel option) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Obx(() => InkWell(
        onTap: controller.isVoting.value
            ? null
            : () => controller.votePoll(poll.id, option.index),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            border: Border.all(color: AppColors.divider),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.textSecondary,
                    width: 2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option.text,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      )),
    );
  }

  // ---- Poll Result (voted/expired) ----
  Widget _buildPollResult(PollModel poll, PollOptionModel option) {
    final percentage = poll.totalVotes > 0 ? (option.votes / poll.totalVotes) : 0.0;
    final isVoted = poll.userVotedOption == option.index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isVoted ? AppColors.primary : AppColors.divider,
            width: isVoted ? 1.5 : 1,
          ),
        ),
        child: Stack(
          children: [
            FractionallySizedBox(
              widthFactor: percentage,
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: isVoted
                      ? AppColors.primary.withOpacity(0.12)
                      : AppColors.primary.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  if (isVoted) ...[
                    const Icon(Icons.check_circle,
                        size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      option.text,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        fontWeight: isVoted ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                  Text(
                    '${(percentage * 100).round()}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isVoted ? AppColors.primary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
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



