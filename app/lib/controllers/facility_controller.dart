import 'package:get/get.dart';
import '../api/api_client.dart';
import '../utils/helpers.dart';

class FacilityController extends GetxController {
  final RxList<Map<String, dynamic>> facilities = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> myBookings = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> slots = <Map<String, dynamic>>[].obs;
  final Rxn<Map<String, dynamic>> selectedFacility = Rxn<Map<String, dynamic>>();

  // – final RxInt selectedSlotIndex = (-1).obs;


  // new line
  int selectedSlotIndex = -1;   // here manually update

  final Rx<DateTime> selectedDate = DateTime.now().obs;

  final RxBool isLoading = false.obs;
  final RxBool isBooking = false.obs;
  final RxBool isSlotsLoading = false.obs;
  final RxBool isBookingsLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchFacilities();
  }

  // ─── Facilities ────────────────────────────────────────────────
  Future<void> fetchFacilities() async {
    try {
      isLoading.value = true;
      final response = await ApiClient.get('facilities');
      if (response['success'] == true) {
        facilities.value = List<Map<String, dynamic>>.from(response['data']);
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to load facilities');
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshFacilities() async {
    await fetchFacilities();
  }

  void selectFacility(Map<String, dynamic> facility) {
    selectedFacility.value = facility;

    // new line
    selectedSlotIndex = -1;
    update(); // ui update
  }

  // ─── Bookings ──────────────────────────────────────────────────
  Future<void> fetchMyBookings() async {
    try {
      isBookingsLoading.value = true;
      final response = await ApiClient.get('facilities/bookings');
      if (response['success'] == true) {
        final data = response['data'] as List? ?? [];
        myBookings.value = List<Map<String, dynamic>>.from(data);
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to load bookings');
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
    } finally {
      isBookingsLoading.value = false;
    }
  }

  Future<void> refreshBookings() async {
    await fetchMyBookings();
  }

  // ─── Date & Slots ──────────────────────────────────────────────
  void selectDate(DateTime date) {
    selectedDate.value = date;
    final facility = selectedFacility.value;
    if (facility != null) {
      getSlots(facility['id'], date);
    }
  }

  Future<void> getSlots(int facilityId, DateTime date) async {
    try {
      isSlotsLoading.value = true;
      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final response = await ApiClient.get('facilities/$facilityId/slots',
          params: {'date': dateStr});
      if (response['success'] == true) {
        slots.value = List<Map<String, dynamic>>.from(response['data']['slots']);

        // new line
        selectedSlotIndex = -1;   // remove old slot on new slot
        update();                 // fresh ui
      } else {
        slots.clear();
      }
    } catch (e) {
      slots.clear();
    } finally {
      isSlotsLoading.value = false;
    }
  }

  void selectSlot(int index) {

    // new line add
    selectedSlotIndex = index;
    update(); // manually add ui
    // print('✅ Slot selected: $index'); //
  }

  // ─── Book Facility ─────────────────────────────────────────────
  Future<bool> bookFacility(Map<String, dynamic> data) async {
    try {
      isBooking.value = true;
      final response = await ApiClient.post('facilities/book', body: data);
      if (response['success'] == true) {
        AppHelpers.showSuccess('Booking successful! Waiting for approval.');
        await fetchMyBookings();
        if (selectedFacility.value != null) {
          await getSlots(
            selectedFacility.value!['id'],
            selectedDate.value,
          );
        }

        update(); // add update
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Booking failed');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    } finally {
      isBooking.value = false;
    }
  }

  Future<bool> cancelBooking(int bookingId) async {
    try {
      final response =
      await ApiClient.put('facilities/bookings/$bookingId/cancel');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Booking cancelled');
        await fetchMyBookings();
        // refresh
        return true;
      } else {
        AppHelpers.showError(response['message'] ?? 'Cancel failed');
        return false;
      }
    } catch (e) {
      AppHelpers.showError('Something went wrong');
      return false;
    }
  }
}