import 'package:get/get.dart';
import '../api/api_client.dart';
import '../utils/helpers.dart';

class FacilityController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxBool isSlotsLoading = false.obs;
  final RxBool isBooking = false.obs;
  final RxBool isBookingsLoading = false.obs;
  final RxList<Map<String, dynamic>> facilities =
      <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> slots = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> myBookings =
      <Map<String, dynamic>>[].obs;
  final Rx<Map<String, dynamic>?> selectedFacility =
      Rx<Map<String, dynamic>?>(null);
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final RxInt selectedSlotIndex = (-1).obs;

  @override
  void onInit() {
    super.onInit();
    fetchFacilities();
  }

  Future<void> fetchFacilities() async {
    isLoading.value = true;

    final response = await ApiClient.get('facilities');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        facilities.value =
            data.map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch facilities');
    }

    isLoading.value = false;
  }

  Future<void> getSlots(int facilityId, DateTime date) async {
    isSlotsLoading.value = true;
    selectedSlotIndex.value = -1;

    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final response = await ApiClient.get('facilities/$facilityId/slots', params: {
      'date': dateStr,
    });

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        slots.value =
            data.map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to fetch slots');
    }

    isSlotsLoading.value = false;
  }

  Future<bool> bookFacility(Map<String, dynamic> data) async {
    isBooking.value = true;

    final response = await ApiClient.post('facilities/book', body: data);

    isBooking.value = false;

    if (response['success'] == true) {
      AppHelpers.showSuccess('Facility booked successfully');
      return true;
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to book facility');
      return false;
    }
  }

  Future<void> fetchMyBookings() async {
    isBookingsLoading.value = true;

    final response = await ApiClient.get('facilities/my-bookings');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        myBookings.value =
            data.map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to fetch bookings');
    }

    isBookingsLoading.value = false;
  }

  void selectFacility(Map<String, dynamic> facility) {
    selectedFacility.value = facility;
  }

  void selectDate(DateTime date) {
    selectedDate.value = date;
    if (selectedFacility.value != null) {
      getSlots(selectedFacility.value!['id'], date);
    }
  }

  void selectSlot(int index) {
    selectedSlotIndex.value = index;
  }

  Future<void> refreshFacilities() async {
    await fetchFacilities();
  }

  Future<void> refreshBookings() async {
    await fetchMyBookings();
  }
}
