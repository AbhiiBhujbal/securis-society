import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../models/notice_model.dart';
import '../utils/helpers.dart';

class NoticeController extends GetxController {
  // Notices
  final notices = <NoticeModel>[].obs;
  final noticeDetail = Rxn<NoticeModel>();

  // Polls
  final polls = <PollModel>[].obs;
  final pollDetail = Rxn<PollModel>();

  // Notice form
  final titleController = TextEditingController();
  final contentController = TextEditingController();
  final noticeType = 'general'.obs;
  final expiresAtController = TextEditingController();

  // Poll form
  final pollQuestionController = TextEditingController();
  final pollOptions = <TextEditingController>[
    TextEditingController(),
    TextEditingController(),
  ].obs;
  final pollExpiresAtController = TextEditingController();

  // State
  final isLoading = false.obs;
  final isPollLoading = false.obs;

  // Pagination
  final currentPage = 1.obs;
  final totalPages = 1.obs;
  final hasMore = true.obs;

  static const List<String> noticeTypes = [
    'general',
    'maintenance',
    'emergency',
    'event',
    'rule',
  ];

  @override
  void onInit() {
    super.onInit();
    fetchNotices();
    fetchPolls();
  }

  @override
  void onClose() {
    titleController.dispose();
    contentController.dispose();
    expiresAtController.dispose();
    pollQuestionController.dispose();
    for (final c in pollOptions) {
      c.dispose();
    }
    pollExpiresAtController.dispose();
    super.onClose();
  }

  // Fetch notices
  Future<void> fetchNotices({bool refresh = false}) async {
    if (refresh) {
      currentPage.value = 1;
      notices.clear();
    }

    isLoading.value = true;
    try {
      final params = <String, String>{
        'page': currentPage.value.toString(),
        'limit': '20',
      };

      final response = await ApiClient.get(
        '${ApiConfig.notices}/list',
        params: params,
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final list = data is List ? data : data['notices'] ?? [];
        final items = (list as List)
            .map((e) => NoticeModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (refresh || currentPage.value == 1) {
          notices.value = items;
        } else {
          notices.addAll(items);
        }

        totalPages.value = data is Map ? (data['total_pages'] ?? 1) : 1;
        hasMore.value = currentPage.value < totalPages.value;
      }
    } catch (e) {
      AppHelpers.showError('Failed to fetch notices');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || isLoading.value) return;
    currentPage.value++;
    await fetchNotices();
  }

  // Create notice
  Future<bool> createNotice() async {
    final title = titleController.text.trim();
    final content = contentController.text.trim();

    if (title.isEmpty) {
      AppHelpers.showError('Please enter a title');
      return false;
    }
    if (content.isEmpty) {
      AppHelpers.showError('Please enter notice content');
      return false;
    }

    isLoading.value = true;
    try {
      final body = <String, dynamic>{
        'title': title,
        'content': content,
        'type': noticeType.value,
      };

      if (expiresAtController.text.isNotEmpty) {
        body['expires_at'] = expiresAtController.text.trim();
      }

      final response = await ApiClient.post(
        '${ApiConfig.notices}/create',
        body: body,
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Notice published successfully');
        _clearNoticeForm();
        fetchNotices(refresh: true);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to publish notice');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Update notice
  Future<bool> updateNotice(int noticeId) async {
    final title = titleController.text.trim();
    final content = contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      AppHelpers.showError('Title and content are required');
      return false;
    }

    isLoading.value = true;
    try {
      final body = <String, dynamic>{
        'title': title,
        'content': content,
        'type': noticeType.value,
      };

      if (expiresAtController.text.isNotEmpty) {
        body['expires_at'] = expiresAtController.text.trim();
      }

      final response = await ApiClient.put(
        '${ApiConfig.notices}/$noticeId',
        body: body,
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Notice updated');
        _clearNoticeForm();
        fetchNotices(refresh: true);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to update notice');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Delete notice
  Future<bool> deleteNotice(int noticeId) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.delete(
        '${ApiConfig.notices}/$noticeId',
      );

      if (response['success'] == true) {
        notices.removeWhere((n) => n.id == noticeId);
        AppHelpers.showSuccess('Notice deleted');
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to delete notice');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Populate form for editing
  void populateNoticeForm(NoticeModel notice) {
    titleController.text = notice.title;
    contentController.text = notice.content ?? '';
    noticeType.value = notice.type ?? 'general';
    expiresAtController.text = notice.expiresAt ?? '';
  }

  // -------- POLLS --------

  // Fetch polls
  Future<void> fetchPolls() async {
    isPollLoading.value = true;
    try {
      final response = await ApiClient.get('${ApiConfig.polls}/list');

      if (response['success'] == true && response['data'] != null) {
        final list = response['data'] is List
            ? response['data']
            : response['data']['polls'] ?? [];
        polls.value = (list as List)
            .map((e) => PollModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      // Silently fail
    } finally {
      isPollLoading.value = false;
    }
  }

  // Create poll
  Future<bool> createPoll() async {
    final question = pollQuestionController.text.trim();
    if (question.isEmpty) {
      AppHelpers.showError('Please enter a poll question');
      return false;
    }

    final options = pollOptions
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    if (options.length < 2) {
      AppHelpers.showError('Please provide at least 2 options');
      return false;
    }

    isPollLoading.value = true;
    try {
      final body = <String, dynamic>{
        'question': question,
        'options': options,
      };

      if (pollExpiresAtController.text.isNotEmpty) {
        body['expires_at'] = pollExpiresAtController.text.trim();
      }

      final response = await ApiClient.post(
        '${ApiConfig.polls}/create',
        body: body,
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Poll created successfully');
        _clearPollForm();
        fetchPolls();
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to create poll');
        return false;
      }
    } finally {
      isPollLoading.value = false;
    }
  }

  // Delete poll
  Future<bool> deletePoll(int pollId) async {
    isPollLoading.value = true;
    try {
      final response = await ApiClient.delete('${ApiConfig.polls}/$pollId');

      if (response['success'] == true) {
        polls.removeWhere((p) => p.id == pollId);
        AppHelpers.showSuccess('Poll deleted');
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to delete poll');
        return false;
      }
    } finally {
      isPollLoading.value = false;
    }
  }

  // Get poll results
  Future<PollModel?> getPollResults(int pollId) async {
    try {
      final response = await ApiClient.get('${ApiConfig.polls}/$pollId/results');
      if (response['success'] == true && response['data'] != null) {
        return PollModel.fromJson(Map<String, dynamic>.from(response['data']));
      }
    } catch (e) {
      AppHelpers.showError('Failed to load poll results');
    }
    return null;
  }

  // Poll option management
  void addPollOption() {
    if (pollOptions.length < 6) {
      pollOptions.add(TextEditingController());
    }
  }

  void removePollOption(int index) {
    if (pollOptions.length > 2) {
      pollOptions[index].dispose();
      pollOptions.removeAt(index);
    }
  }

  // Form helpers
  void _clearNoticeForm() {
    titleController.clear();
    contentController.clear();
    noticeType.value = 'general';
    expiresAtController.clear();
  }

  void _clearPollForm() {
    pollQuestionController.clear();
    for (final c in pollOptions) {
      c.dispose();
    }
    pollOptions.value = [
      TextEditingController(),
      TextEditingController(),
    ];
    pollExpiresAtController.clear();
  }
}
