import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../models/committee_model.dart';
import '../utils/helpers.dart';

class MeetingController extends GetxController {
  // Meetings list
  final meetings = <MeetingModel>[].obs;
  final meetingDetail = Rxn<MeetingModel>();

  // Schedule form
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final venueController = TextEditingController();
  final agendaController = TextEditingController();
  final meetingType = 'general'.obs;
  final meetingDate = Rxn<DateTime>();
  final meetingTime = Rxn<TimeOfDay>();

  // Minutes form
  final minutesController = TextEditingController();
  final minutesFile = Rxn<File>();

  // State
  final isLoading = false.obs;
  final isDetailLoading = false.obs;

  // Pagination
  final currentPage = 1.obs;
  final totalPages = 1.obs;
  final hasMore = true.obs;

  // Filter
  final filterStatus = ''.obs;

  static const List<String> meetingTypes = [
    'general',
    'agm',
    'sgm',
    'emergency',
    'committee',
  ];

  @override
  void onInit() {
    super.onInit();
    fetchMeetings();
  }

  @override
  void onClose() {
    titleController.dispose();
    descriptionController.dispose();
    venueController.dispose();
    agendaController.dispose();
    minutesController.dispose();
    super.onClose();
  }

  // Fetch meetings
  Future<void> fetchMeetings({bool refresh = false}) async {
    if (refresh) {
      currentPage.value = 1;
      meetings.clear();
    }

    isLoading.value = true;
    try {
      final params = <String, String>{
        'page': currentPage.value.toString(),
        'limit': '20',
      };

      if (filterStatus.value.isNotEmpty) {
        params['status'] = filterStatus.value;
      }

      final response = await ApiClient.get(
        '${ApiConfig.committee}/meetings',
        params: params,
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'];
        final list = data is List ? data : data['meetings'] ?? [];
        final items = (list as List)
            .map((e) => MeetingModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (refresh || currentPage.value == 1) {
          meetings.value = items;
        } else {
          meetings.addAll(items);
        }

        totalPages.value = data is Map ? (data['total_pages'] ?? 1) : 1;
        hasMore.value = currentPage.value < totalPages.value;
      }
    } catch (e) {
      AppHelpers.showError('Failed to fetch meetings');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || isLoading.value) return;
    currentPage.value++;
    await fetchMeetings();
  }

  // Fetch meeting detail
  Future<void> fetchMeetingDetail(int meetingId) async {
    isDetailLoading.value = true;
    try {
      final response = await ApiClient.get(
        '${ApiConfig.committee}/meetings/$meetingId',
      );

      if (response['success'] == true && response['data'] != null) {
        meetingDetail.value =
            MeetingModel.fromJson(Map<String, dynamic>.from(response['data']));
      }
    } catch (e) {
      AppHelpers.showError('Failed to load meeting details');
    } finally {
      isDetailLoading.value = false;
    }
  }

  // Schedule a new meeting
  Future<bool> scheduleMeeting() async {
    final title = titleController.text.trim();
    if (title.isEmpty) {
      AppHelpers.showError('Please enter a meeting title');
      return false;
    }
    if (meetingDate.value == null) {
      AppHelpers.showError('Please select a date');
      return false;
    }

    isLoading.value = true;
    try {
      // Build datetime string
      String dateStr = meetingDate.value!.toIso8601String().split('T')[0];
      if (meetingTime.value != null) {
        final h = meetingTime.value!.hour.toString().padLeft(2, '0');
        final m = meetingTime.value!.minute.toString().padLeft(2, '0');
        dateStr = '$dateStr $h:$m:00';
      }

      final body = <String, dynamic>{
        'title': title,
        'meeting_type': meetingType.value,
        'meeting_date': dateStr,
      };

      if (descriptionController.text.isNotEmpty) {
        body['description'] = descriptionController.text.trim();
      }
      if (venueController.text.isNotEmpty) {
        body['venue'] = venueController.text.trim();
      }
      if (agendaController.text.isNotEmpty) {
        body['agenda'] = agendaController.text.trim();
      }

      final response = await ApiClient.post(
        '${ApiConfig.committee}/meetings',
        body: body,
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Meeting scheduled successfully');
        _clearForm();
        fetchMeetings(refresh: true);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to schedule meeting');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Update meeting
  Future<bool> updateMeeting(int meetingId) async {
    final title = titleController.text.trim();
    if (title.isEmpty) {
      AppHelpers.showError('Please enter a meeting title');
      return false;
    }

    isLoading.value = true;
    try {
      final body = <String, dynamic>{
        'title': title,
        'meeting_type': meetingType.value,
      };

      if (meetingDate.value != null) {
        String dateStr = meetingDate.value!.toIso8601String().split('T')[0];
        if (meetingTime.value != null) {
          final h = meetingTime.value!.hour.toString().padLeft(2, '0');
          final m = meetingTime.value!.minute.toString().padLeft(2, '0');
          dateStr = '$dateStr $h:$m:00';
        }
        body['meeting_date'] = dateStr;
      }

      if (descriptionController.text.isNotEmpty) {
        body['description'] = descriptionController.text.trim();
      }
      if (venueController.text.isNotEmpty) {
        body['venue'] = venueController.text.trim();
      }
      if (agendaController.text.isNotEmpty) {
        body['agenda'] = agendaController.text.trim();
      }

      final response = await ApiClient.put(
        '${ApiConfig.committee}/meetings/$meetingId',
        body: body,
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Meeting updated');
        fetchMeetings(refresh: true);
        fetchMeetingDetail(meetingId);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to update meeting');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Cancel meeting
  Future<bool> cancelMeeting(int meetingId) async {
    isLoading.value = true;
    try {
      final response = await ApiClient.put(
        '${ApiConfig.committee}/meetings/$meetingId/cancel',
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess('Meeting cancelled');
        fetchMeetings(refresh: true);
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to cancel meeting');
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Upload meeting minutes
  Future<bool> uploadMinutes(int meetingId) async {
    final minutesText = minutesController.text.trim();

    if (minutesText.isEmpty && minutesFile.value == null) {
      AppHelpers.showError('Please enter minutes text or attach a file');
      return false;
    }

    isLoading.value = true;
    try {
      if (minutesFile.value != null) {
        // Upload file
        final response = await ApiClient.uploadFiles(
          '${ApiConfig.committee}/meetings/$meetingId/minutes',
          fields: {
            if (minutesText.isNotEmpty) 'minutes': minutesText,
          },
          files: {'minutes_file': minutesFile.value!},
        );

        if (response['success'] == true) {
          AppHelpers.showSuccess('Minutes uploaded');
          minutesController.clear();
          minutesFile.value = null;
          fetchMeetingDetail(meetingId);
          return true;
        } else {
          AppHelpers.showError(response['message'] ?? 'Failed to upload minutes');
          return false;
        }
      } else {
        // Text-only minutes
        final response = await ApiClient.put(
          '${ApiConfig.committee}/meetings/$meetingId/minutes',
          body: {'minutes': minutesText},
        );

        if (response['success'] == true) {
          AppHelpers.showSuccess('Minutes saved');
          minutesController.clear();
          fetchMeetingDetail(meetingId);
          return true;
        } else {
          AppHelpers.showError(response['message'] ?? 'Failed to save minutes');
          return false;
        }
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Populate form for editing
  void populateMeetingForm(MeetingModel meeting) {
    titleController.text = meeting.title;
    descriptionController.text = meeting.description ?? '';
    venueController.text = meeting.venue ?? '';
    agendaController.text = meeting.agenda ?? '';
    meetingType.value = meeting.meetingType ?? 'general';

    if (meeting.meetingDate != null) {
      try {
        meetingDate.value = DateTime.parse(meeting.meetingDate!);
        meetingTime.value = TimeOfDay.fromDateTime(meetingDate.value!);
      } catch (_) {}
    }
  }

  // Filter
  void setStatusFilter(String status) {
    filterStatus.value = status;
    fetchMeetings(refresh: true);
  }

  void clearFilters() {
    filterStatus.value = '';
    fetchMeetings(refresh: true);
  }

  void _clearForm() {
    titleController.clear();
    descriptionController.clear();
    venueController.clear();
    agendaController.clear();
    meetingType.value = 'general';
    meetingDate.value = null;
    meetingTime.value = null;
  }

  // Helpers
  List<MeetingModel> get upcomingMeetings {
    final now = DateTime.now();
    return meetings.where((m) {
      if (m.meetingDate == null) return false;
      try {
        return DateTime.parse(m.meetingDate!).isAfter(now) &&
            m.status == 'scheduled';
      } catch (_) {
        return false;
      }
    }).toList();
  }

  List<MeetingModel> get pastMeetings {
    final now = DateTime.now();
    return meetings.where((m) {
      if (m.meetingDate == null) return true;
      try {
        return DateTime.parse(m.meetingDate!).isBefore(now) ||
            m.status == 'completed' ||
            m.status == 'cancelled';
      } catch (_) {
        return true;
      }
    }).toList();
  }
}
