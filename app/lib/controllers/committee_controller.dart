import 'dart:io';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/committee_model.dart';
import '../utils/helpers.dart';

class CommitteeController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isDocumentsLoading = false.obs;
  final RxBool isMeetingsLoading = false.obs;
  final RxBool isMeetingDetailLoading = false.obs;
  final RxBool isAssetsLoading = false.obs;
  final RxBool isAssetDetailLoading = false.obs;
  final RxBool isAmcLoading = false.obs;

  // Committee Members
  final RxList<CommitteeMemberModel> members = <CommitteeMemberModel>[].obs;

  // Documents
  final RxList<SocietyDocumentModel> documents = <SocietyDocumentModel>[].obs;

  // Meetings
  final RxList<MeetingModel> meetings = <MeetingModel>[].obs;
  final Rx<MeetingModel?> selectedMeeting = Rx<MeetingModel?>(null);

  // Assets
  final RxList<AssetModel> assets = <AssetModel>[].obs;
  final Rx<AssetModel?> selectedAsset = Rx<AssetModel?>(null);

  // AMC
  final RxList<AmcModel> amcList = <AmcModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchMembers();
  }

  // ── Committee Members ──────────────────────────────────────

  Future<void> fetchMembers() async {
    isLoading.value = true;

    final response = await ApiClient.get('committee/members');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        members.value = data
            .map((e) => CommitteeMemberModel.fromJson(
                Map<String, dynamic>.from(e)))
            .toList();
      } else if (data is Map && data['items'] is List) {
        members.value = (data['items'] as List)
            .map((e) => CommitteeMemberModel.fromJson(
                Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch committee members');
    }

    isLoading.value = false;
  }

  Future<bool> addMember(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.post('committee/members', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Committee member added');
      fetchMembers();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to add member');
      return false;
    }
  }

  Future<bool> updateMember(int id, Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.put('committee/members/$id', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Member updated');
      fetchMembers();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update member');
      return false;
    }
  }

  Future<bool> removeMember(int id) async {
    final response = await ApiClient.delete('committee/members/$id');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Member removed');
      fetchMembers();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to remove member');
      return false;
    }
  }

  // ── Documents ──────────────────────────────────────────────

  Future<void> fetchDocuments({String? category}) async {
    isDocumentsLoading.value = true;

    final params = <String, String>{};
    if (category != null && category.isNotEmpty) {
      params['category'] = category;
    }

    final response =
        await ApiClient.get('committee/documents', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        documents.value = data
            .map((e) => SocietyDocumentModel.fromJson(
                Map<String, dynamic>.from(e)))
            .toList();
      } else if (data is Map && data['items'] is List) {
        documents.value = (data['items'] as List)
            .map((e) => SocietyDocumentModel.fromJson(
                Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch documents');
    }

    isDocumentsLoading.value = false;
  }

  Future<bool> uploadDocument(
      Map<String, String> data, File file) async {
    isSubmitting.value = true;

    final response = await ApiClient.uploadFiles(
      'committee/documents',
      fields: data,
      files: {'file': file},
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Document uploaded');
      fetchDocuments();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to upload document');
      return false;
    }
  }

  Future<bool> deleteDocument(int id) async {
    final response =
        await ApiClient.delete('committee/documents/$id');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Document deleted');
      fetchDocuments();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to delete document');
      return false;
    }
  }

  // ── Meetings ───────────────────────────────────────────────

  Future<void> fetchMeetings({String? status}) async {
    isMeetingsLoading.value = true;

    final params = <String, String>{};
    if (status != null && status != 'all') {
      params['status'] = status;
    }

    final response =
        await ApiClient.get('committee/meetings', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        meetings.value = data
            .map((e) =>
                MeetingModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else if (data is Map && data['items'] is List) {
        meetings.value = (data['items'] as List)
            .map((e) =>
                MeetingModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch meetings');
    }

    isMeetingsLoading.value = false;
  }

  Future<void> getMeeting(int id) async {
    isMeetingDetailLoading.value = true;

    final response = await ApiClient.get('committee/meetings/$id');

    if (response['success'] == true && response['data'] != null) {
      selectedMeeting.value = MeetingModel.fromJson(
          Map<String, dynamic>.from(response['data']));
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to load meeting details');
    }

    isMeetingDetailLoading.value = false;
  }

  Future<bool> scheduleMeeting(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.post('committee/meetings', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Meeting scheduled');
      fetchMeetings();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to schedule meeting');
      return false;
    }
  }

  Future<bool> updateMeeting(
      int id, Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.put('committee/meetings/$id', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Meeting updated');
      fetchMeetings();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update meeting');
      return false;
    }
  }

  Future<bool> cancelMeeting(int id) async {
    final response =
        await ApiClient.post('committee/meetings/$id/cancel');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Meeting cancelled');
      fetchMeetings();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to cancel meeting');
      return false;
    }
  }

  // ── Assets ─────────────────────────────────────────────────

  Future<void> fetchAssets({String? category}) async {
    isAssetsLoading.value = true;

    final params = <String, String>{};
    if (category != null && category != 'all') {
      params['category'] = category;
    }

    final response = await ApiClient.get('assets', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        assets.value = data
            .map((e) =>
                AssetModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else if (data is Map && data['items'] is List) {
        assets.value = (data['items'] as List)
            .map((e) =>
                AssetModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch assets');
    }

    isAssetsLoading.value = false;
  }

  Future<void> getAsset(int id) async {
    isAssetDetailLoading.value = true;

    final response = await ApiClient.get('assets/$id');

    if (response['success'] == true && response['data'] != null) {
      selectedAsset.value = AssetModel.fromJson(
          Map<String, dynamic>.from(response['data']));
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to load asset details');
    }

    isAssetDetailLoading.value = false;
  }

  Future<bool> createAsset(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('assets', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Asset created');
      fetchAssets();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to create asset');
      return false;
    }
  }

  Future<bool> updateAsset(int id, Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response = await ApiClient.put('assets/$id', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Asset updated');
      fetchAssets();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update asset');
      return false;
    }
  }

  Future<bool> addMaintenanceLog(
      int assetId, Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response = await ApiClient.post(
        'assets/$assetId/maintenance', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Maintenance log added');
      getAsset(assetId);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to add maintenance log');
      return false;
    }
  }

  // ── AMC (Annual Maintenance Contracts) ─────────────────────

  Future<void> fetchAmc({String? status}) async {
    isAmcLoading.value = true;

    final params = <String, String>{};
    if (status != null && status != 'all') {
      params['status'] = status;
    }

    final response = await ApiClient.get('assets/amc', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        amcList.value = data
            .map((e) =>
                AmcModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else if (data is Map && data['items'] is List) {
        amcList.value = (data['items'] as List)
            .map((e) =>
                AmcModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch AMC contracts');
    }

    isAmcLoading.value = false;
  }

  Future<bool> createAmc(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response = await ApiClient.post('assets/amc', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('AMC contract created');
      fetchAmc();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to create AMC contract');
      return false;
    }
  }

  Future<bool> updateAmc(int id, Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.put('assets/amc/$id', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('AMC contract updated');
      fetchAmc();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update AMC contract');
      return false;
    }
  }
}
