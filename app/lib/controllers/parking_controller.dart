import 'dart:io';
import 'package:get/get.dart';
import '../api/api_client.dart';
import '../models/parking_model.dart';   // ✅ contains all models
import '../utils/helpers.dart';

class ParkingController extends GetxController {
  final RxList<ParkingSlotModel> slots = <ParkingSlotModel>[].obs;
  final RxList<ParkingBookingModel> bookings = <ParkingBookingModel>[].obs;
  final RxList<ParkingViolationModel> violations = <ParkingViolationModel>[].obs;
  final RxList<FlatModel> flats = <FlatModel>[].obs;

  final RxBool isLoading = false.obs;
  final RxBool isBookingsLoading = false.obs;
  final RxBool isViolationsLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isLoadingFlats = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchSlots();
    fetchBookings();
    fetchViolations();
    fetchFlats();
  }

  // ─── Flats ──────────────────────────────────────────────
  Future<void> fetchFlats() async {
    try {
      isLoadingFlats.value = true;
      final response = await ApiClient.get('society/flats');
      if (response['success'] == true) {
        final data = response['data'] as List? ?? [];
        flats.value = data.map((e) => FlatModel.fromJson(e)).toList();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to load flats');
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
    } finally {
      isLoadingFlats.value = false;
    }
  }

  // ─── Slots ──────────────────────────────────────────────
  Future<void> fetchSlots() async {
    try {
      isLoading.value = true;
      final response = await ApiClient.get('parking/slots');
      if (response['success'] == true) {
        final data = response['data'] as List? ?? [];
        slots.value = data.map((e) => ParkingSlotModel.fromJson(e)).toList();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to load slots');
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchVisitorSlots() async {
    try {
      isLoading.value = true;
      final response = await ApiClient.get('parking/slots', params: {
        'slot_type': 'visitor',
        'status': 'available',
      });
      if (response['success'] == true) {
        final data = response['data'] as List? ?? [];
        slots.value = data.map((e) => ParkingSlotModel.fromJson(e)).toList();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to load visitor slots');
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshSlots() async {
    await fetchSlots();
  }

  // ─── Bookings ──────────────────────────────────────────
  Future<void> fetchBookings() async {
    try {
      isBookingsLoading.value = true;
      final response = await ApiClient.get('parking/bookings');
      if (response['success'] == true) {
        final data = response['data'] as List? ?? [];
        bookings.value = data.map((e) => ParkingBookingModel.fromJson(e)).toList();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to load bookings');
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
    } finally {
      isBookingsLoading.value = false;
    }
  }

  Future<bool> bookSlot(Map<String, dynamic> data) async {
    try {
      isSubmitting.value = true;
      final response = await ApiClient.post('parking/bookings', body: data);
      if (response['success'] == true) {
        AppHelpers.showSuccess('Parking slot booked successfully!');
        await fetchBookings();
        await fetchSlots();
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to book slot');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> cancelBooking(int id) async {
    try {
      isSubmitting.value = true;
      final response = await ApiClient.put('parking/bookings/$id/cancel');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Booking cancelled');
        await fetchBookings();
        await fetchSlots();
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to cancel booking');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  // ─── Violations ────────────────────────────────────────
  Future<void> fetchViolations() async {
    try {
      isViolationsLoading.value = true;
      final response = await ApiClient.get('parking/violations');
      if (response['success'] == true) {
        final data = response['data'] as List? ?? [];
        violations.value = data.map((e) => ParkingViolationModel.fromJson(e)).toList();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to load violations');
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
    } finally {
      isViolationsLoading.value = false;
    }
  }

  Future<bool> reportViolation(Map<String, String> data, {File? photo}) async {
    try {
      isSubmitting.value = true;
      Map<String, dynamic> response;
      if (photo != null) {
        final fields = Map<String, String>.from(data);
        final files = {'photo': photo};
        response = await ApiClient.uploadFiles('parking/violations',
            fields: fields, files: files);
      } else {
        response = await ApiClient.post('parking/violations', body: data);
      }
      if (response['success'] == true) {
        AppHelpers.showSuccess('Violation reported');
        await fetchViolations();
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to report violation');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> updateViolationStatus(int id, String status) async {
    try {
      isSubmitting.value = true;
      final response = await ApiClient.put('parking/violations/$id',
          body: {'status': status});
      if (response['success'] == true) {
        AppHelpers.showSuccess('Violation updated');
        await fetchViolations();
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to update violation');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  // ─── Assign Slot to Flat ──────────────────────────────
  Future<bool> assignSlot(int slotId, int flatId) async {
    try {
      isSubmitting.value = true;
      final response = await ApiClient.put(
        'parking/slots/$slotId/assign',
        body: {'flat_id': flatId},
      );
      if (response['success'] == true) {
        AppHelpers.showSuccess('Slot assigned successfully');
        await fetchSlots();
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to assign slot');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }
}