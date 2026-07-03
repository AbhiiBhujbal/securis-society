import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/chat_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import 'chat_screen.dart';
import 'create_group_screen.dart';

class ChatListScreen extends StatelessWidget {
  ChatListScreen({super.key});

  final controller = Get.put(ChatController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Community Chat"),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_add),
            onPressed: () {
              debugPrint("Button Pressed");
              Get.to(() => const CreateGroupScreen());
            },
          ),
        ],

      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.groups.isEmpty) {
          return const LoadingWidget(message: 'Loading chats...');
        }

        if (controller.groups.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.chat_bubble_outline,
            title: 'No Chat Groups',
            subtitle: 'Create a group to start chatting',
            buttonText: 'Create Group',
            onButtonPressed: () => Get.to(() => CreateGroupScreen()),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.refreshGroups(),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: controller.groups.length,
            separatorBuilder: (_, __) => const Divider(
              height: 1,
              indent: 76,
              color: AppColors.divider,
            ),
            itemBuilder: (context, index) {
              final group = controller.groups[index];
              return _buildGroupTile(group);
            },
          ),
        );
      }),
    );
  }

  Widget _buildGroupTile(dynamic group) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      onTap: () {
        controller.selectedGroup.value = group;
        Get.to(() => ChatScreen(group: group));
      },
      leading: CircleAvatar(
        radius: 26,
        backgroundColor: AppColors.primaryLight,
        child: Text(
          (group.name.isNotEmpty ? group.name[0] : 'G').toUpperCase(),
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              group.name,
              style: TextStyle(
                fontWeight: group.unreadCount > 0
                    ? FontWeight.w700
                    : FontWeight.w600,
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (group.isMuted)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(
                Icons.volume_off,
                size: 16,
                color: AppColors.textHint,
              ),
            ),
        ],
      ),
      subtitle: group.lastMessage != null
          ? Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                group.lastMessage!,
                style: TextStyle(
                  fontSize: 13,
                  color: group.unreadCount > 0
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontWeight: group.unreadCount > 0
                      ? FontWeight.w500
                      : FontWeight.normal,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            )
          : null,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (group.lastMessageAt != null)
            Text(
              AppHelpers.timeAgo(group.lastMessageAt),
              style: TextStyle(
                fontSize: 11,
                color: group.unreadCount > 0
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
            ),
          const SizedBox(height: 6),
          if (group.unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                group.unreadCount > 99 ? '99+' : group.unreadCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
