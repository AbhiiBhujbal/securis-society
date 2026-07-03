import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/emergency_model.dart';
import '../utils/helpers.dart';

class EmergencyController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isContactsLoading = false.obs;
  final RxList<EmergencyAlertModel> alerts = <EmergencyAlertModel>[].obs;
  final RxList<EmergencyContactModel> contacts =
      <EmergencyContactModel>[].obs;
  final RxString selectedFilter = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchAlerts();
    fetchContacts();
  }

  Future<bool> triggerSOS(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.post('emergency/sos', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('SOS alert sent successfully');
      fetchAlerts();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to send SOS alert');
      return false;
    }
  }

  Future<void> fetchAlerts({String? status, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      alerts.clear();
    }
    currentPage.value = page;

    final params = <String, String>{
      'page': page.toString(),
    };
    if (status != null && status != 'all') {
      params['status'] = status;
    }

    final response = await ApiClient.get('emergency/alerts', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newAlerts = data
            .map((e) =>
                EmergencyAlertModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          alerts.value = newAlerts;
        } else {
          alerts.addAll(newAlerts);
        }
        hasMore.value = newAlerts.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final newAlerts = (data['items'] as List)
            .map((e) =>
                EmergencyAlertModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          alerts.value = newAlerts;
        } else {
          alerts.addAll(newAlerts);
        }
        hasMore.value = newAlerts.length >= 15;
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch alerts');
    }

    isLoading.value = false;
  }

  Future<bool> respondToAlert(int alertId) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.put('emergency/alerts/$alertId/respond', body: {});

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Response recorded successfully');
      fetchAlerts(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to respond to alert');
      return false;
    }
  }

  Future<bool> resolveAlert(int alertId, {String? note}) async {
    isSubmitting.value = true;

    final body = <String, dynamic>{};
    if (note != null) body['resolution_note'] = note;

    final response =
        await ApiClient.put('emergency/alerts/$alertId/resolve', body: body);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Alert resolved successfully');
      fetchAlerts(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to resolve alert');
      return false;
    }
  }

  Future<void> fetchContacts() async {
    isContactsLoading.value = true;

    final response = await ApiClient.get('emergency/contacts');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        contacts.value = data
            .map((e) =>
                EmergencyContactModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch emergency contacts');
    }

    isContactsLoading.value = false;
  }

  Future<bool> addContact(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.post('emergency/contacts', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Contact added successfully');
      fetchContacts();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to add contact');
      return false;
    }
  }

  Future<bool> updateContact(int contactId, Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.put('emergency/contacts/$contactId', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Contact updated successfully');
      fetchContacts();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update contact');
      return false;
    }
  }

  Future<bool> deleteContact(int contactId) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.delete('emergency/contacts/$contactId');

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Contact deleted successfully');
      fetchContacts();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to delete contact');
      return false;
    }
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchAlerts(status: filter);
  }

  Future<void> loadMore() async {
    if (hasMore.value && !isLoading.value) {
      await fetchAlerts(
        status: selectedFilter.value,
        page: currentPage.value + 1,
      );
    }
  }

  Future<void> refreshAlerts() async {
    await fetchAlerts(status: selectedFilter.value);
  }
}
