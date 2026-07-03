import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../services/tuya_service.dart';
import '../utils/helpers.dart';

class TuyaDeviceController extends GetxController {
  final isLoading = false.obs;
  final devices = <Map<String, dynamic>>[].obs;
  final tuyaReady = false.obs;

  @override
  void onInit() {
    super.onInit();
    _initTuya();
  }

  // ─── Initialize Tuya ────────────────────────────────────
  Future<void> _initTuya() async {
    final ok = await TuyaService.silentLogin();
    tuyaReady.value = ok;
    if (ok) fetchDevices();
  }

  // ─── Fetch Devices ──────────────────────────────────────
  Future<void> fetchDevices() async {
    isLoading.value = true;

    final response = await ApiClient.get(ApiConfig.tuyaMyDevices);

    isLoading.value = false;

    if (response['success'] == true) {
      final data = response['data'];
      // API may return data as a List directly or as {"devices": [...]}
      final list = (data is List) ? data : (data is Map ? data['devices'] : null);
      if (list != null && list is List) {
        devices.value = list
            .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        devices.value = [];
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to load devices');
    }
  }

  // ─── Bind Device ────────────────────────────────────────
  Future<bool> bindDevice({
    required String tuyaDeviceId,
    required int tuyaHomeId,
    String? name,
    String? location,
    int? accessPointId,
    bool isCommon = false,
    int? flatId,
    String deviceCategory = 'lock',
  }) async {
    isLoading.value = true;

    // First check if device is already bound
    final checkResponse = await ApiClient.get(
      ApiConfig.tuyaCheckDevice,
      params: {'tuya_device_id': tuyaDeviceId},
    );

    if (checkResponse['success'] == true &&
        checkResponse['data']?['bound'] == true) {
      isLoading.value = false;
      AppHelpers.showError('This device is already bound');
      return false;
    }

    // Bind the device
    final body = <String, dynamic>{
      'tuya_device_id': tuyaDeviceId,
      'tuya_home_id': tuyaHomeId,
      'device_category': deviceCategory,
      'is_common': isCommon,
    };
    if (name != null && name.trim().isNotEmpty) body['name'] = name.trim();
    if (location != null && location.trim().isNotEmpty) {
      body['location'] = location.trim();
    }
    if (accessPointId != null) body['access_point_id'] = accessPointId;
    if (flatId != null) body['flat_id'] = flatId;

    final response =
        await ApiClient.post(ApiConfig.tuyaBindDevice, body: body);

    isLoading.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Device bound successfully');
      await fetchDevices();
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to bind device');
      return false;
    }
  }

  // ─── Unbind Device ──────────────────────────────────────
  Future<bool> unbindDevice(int accessPointId) async {
    isLoading.value = true;

    final response = await ApiClient.post(
      ApiConfig.tuyaUnbindDevice,
      body: {'access_point_id': accessPointId},
    );

    isLoading.value = false;

    if (response['success'] == true) {
      devices.removeWhere((d) => d['access_point_id'] == accessPointId);
      AppHelpers.showSuccess('Device unbound successfully');
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to unbind device');
      return false;
    }
  }

  // ─── Log Action (fire-and-forget) ───────────────────────
  Future<void> logAction({
    required int accessPointId,
    required String accessType,
    String direction = 'entry',
    String status = 'granted',
    String? notes,
  }) async {
    final body = <String, dynamic>{
      'access_point_id': accessPointId,
      'access_type': accessType,
      'direction': direction,
      'status': status,
    };
    if (notes != null && notes.trim().isNotEmpty) {
      body['notes'] = notes.trim();
    }

    // Fire-and-forget — don't block the UI
    ApiClient.post(ApiConfig.tuyaLogAction, body: body).then((response) {
      if (response['success'] != true) {
        debugPrint('TuyaDeviceController: logAction failed: ${response['message']}');
      }
    });
  }

  // ─── Computed Lists ─────────────────────────────────────
  List<Map<String, dynamic>> get personalDevices =>
      devices.where((d) => d['is_common'] != true).toList();

  List<Map<String, dynamic>> get commonDevices =>
      devices.where((d) => d['is_common'] == true).toList();
}
