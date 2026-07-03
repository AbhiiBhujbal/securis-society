import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../models/access_grant_model.dart';
import '../utils/helpers.dart';

class LockManagementController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isGranting = false.obs;
  final RxBool isRevoking = false.obs;

  // All access points (committee view)
  final RxList<Map<String, dynamic>> allAccessPoints = <Map<String, dynamic>>[].obs;

  // Grants for a specific access point
  final RxList<AccessGrantModel> grants = <AccessGrantModel>[].obs;

  // User's own facility grants
  final RxList<AccessGrantModel> myGrants = <AccessGrantModel>[].obs;

  // Resident list for selection
  final RxList<Map<String, dynamic>> residents = <Map<String, dynamic>>[].obs;

  // ─── Fetch all access points (committee) ─────────────────────────

  Future<void> fetchAllAccessPoints() async {
    isLoading.value = true;
    try {
      final response = await ApiClient.get('${ApiConfig.access}/points');
      if (response['success'] == true) {
        allAccessPoints.value = List<Map<String, dynamic>>.from(response['data'] ?? []);
      }
    } catch (e) {
      AppHelpers.showError('Failed to load access points');
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Fetch grants for an access point (committee) ────────────────

  Future<void> fetchAccessGrants(int accessPointId, {String? status}) async {
    isLoading.value = true;
    try {
      String url = '${ApiConfig.tuyaAccessGrants}/$accessPointId';
      if (status != null) url += '?status=$status';
      final response = await ApiClient.get(url);
      if (response['success'] == true) {
        grants.value = (response['data'] as List)
            .map((e) => AccessGrantModel.fromJson(e))
            .toList();
      }
    } catch (e) {
      AppHelpers.showError('Failed to load access grants');
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Grant access to a resident ──────────────────────────────────

  Future<bool> grantAccess({
    required int accessPointId,
    required int userId,
    String? validFrom,
    String? validUntil,
    String? notes,
  }) async {
    isGranting.value = true;
    try {
      final body = <String, dynamic>{
        'access_point_id': accessPointId,
        'user_id': userId,
      };
      if (validFrom != null) body['valid_from'] = validFrom;
      if (validUntil != null) body['valid_until'] = validUntil;
      if (notes != null && notes.isNotEmpty) body['notes'] = notes;

      final response = await ApiClient.post(ApiConfig.tuyaGrantAccess, body: body);
      if (response['success'] == true) {
        AppHelpers.showSuccess('Access granted successfully');
        return true;
      }
      AppHelpers.showError(response['message'] ?? 'Failed to grant access');
      return false;
    } catch (e) {
      AppHelpers.showError('Failed to grant access');
      return false;
    } finally {
      isGranting.value = false;
    }
  }

  // ─── Revoke access ───────────────────────────────────────────────

  Future<bool> revokeAccess({int? grantId, int? accessPointId, int? userId}) async {
    isRevoking.value = true;
    try {
      final body = <String, dynamic>{};
      if (grantId != null) body['grant_id'] = grantId;
      if (accessPointId != null) body['access_point_id'] = accessPointId;
      if (userId != null) body['user_id'] = userId;

      final response = await ApiClient.post(ApiConfig.tuyaRevokeAccess, body: body);
      if (response['success'] == true) {
        AppHelpers.showSuccess('Access revoked successfully');
        return true;
      }
      AppHelpers.showError(response['message'] ?? 'Failed to revoke access');
      return false;
    } catch (e) {
      AppHelpers.showError('Failed to revoke access');
      return false;
    } finally {
      isRevoking.value = false;
    }
  }

  // ─── Fetch residents list ────────────────────────────────────────

  Future<void> fetchResidents() async {
    try {
      final response = await ApiClient.get('${ApiConfig.resident}/list');
      if (response['success'] == true) {
        residents.value = List<Map<String, dynamic>>.from(response['data'] ?? []);
      }
    } catch (_) {}
  }

  // ─── Link facility to lock ───────────────────────────────────────

  Future<bool> linkFacilityLock(int facilityId, int accessPointId) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.post(
        '${ApiConfig.facilities}/$facilityId/link-lock',
        body: {'access_point_id': accessPointId},
      );
      if (response['success'] == true) {
        AppHelpers.showSuccess('Facility linked to smart lock');
        return true;
      }
      AppHelpers.showError(response['message'] ?? 'Failed to link lock');
      return false;
    } catch (e) {
      AppHelpers.showError('Failed to link lock');
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  // ─── Log manual access ───────────────────────────────────────────

  Future<bool> logManualAccess({
    required int accessPointId,
    int? userId,
    required String direction,
    String? notes,
  }) async {
    try {
      final body = <String, dynamic>{
        'access_point_id': accessPointId,
        'direction': direction,
      };
      if (userId != null) body['user_id'] = userId;
      if (notes != null) body['notes'] = notes;

      final response = await ApiClient.post(ApiConfig.accessManualLog, body: body);
      if (response['success'] == true) {
        AppHelpers.showSuccess('Manual access logged');
        return true;
      }
      AppHelpers.showError(response['message'] ?? 'Failed to log access');
      return false;
    } catch (e) {
      AppHelpers.showError('Failed to log manual access');
      return false;
    }
  }

  // ─── Fetch user's own facility grants ────────────────────────────

  Future<void> fetchMyGrants() async {
    isLoading.value = true;
    try {
      final response = await ApiClient.get(ApiConfig.tuyaMyGrants);
      if (response['success'] == true) {
        myGrants.value = (response['data'] as List)
            .map((e) => AccessGrantModel.fromJson(e))
            .toList();
      }
    } catch (e) {
      AppHelpers.showError('Failed to load my grants');
    } finally {
      isLoading.value = false;
    }
  }
}
