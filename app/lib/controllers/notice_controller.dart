import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/notice_model.dart';
import '../utils/helpers.dart';

class NoticeController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isPollsLoading = false.obs;
  final RxBool isVoting = false.obs;
  final RxList<NoticeModel> notices = <NoticeModel>[].obs;
  final RxList<PollModel> polls = <PollModel>[].obs;
  final Rx<NoticeModel?> selectedNotice = Rx<NoticeModel?>(null);
  final RxString selectedType = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;
  final RxInt selectedTabIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchNotices();
    fetchPolls();
  }

  Future<void> fetchNotices({String? type, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      notices.clear();
    }
    currentPage.value = page;

    final params = <String, String>{
      'page': page.toString(),
    };
    if (type != null && type != 'all') {
      params['type'] = type;
    }

    final response = await ApiClient.get('notices', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newNotices = data
            .map((e) => NoticeModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          notices.value = newNotices;
        } else {
          notices.addAll(newNotices);
        }
        hasMore.value = newNotices.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final newNotices = (data['items'] as List)
            .map((e) => NoticeModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          notices.value = newNotices;
        } else {
          notices.addAll(newNotices);
        }
        hasMore.value = newNotices.length >= 15;
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to fetch notices');
    }

    isLoading.value = false;
  }

  Future<void> fetchPolls() async {
    isPollsLoading.value = true;

    final response = await ApiClient.get('polls');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        polls.value = data
            .map((e) => PollModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    }

    isPollsLoading.value = false;
  }

  Future<void> votePoll(int pollId, int optionIndex) async {
    isVoting.value = true;

    final response = await ApiClient.post('polls/$pollId/vote', body: {
      'option_index': optionIndex,
    });

    if (response['success'] == true) {
      AppHelpers.showSuccess('Vote recorded successfully');
      await fetchPolls();
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to vote');
    }

    isVoting.value = false;
  }

  Future<void> getNoticeDetail(int id) async {
    isLoading.value = true;
    final response = await ApiClient.get('notices/$id');

    if (response['success'] == true && response['data'] != null) {
      selectedNotice.value =
          NoticeModel.fromJson(Map<String, dynamic>.from(response['data']));
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to load notice details');
    }

    isLoading.value = false;
  }

  void applyTypeFilter(String type) {
    selectedType.value = type;
    fetchNotices(type: type);
  }

  Future<void> loadMore() async {
    if (hasMore.value && !isLoading.value) {
      await fetchNotices(
        type: selectedType.value,
        page: currentPage.value + 1,
      );
    }
  }

  Future<void> refreshNotices() async {
    await fetchNotices(type: selectedType.value);
    await fetchPolls();
  }
}
