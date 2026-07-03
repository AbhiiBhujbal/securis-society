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
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Notices & Polls'),
      body: Column(
        children: [
          _buildTabBar(),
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

  Widget _buildTabBar() {
    return Container(
      color: AppColors.surface,
      child: Obx(() => Row(
            children: [
              Expanded(
                child: _tabButton('Notices', 0),
              ),
              Expanded(
                child: _tabButton('Polls', 1),
              ),
            ],
          )),
    );
  }

  Widget _tabButton(String label, int index) {
    final isSelected = controller.selectedTabIndex.value == index;
    return InkWell(
      onTap: () => controller.selectedTabIndex.value = index,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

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
          itemCount:
              controller.notices.length + (controller.hasMore.value ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == controller.notices.length) {
              controller.loadMore();
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child:
                      CircularProgressIndicator(color: AppColors.primary),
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

  Widget _buildNoticeCard(NoticeModel notice) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Get.to(() => NoticeDetailScreen(noticeId: notice.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (notice.type != null) ...[
                    _buildTypeBadge(notice.type!),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      notice.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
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
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 10),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor),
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

  Widget _buildPollCard(PollModel poll) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              poll.question,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${poll.totalVotes} vote${poll.totalVotes != 1 ? 's' : ''}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            ...poll.options.map((option) {
              if (poll.hasVoted || poll.isExpired) {
                return _buildPollResult(poll, option);
              } else {
                return _buildPollOption(poll, option);
              }
            }),
            if (poll.isExpired) ...[
              const SizedBox(height: 8),
              const Text(
                'This poll has expired',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPollOption(PollModel poll, PollOptionModel option) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Obx(() => InkWell(
            onTap: controller.isVoting.value
                ? null
                : () => controller.votePoll(poll.id, option.index),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.divider),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: AppColors.textSecondary, width: 2),
                    ),
                  ),
                  const SizedBox(width: 10),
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

  Widget _buildPollResult(PollModel poll, PollOptionModel option) {
    final percentage =
        poll.totalVotes > 0 ? (option.votes / poll.totalVotes) : 0.0;
    final isVoted = poll.userVotedOption == option.index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border.all(
            color: isVoted ? AppColors.primary : AppColors.divider,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          children: [
            FractionallySizedBox(
              widthFactor: percentage,
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: isVoted
                      ? AppColors.primary.withOpacity(0.1)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                        fontWeight:
                            isVoted ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                  Text(
                    '${(percentage * 100).round()}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isVoted
                          ? AppColors.primary
                          : AppColors.textSecondary,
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
