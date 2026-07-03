import 'dart:async';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/chat_model.dart';
import '../utils/helpers.dart';

class ChatController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isMessagesLoading = false.obs;
  final RxBool isSending = false.obs;
  final RxBool isCreating = false.obs;
  final RxList<ChatGroupModel> groups = <ChatGroupModel>[].obs;
  final RxList<ChatMessageModel> messages = <ChatMessageModel>[].obs;
  final RxList<ChatMemberModel> members = <ChatMemberModel>[].obs;
  final Rx<ChatGroupModel?> selectedGroup = Rx<ChatGroupModel?>(null);
  final Rx<ChatMessageModel?> replyingTo = Rx<ChatMessageModel?>(null);
  Timer? _pollTimer;

  @override
  void onInit() {
    super.onInit();
    fetchGroups();
  }

  @override
  void onClose() {
    _pollTimer?.cancel();
    super.onClose();
  }

  Future<void> fetchGroups() async {
    isLoading.value = true;
    final response = await ApiClient.get('chat/groups');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        groups.value = data
            .map((e) =>
                ChatGroupModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    }
    isLoading.value = false;
  }

  Future<void> fetchMessages(int groupId) async {
    isMessagesLoading.value = true;
    final response = await ApiClient.get('chat/groups/$groupId/messages');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        messages.value = data
            .map((e) =>
                ChatMessageModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    }
    isMessagesLoading.value = false;
  }

  void startPolling(int groupId) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      fetchMessages(groupId);
    });
  }

  void stopPolling() {
    _pollTimer?.cancel();
  }

  Future<void> fetchMembers(int groupId) async {
    final response = await ApiClient.get('chat/groups/$groupId/members');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        members.value = data
            .map((e) =>
                ChatMemberModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    }
  }

  Future<bool> sendMessage({
    required int groupId,
    required String content,
    String messageType = 'text',
    int? replyTo,
  }) async {
    isSending.value = true;

    final body = <String, dynamic>{
      'group_id': groupId,
      'content': content,
      'message_type': messageType,
    };
    if (replyTo != null) body['reply_to'] = replyTo;

    final response = await ApiClient.post('chat/groups/$groupId/messages',
        body: body);

    isSending.value = false;

    if (response['success'] == true) {
      replyingTo.value = null;
      fetchMessages(groupId);
      fetchGroups();
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to send message');
      return false;
    }
  }

  Future<bool> deleteMessage(int groupId, int messageId) async {
    final response =
        await ApiClient.delete('chat/groups/$groupId/messages/$messageId');

    if (response['success'] == true) {
      fetchMessages(groupId);
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to delete message');
      return false;
    }
  }

  Future<bool> createGroup({
    required String name,
    required List<int> memberIds,
  }) async {
    isCreating.value = true;

    final response = await ApiClient.post('chat/groups', body: {
      'name': name,
      'member_ids': memberIds,
    });

    isCreating.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Group created successfully');
      fetchGroups();
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to create group');
      return false;
    }
  }

  Future<void> toggleMute(int groupId) async {
    final response = await ApiClient.post('chat/groups/$groupId/mute');

    if (response['success'] == true) {
      fetchGroups();
    }
  }

  Future<void> markAsRead(int groupId) async {
    await ApiClient.post('chat/groups/$groupId/read');
    // Update local unread count
    final index = groups.indexWhere((g) => g.id == groupId);
    if (index != -1) {
      final group = groups[index];
      groups[index] = ChatGroupModel.fromJson({
        ...group.toJson(),
        'unread_count': 0,
      });
    }
  }

  Future<bool> addMembers(int groupId, List<int> userIds) async {
    final response = await ApiClient.post(
      'chat/groups/$groupId/members',
      body: {'user_ids': userIds},
    );

    if (response['success'] == true) {
      AppHelpers.showSuccess('Members added successfully');
      fetchMembers(groupId);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to add members');
      return false;
    }
  }

  Future<bool> removeMember(int groupId, int userId) async {
    final response =
        await ApiClient.delete('chat/groups/$groupId/members/$userId');

    if (response['success'] == true) {
      members.removeWhere((m) => m.userId == userId);
      AppHelpers.showSuccess('Member removed');
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to remove member');
      return false;
    }
  }

  Future<void> refreshGroups() async {
    await fetchGroups();
  }

  void setReplyTo(ChatMessageModel? message) {
    replyingTo.value = message;
  }
}
