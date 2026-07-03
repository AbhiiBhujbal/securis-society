import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../models/digital_key_model.dart';
import '../utils/helpers.dart';

class AccessController extends GetxController {
  final myKeys = <DigitalKeyModel>[].obs;
  final accessPoints = <Map<String, dynamic>>[].obs;
  final accessLogs = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final isGenerating = false.obs;
  final isVerifying = false.obs;

  // Pagination
  final currentPage = 1.obs;
  final hasMoreLogs = true.obs;
  final isLoadingMore = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchMyKeys();
    fetchAccessPoints();
  }

  // ─── Fetch My Keys ──────────────────────────────────────
  Future<void> fetchMyKeys() async {
    isLoading.value = true;

    final response = await ApiClient.get('${ApiConfig.access}/my-keys');

    isLoading.value = false;

    if (response['success'] == true) {
      final data = response['data'];
      // API may return data as a List directly or as {"keys": [...]}
      final list = (data is List) ? data : (data is Map ? data['keys'] : null);
      if (list != null && list is List) {
        myKeys.value = list
            .map<DigitalKeyModel>(
                (e) => DigitalKeyModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        myKeys.value = [];
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to load keys');
    }
  }

  // ─── Generate Key ───────────────────────────────────────
  Future<DigitalKeyModel?> generateKey({
    required int accessPointId,
    required String keyType,
    int validHours = 24,
    int maxUses = 0,
    String? label,
  }) async {
    isGenerating.value = true;

    final body = <String, dynamic>{
      'access_point_id': accessPointId,
      'key_type': keyType,
      'valid_hours': validHours,
      'max_uses': maxUses,
    };
    if (label != null && label.trim().isNotEmpty) {
      body['label'] = label.trim();
    }

    final response =
        await ApiClient.post('${ApiConfig.access}/generate-key', body: body);

    isGenerating.value = false;

    if (response['success'] == true) {
      final keyData = response['data']?['key'];
      if (keyData != null) {
        final newKey =
            DigitalKeyModel.fromJson(Map<String, dynamic>.from(keyData));
        myKeys.insert(0, newKey);
        AppHelpers.showSuccess('Key generated successfully');
        return newKey;
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to generate key');
    }
    return null;
  }

  // ─── Verify Access ──────────────────────────────────────
  Future<Map<String, dynamic>> verifyAccess(
    String code,
    int accessPointId,
    String direction,
  ) async {
    isVerifying.value = true;

    final response =
        await ApiClient.post('${ApiConfig.access}/verify', body: {
      'code': code,
      'access_point_id': accessPointId,
      'direction': direction,
    });

    isVerifying.value = false;

    return response;
  }

  // ─── Fetch Access Logs ──────────────────────────────────
  Future<void> fetchAccessLogs({int page = 1, String? date}) async {
    if (page == 1) {
      isLoading.value = true;
      accessLogs.clear();
      currentPage.value = 1;
      hasMoreLogs.value = true;
    } else {
      isLoadingMore.value = true;
    }

    final params = <String, String>{
      'page': page.toString(),
    };
    if (date != null && date.isNotEmpty) {
      params['date'] = date;
    }

    final response =
        await ApiClient.get('${ApiConfig.access}/logs', params: params);

    isLoading.value = false;
    isLoadingMore.value = false;

    if (response['success'] == true) {
      final list = response['data']?['logs'];
      if (list != null && list is List) {
        final newLogs = list
            .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
            .toList();

        if (page == 1) {
          accessLogs.value = newLogs;
        } else {
          accessLogs.addAll(newLogs);
        }

        currentPage.value = page;
        hasMoreLogs.value = newLogs.length >= 20;
      } else {
        hasMoreLogs.value = false;
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to load access logs');
    }
  }

  // ─── Load More Logs ─────────────────────────────────────
  Future<void> loadMoreLogs({String? date}) async {
    if (!hasMoreLogs.value || isLoadingMore.value) return;
    await fetchAccessLogs(page: currentPage.value + 1, date: date);
  }

  // ─── Fetch Access Points ────────────────────────────────
  Future<void> fetchAccessPoints() async {
    final response = await ApiClient.get('${ApiConfig.access}/points');

    if (response['success'] == true) {
      final data = response['data'];
      final list = (data is List) ? data : (data is Map ? data['access_points'] : null);
      if (list != null && list is List) {
        accessPoints.value = list
            .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        accessPoints.value = [];
      }
    }
  }

  // ─── Revoke Key ─────────────────────────────────────────
  Future<void> revokeKey(int keyId) async {
    final response =
        await ApiClient.put('${ApiConfig.access}/keys/$keyId/revoke');

    if (response['success'] == true) {
      myKeys.removeWhere((k) => k.id == keyId);
      AppHelpers.showSuccess('Key revoked successfully');
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to revoke key');
    }
  }
}
