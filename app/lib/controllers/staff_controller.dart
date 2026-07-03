import 'dart:io';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/staff_model.dart';
import '../utils/helpers.dart';

class StaffController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isAttendanceLoading = false.obs;
  final RxList<StaffModel> staffList = <StaffModel>[].obs;
  final RxList<StaffModel> myStaff = <StaffModel>[].obs;
  final RxList<StaffAttendanceModel> attendanceList =
      <StaffAttendanceModel>[].obs;
  final Rx<StaffModel?> selectedStaff = Rx<StaffModel?>(null);
  final RxString selectedFilter = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchStaffList();
  }

  Future<void> fetchStaffList({String? status, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      staffList.clear();
    }
    currentPage.value = page;

    final params = <String, String>{
      'page': page.toString(),
    };
    if (status != null && status != 'all') {
      params['status'] = status;
    }

    final response = await ApiClient.get('staff', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newStaff = data
            .map((e) => StaffModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          staffList.value = newStaff;
        } else {
          staffList.addAll(newStaff);
        }
        hasMore.value = newStaff.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final newStaff = (data['items'] as List)
            .map((e) => StaffModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          staffList.value = newStaff;
        } else {
          staffList.addAll(newStaff);
        }
        hasMore.value = newStaff.length >= 15;
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch staff list');
    }

    isLoading.value = false;
  }

  Future<void> fetchMyStaff() async {
    isLoading.value = true;

    final response = await ApiClient.get('staff/my-staff');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        myStaff.value = data
            .map((e) => StaffModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch your staff');
    }

    isLoading.value = false;
  }

  Future<bool> registerStaff(
      Map<String, String> data, {File? photo, File? idProofImage}) async {
    isSubmitting.value = true;

    final files = <String, File>{};
    if (photo != null) files['photo'] = photo;
    if (idProofImage != null) files['id_proof_image'] = idProofImage;

    final response = await ApiClient.uploadFiles(
      'staff/register',
      fields: data,
      files: files.isNotEmpty ? files : null,
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Staff registered successfully');
      fetchStaffList();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to register staff');
      return false;
    }
  }

  Future<bool> verifyStaff(int staffId) async {
    isSubmitting.value = true;

    final response = await ApiClient.put('staff/$staffId/verify', body: {});

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Staff verified successfully');
      fetchStaffList();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to verify staff');
      return false;
    }
  }

  Future<bool> blacklistStaff(int staffId, {String? reason}) async {
    isSubmitting.value = true;

    final body = <String, dynamic>{};
    if (reason != null) body['reason'] = reason;

    final response =
        await ApiClient.put('staff/$staffId/blacklist', body: body);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Staff blacklisted successfully');
      fetchStaffList();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to blacklist staff');
      return false;
    }
  }

  Future<bool> assignStaff(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.post('staff/assign', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Staff assigned successfully');
      fetchMyStaff();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to assign staff');
      return false;
    }
  }

  Future<bool> removeAssignment(int assignmentId) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.delete('staff/assignments/$assignmentId');

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Assignment removed successfully');
      fetchMyStaff();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to remove assignment');
      return false;
    }
  }

  Future<bool> markAttendance(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.post('staff/attendance', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Attendance marked successfully');
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to mark attendance');
      return false;
    }
  }

  Future<void> fetchAttendance(int staffId, {String? date}) async {
    isAttendanceLoading.value = true;

    final params = <String, String>{};
    if (date != null) params['date'] = date;

    final response =
        await ApiClient.get('staff/$staffId/attendance', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        attendanceList.value = data
            .map((e) =>
                StaffAttendanceModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch attendance');
    }

    isAttendanceLoading.value = false;
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchStaffList(status: filter);
  }

  Future<void> loadMore() async {
    if (hasMore.value && !isLoading.value) {
      await fetchStaffList(
        status: selectedFilter.value,
        page: currentPage.value + 1,
      );
    }
  }

  Future<void> refreshStaffList() async {
    await fetchStaffList(status: selectedFilter.value);
  }
}
