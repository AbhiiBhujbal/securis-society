import 'dart:io';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/parking_model.dart';
import '../utils/helpers.dart';

class ParkingController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isBookingsLoading = false.obs;
  final RxBool isViolationsLoading = false.obs;
  final RxList<ParkingSlotModel> slots = <ParkingSlotModel>[].obs;
  final RxList<ParkingBookingModel> bookings = <ParkingBookingModel>[].obs;
  final RxList<ParkingViolationModel> violations =
      <ParkingViolationModel>[].obs;
  final RxString selectedFilter = 'all'.obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchSlots();
  }

  Future<void> fetchSlots({String? status, int page = 1}) async {
    if (page == 1) {
      isLoading.value = true;
      slots.clear();
    }
    currentPage.value = page;

    final params = <String, String>{
      'page': page.toString(),
    };
    if (status != null && status != 'all') {
      params['status'] = status;
    }

    final response = await ApiClient.get('parking/slots', params: params);

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newSlots = data
            .map((e) =>
                ParkingSlotModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          slots.value = newSlots;
        } else {
          slots.addAll(newSlots);
        }
        hasMore.value = newSlots.length >= 15;
      } else if (data is Map && data['items'] is List) {
        final newSlots = (data['items'] as List)
            .map((e) =>
                ParkingSlotModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          slots.value = newSlots;
        } else {
          slots.addAll(newSlots);
        }
        hasMore.value = newSlots.length >= 15;
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch parking slots');
    }

    isLoading.value = false;
  }

  Future<void> fetchBookings({int page = 1}) async {
    if (page == 1) {
      isBookingsLoading.value = true;
      bookings.clear();
    }

    final response = await ApiClient.get('parking/bookings', params: {
      'page': page.toString(),
    });

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newBookings = data
            .map((e) =>
                ParkingBookingModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          bookings.value = newBookings;
        } else {
          bookings.addAll(newBookings);
        }
      } else if (data is Map && data['items'] is List) {
        final newBookings = (data['items'] as List)
            .map((e) =>
                ParkingBookingModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          bookings.value = newBookings;
        } else {
          bookings.addAll(newBookings);
        }
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch bookings');
    }

    isBookingsLoading.value = false;
  }

  Future<bool> bookSlot(Map<String, dynamic> data) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.post('parking/bookings', body: data);

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Slot booked successfully');
      fetchSlots();
      fetchBookings();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to book slot');
      return false;
    }
  }

  Future<bool> cancelBooking(int bookingId) async {
    isSubmitting.value = true;

    final response =
        await ApiClient.put('parking/bookings/$bookingId/cancel', body: {});

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Booking cancelled successfully');
      fetchBookings();
      fetchSlots();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to cancel booking');
      return false;
    }
  }

  Future<void> fetchViolations({int page = 1}) async {
    if (page == 1) {
      isViolationsLoading.value = true;
      violations.clear();
    }

    final response = await ApiClient.get('parking/violations', params: {
      'page': page.toString(),
    });

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        final newViolations = data
            .map((e) =>
                ParkingViolationModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          violations.value = newViolations;
        } else {
          violations.addAll(newViolations);
        }
      } else if (data is Map && data['items'] is List) {
        final newViolations = (data['items'] as List)
            .map((e) =>
                ParkingViolationModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (page == 1) {
          violations.value = newViolations;
        } else {
          violations.addAll(newViolations);
        }
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch violations');
    }

    isViolationsLoading.value = false;
  }

  Future<bool> reportViolation(
      Map<String, String> data, {File? photo}) async {
    isSubmitting.value = true;

    final files = <String, File>{};
    if (photo != null) files['photo'] = photo;

    final response = await ApiClient.uploadFiles(
      'parking/violations',
      fields: data,
      files: files.isNotEmpty ? files : null,
    );

    isSubmitting.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Violation reported successfully');
      fetchViolations();
      return true;
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to report violation');
      return false;
    }
  }

  void applyFilter(String filter) {
    selectedFilter.value = filter;
    fetchSlots(status: filter);
  }

  Future<void> loadMore() async {
    if (hasMore.value && !isLoading.value) {
      await fetchSlots(
        status: selectedFilter.value,
        page: currentPage.value + 1,
      );
    }
  }

  Future<void> refreshSlots() async {
    await fetchSlots(status: selectedFilter.value);
  }
}
