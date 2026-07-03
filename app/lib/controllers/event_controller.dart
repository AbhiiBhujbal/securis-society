import 'dart:io';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/event_model.dart';
import '../utils/helpers.dart';

class EventController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isDetailLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isRsvpLoading = false.obs;
  final RxList<EventModel> events = <EventModel>[].obs;
  final Rx<EventModel?> selectedEvent = Rx<EventModel?>(null);
  final RxList<EventRsvpModel> rsvps = <EventRsvpModel>[].obs;
  final RxString selectedFilter = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchEvents();
  }

  Future<void> fetchEvents({String? status, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      events.clear();
    }
    currentPage.value = page;

    final params = <String, String>{'page': page.toString()};
    if (status != null && status != 'all') {
      params['status'] = status;
    }

    final response = await ApiClient.get('events', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final items = data
            .map((e) =>
                EventModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          events.value = items;
        } else {
          events.addAll(items);
        }
        hasMore.value = items.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final items = (data['items'] as List)
            .map((e) =>
                EventModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          events.value = items;
        } else {
          events.addAll(items);
        }
        hasMore.value = items.length >= 15;
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch events');
    }

    isLoading.value = false;
  }

  Future<bool> createEvent(Map<String, String> data, File? image) async {
    isSubmitting.value = true;

    final response = await ApiClient.uploadFiles(
      'events',
      fields: data,
      files: image != null ? {'image': image} : null,
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Event created successfully');
      fetchEvents(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to create event');
      return false;
    }
  }

  Future<bool> updateEvent(
      int id, Map<String, String> data, File? image) async {
    isSubmitting.value = true;

    final response = await ApiClient.uploadFiles(
      'events/$id',
      fields: {...data, '_method': 'PUT'},
      files: image != null ? {'image': image} : null,
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Event updated successfully');
      fetchEvents(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update event');
      return false;
    }
  }

  Future<bool> cancelEvent(int id) async {
    final response = await ApiClient.post('events/$id/cancel');

    if (response['success'] == true) {
      AppHelpers.showSuccess('Event cancelled');
      fetchEvents(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to cancel event');
      return false;
    }
  }

  Future<bool> rsvpEvent(int eventId,
      {required String status, int guests = 0}) async {
    final response = await ApiClient.post(
      'events/$eventId/rsvp',
      body: {
        'status': status,
        'guests': guests,
      },
    );

    if (response['success'] == true) {
      AppHelpers.showSuccess('RSVP updated');
      // Refresh the event to get updated counts
      fetchEvents(status: selectedFilter.value);
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to update RSVP');
      return false;
    }
  }

  Future<void> fetchRsvps(int eventId) async {
    isRsvpLoading.value = true;

    final response = await ApiClient.get('events/$eventId/rsvps');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        rsvps.value = data
            .map((e) =>
                EventRsvpModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch RSVPs');
    }

    isRsvpLoading.value = false;
  }

  // --- Stubs for event detail screen ---
  final RxString userRsvpStatus = ''.obs;
  final RxList<EventAttendee> attendees = <EventAttendee>[].obs;

  Future<void> getEventDetail(int eventId) async {
    isDetailLoading.value = true;
    final response = await ApiClient.get('events/$eventId');
    if (response['success'] == true && response['data'] != null) {
      selectedEvent.value =
          EventModel.fromJson(Map<String, dynamic>.from(response['data']));
      userRsvpStatus.value =
          (response['data']['my_rsvp_status'] ?? '').toString();
      final attendeeList = response['data']['attendees'];
      if (attendeeList is List) {
        attendees.value = attendeeList
            .map((a) => EventAttendee.fromJson(Map<String, dynamic>.from(a)))
            .toList();
      }
    }
    isDetailLoading.value = false;
  }

  Future<void> submitRsvp(int eventId, String status, int guests) async {
    await rsvpEvent(eventId, status: status, guests: guests);
    userRsvpStatus.value = status;
    getEventDetail(eventId);
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchEvents(status: filter);
  }

  Future<void> loadMore() async {
    if (hasMore.value && !isLoading.value) {
      await fetchEvents(
        status: selectedFilter.value,
        page: currentPage.value + 1,
      );
    }
  }

  Future<void> refreshEvents() async {
    await fetchEvents(status: selectedFilter.value);
  }
}
