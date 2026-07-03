import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/visitor_model.dart';
import '../utils/helpers.dart';

class VisitorController extends GetxController {
  final RxList<VisitorModel> visitors = <VisitorModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxString filterStatus = 'expected'.obs;

  // Last pre-registered visitor details for showing QR/PIN
  final Rx<VisitorModel?> lastRegistered = Rx<VisitorModel?>(null);

  @override
  void onInit() {
    super.onInit();
    fetchVisitors();
  }

  Future<void> fetchVisitors({String? status, int page = 1}) async {
    try {
      isLoading.value = true;

      final params = <String, String>{
        'page': page.toString(),
      };
      if (status != null && status.isNotEmpty) {
        params['status'] = status;
      } else if (filterStatus.value.isNotEmpty) {
        params['status'] = filterStatus.value;
      }

      final response = await ApiClient.get('visitors', params: params);

      if (response['success'] == true) {
        final List data = response['data'] ?? [];
        final list = data.map((e) => VisitorModel.fromJson(e)).toList();
        if (page == 1) {
          visitors.value = list;
        } else {
          visitors.addAll(list);
        }
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to fetch visitors');
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> preRegisterVisitor({
    required String name,
    String? phone,
    String? purpose,
    String? vehicleNumber,
    String? visitorType,
    int validHours = 24,
    String? validFrom,
  }) async {
    try {
      isSubmitting.value = true;

      final body = <String, dynamic>{
        'name': name,
        'valid_hours': validHours,
      };
      if (validFrom != null) body['valid_from'] = validFrom;
      if (phone != null && phone.isNotEmpty) body['phone'] = phone;
      if (purpose != null && purpose.isNotEmpty) body['purpose'] = purpose;
      if (vehicleNumber != null && vehicleNumber.isNotEmpty) {
        body['vehicle_number'] = vehicleNumber;
      }
      if (visitorType != null && visitorType.isNotEmpty) {
        body['visitor_type'] = visitorType;
      }

      final response =
          await ApiClient.post('visitors/pre-register', body: body);

      if (response['success'] == true) {
        final data = response['data'];
        if (data != null) {
          lastRegistered.value = VisitorModel.fromJson(data);
        }
        AppHelpers.showSuccess('Visitor pre-registered successfully');
        fetchVisitors();
        return true;
      } else {
        AppHelpers.showError(
            response['message'] ?? 'Failed to pre-register visitor');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> approveVisitor(int id) async {
    try {
      isSubmitting.value = true;

      final response = await ApiClient.put('visitors/$id/approve');

      if (response['success'] == true) {
        AppHelpers.showSuccess('Visitor approved');
        _updateVisitorInList(id, response['data']);
        return true;
      } else {
        AppHelpers.showError(
            response['message'] ?? 'Failed to approve visitor');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> rejectVisitor(int id) async {
    try {
      isSubmitting.value = true;

      final response = await ApiClient.put('visitors/$id/reject');

      if (response['success'] == true) {
        AppHelpers.showSuccess('Visitor rejected');
        _updateVisitorInList(id, response['data']);
        return true;
      } else {
        AppHelpers.showError(
            response['message'] ?? 'Failed to reject visitor');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> checkinVisitor(int id) async {
    try {
      isSubmitting.value = true;

      final response = await ApiClient.put('visitors/$id/checkin');

      if (response['success'] == true) {
        AppHelpers.showSuccess('Visitor checked in');
        _updateVisitorInList(id, response['data']);
        return true;
      } else {
        AppHelpers.showError(
            response['message'] ?? 'Failed to check in visitor');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> checkoutVisitor(int id) async {
    try {
      isSubmitting.value = true;

      final response = await ApiClient.put('visitors/$id/checkout');

      if (response['success'] == true) {
        AppHelpers.showSuccess('Visitor checked out');
        _updateVisitorInList(id, response['data']);
        return true;
      } else {
        AppHelpers.showError(
            response['message'] ?? 'Failed to check out visitor');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> registerWalkIn({
    required String name,
    String? phone,
    String? purpose,
    int? flatId,
    String? visitorType,
  }) async {
    try {
      isSubmitting.value = true;

      final body = <String, dynamic>{
        'name': name,
      };
      if (phone != null && phone.isNotEmpty) body['phone'] = phone;
      if (purpose != null && purpose.isNotEmpty) body['purpose'] = purpose;
      if (flatId != null) body['flat_id'] = flatId;
      if (visitorType != null && visitorType.isNotEmpty) {
        body['visitor_type'] = visitorType;
      }

      final response = await ApiClient.post('visitors/walk-in', body: body);

      if (response['success'] == true) {
        AppHelpers.showSuccess('Walk-in visitor registered');
        fetchVisitors();
        return true;
      } else {
        AppHelpers.showError(
            response['message'] ?? 'Failed to register walk-in visitor');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  void _updateVisitorInList(int id, dynamic data) {
    if (data != null) {
      final index = visitors.indexWhere((v) => v.id == id);
      if (index != -1) {
        visitors[index] = VisitorModel.fromJson(data);
      }
    }
    fetchVisitors();
  }

  void changeFilter(String status) {
    filterStatus.value = status;
    fetchVisitors(status: status);
  }

  List<VisitorModel> get expectedVisitors =>
      visitors.where((v) => v.status == 'expected' || v.status == 'approved').toList();

  List<VisitorModel> get activeVisitors =>
      visitors.where((v) => v.status == 'checked_in').toList();

  List<VisitorModel> get historyVisitors =>
      visitors.where((v) => v.status == 'checked_out' || v.status == 'rejected' || v.status == 'expired' || v.status == 'cancelled').toList();
}
