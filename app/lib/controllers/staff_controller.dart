import 'dart:io';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/staff_model.dart';
import '../utils/helpers.dart';

class StaffController extends GetxController {
  final RxList<StaffModel> filteredStaff = <StaffModel>[].obs;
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
    fetchMyStaff(); // ✅ ADD THIS - Load my staff on init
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

    final response = await ApiClient.get('staff/list', params: params); // ✅ FIX: 'staff' to 'staff/list'

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newStaff = data
            .map((e) => StaffModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        // if (page == 1) {
        //   staffList.value = newStaff;
        // } else {
        //   staffList.addAll(newStaff);
        // }

        if (page == 1) {
          staffList.value = newStaff;
          filteredStaff.assignAll(newStaff);
        } else {
          staffList.addAll(newStaff);
          filteredStaff.addAll(newStaff);
        }
        hasMore.value = newStaff.length >= 15;
      } else if (data is Map && data['staff'] is List) { // ✅ FIX: Handle nested response
        final newStaff = (data['staff'] as List)
            .map((e) => StaffModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        // if (page == 1) {
        //   staffList.value = newStaff;
        // } else {
        //   staffList.addAll(newStaff);
        // }

        if (page == 1) {
          staffList.value = newStaff;
          filteredStaff.assignAll(newStaff);
        } else {
          staffList.addAll(newStaff);
          filteredStaff.addAll(newStaff);
        }
        hasMore.value = newStaff.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final newStaff = (data['items'] as List)
            .map((e) => StaffModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        // if (page == 1) {
        //   staffList.value = newStaff;
        // } else {
        //   staffList.addAll(newStaff);
        //
        // }

        if (page == 1) {
          staffList.value = newStaff;
          filteredStaff.assignAll(newStaff);
        } else {
          staffList.addAll(newStaff);
          filteredStaff.addAll(newStaff);
        }
        hasMore.value = newStaff.length >= 15;
      }
    } else {
      // Don't show error for empty list
      print('Fetch staff list response: ${response['message']}');
    }

    isLoading.value = false;
  }

  // ✅ FIXED: Complete working fetchMyStaff
  Future<void> fetchMyStaff() async {
    isLoading.value = true;

    print('=== FETCHING MY STAFF ===');

    try {
      final response = await ApiClient.get('staff/my-staff');
      print('My Staff Response: $response');

      if (response['success'] == true) {
        final data = response['data'];

        // Handle different response formats
        if (data is List) {
          // Direct list format
          myStaff.value = data
              .map((e) => StaffModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        } else if (data is Map && data['staff'] is List) {
          // Nested staff object
          myStaff.value = (data['staff'] as List)
              .map((e) => StaffModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        } else if (data is Map && data['data'] is List) {
          // Nested data object
          myStaff.value = (data['data'] as List)
              .map((e) => StaffModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        } else {
          // Empty or unexpected format
          myStaff.clear();
        }

        print('My Staff Count: ${myStaff.length}');

        // ✅ If no staff assigned, don't show error
        if (myStaff.isEmpty) {
          print('No staff assigned to your flat yet');
        }
      } else {
        // API returned error but don't show to user for empty case
        print('My Staff API error: ${response['message']}');
        myStaff.clear();
      }
    } catch (e) {
      print('Error fetching my staff: $e');
      myStaff.clear();
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> registerStaff(
      Map<String, String> data, {File? photo, File? idProofImage}) async {
    isSubmitting.value = true;

    final files = <String, File>{};
    if (photo != null) files['photo'] = photo;
    if (idProofImage != null) files['id_proof_image'] = idProofImage;

    try {
      final response = await ApiClient.uploadFiles(
        'staff/register',
        fields: data,
        files: files.isNotEmpty ? files : null,
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Staff registered successfully');
        await fetchStaffList();
        await fetchMyStaff(); // ✅ Refresh my staff after registration
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to register staff');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Network error. Please try again.');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> verifyStaff(int staffId) async {
    isSubmitting.value = true;

    try {
      final response = await ApiClient.put('staff/$staffId/verify', body: {});

      if (response['success'] == true) {
        AppHelpers.showSuccess('Staff verified successfully');
        await fetchStaffList();
        await fetchMyStaff(); // ✅ Refresh after verification
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to verify staff');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Network error. Please try again.');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> blacklistStaff(int staffId, {String? reason}) async {
    isSubmitting.value = true;

    final body = <String, dynamic>{};
    if (reason != null) body['reason'] = reason;

    try {
      final response = await ApiClient.put('staff/$staffId/blacklist', body: body);

      if (response['success'] == true) {
        AppHelpers.showSuccess('Staff blacklisted successfully');
        await fetchStaffList();
        await fetchMyStaff(); // ✅ Refresh after blacklist
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to blacklist staff');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Network error. Please try again.');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> assignStaff(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    try {
      final response = await ApiClient.post('staff/assign', body: data);

      if (response['success'] == true) {
        AppHelpers.showSuccess('Staff assigned successfully');
        await fetchMyStaff(); // ✅ Refresh after assignment
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to assign staff');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Network error. Please try again.');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> removeAssignment(int assignmentId) async {
    isSubmitting.value = true;

    try {
      final response = await ApiClient.delete('staff/assignments/$assignmentId');

      if (response['success'] == true) {
        AppHelpers.showSuccess('Assignment removed successfully');
        await fetchMyStaff(); // ✅ Refresh after removal
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to remove assignment');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Network error. Please try again.');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> markAttendance(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    try {
      final response = await ApiClient.post('staff/attendance', body: data);

      if (response['success'] == true) {
        AppHelpers.showSuccess('Attendance marked successfully');
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to mark attendance');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Network error. Please try again.');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> fetchAttendance(int staffId, {String? date}) async {
    print("🔥 fetchAttendance STARTED");
    print("🔥 Staff ID = $staffId");
    print("🔥 Date = $date");

    isAttendanceLoading.value = true;

    final params = <String, String>{
      'staff_id': staffId.toString(),
    };

    print("🔥 API Params = $params");

    try {
      final response = await ApiClient.get(
        'guard/staff-attendance',
        params: params,
      );

      print("🔥 Full Response = $response");

      print("🔥 Success = ${response['success']}");

      if (response['success'] == true) {
        final data = response['data'];

        print("🔥 Response Data Type = ${data.runtimeType}");
        print("🔥 Response Data = $data");

        if (data is List) {
          print("🔥 Data is List");
          print("🔥 List Length = ${data.length}");

          attendanceList.value = data
              .map((e) {
            print("🔥 Parsing Item = $e");

            return StaffAttendanceModel.fromJson(
              Map<String, dynamic>.from(e),
            );
          })
              .toList();

          print(
            "🔥 attendanceList Updated Count = ${attendanceList.length}",
          );

        } else if (data is Map && data['attendance'] is List) {

          print("🔥 Data is Map");

          final attendanceData = data['attendance'] as List;

          print(
            "🔥 Attendance List Length = ${attendanceData.length}",
          );

          attendanceList.value = attendanceData
              .map((e) {
            print("🔥 Parsing Attendance Item = $e");

            return StaffAttendanceModel.fromJson(
              Map<String, dynamic>.from(e),
            );
          })
              .toList();

          print(
            "🔥 attendanceList Updated Count = ${attendanceList.length}",
          );

        } else {

          print("❌ Unexpected data format");
          attendanceList.clear();

        }

      } else {

        print("❌ API success false");
        print("❌ Message = ${response['message']}");

        attendanceList.clear();

      }

    } catch (e, stackTrace) {

      print("❌ fetchAttendance ERROR = $e");
      print("❌ StackTrace = $stackTrace");

      attendanceList.clear();

    } finally {

      isAttendanceLoading.value = false;

      print(
        "🔥 Loading Finished. Final Attendance Count = ${attendanceList.length}",
      );
    }
  }

  // void applyFilter(String filter) {
  //   selectedFilter.value = filter;
  //   fetchStaffList(status: filter);
  // }

  void applyFilter(String filter) {
    selectedFilter.value = filter;

    if (filter == 'all') {
      filteredStaff.assignAll(staffList);
    } else {
      filteredStaff.assignAll(
        staffList.where(
              (staff) =>
          (staff.staffType ?? '').toLowerCase() == filter.toLowerCase(),
        ),
      );
    }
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
    await fetchMyStaff(); // ✅ Refresh both lists
  }
}