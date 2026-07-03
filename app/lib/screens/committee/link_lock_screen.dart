import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/lock_management_controller.dart';
import '../../controllers/facility_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class LinkLockScreen extends StatefulWidget {
  const LinkLockScreen({super.key});

  @override
  State<LinkLockScreen> createState() => _LinkLockScreenState();
}

class _LinkLockScreenState extends State<LinkLockScreen> {
  late final LockManagementController lockController;
  late final FacilityController facilityController;

  int? selectedFacilityId;
  int? selectedAccessPointId;

  @override
  void initState() {
    super.initState();
    lockController = Get.put(LockManagementController());
    facilityController = Get.put(FacilityController());
    lockController.fetchAllAccessPoints();
    facilityController.fetchFacilities();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Link Facility to Lock'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select a facility and an access point to link them.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            const SizedBox(height: 24),

            // Facility dropdown
            Obx(() {
              final unlinked = facilityController.facilities
                  .where((f) => f['has_smart_lock'] != true && f['access_point_id'] == null)
                  .toList();
              return DropdownButtonFormField<int>(
                decoration: const InputDecoration(
                  labelText: 'Facility (no lock yet)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.meeting_room),
                ),
                value: selectedFacilityId,
                items: unlinked.map((f) {
                  return DropdownMenuItem<int>(
                    value: f['id'] is int ? f['id'] : int.tryParse(f['id'].toString()),
                    child: Text(f['name']?.toString() ?? 'Facility'),
                  );
                }).toList(),
                onChanged: (v) => setState(() => selectedFacilityId = v),
              );
            }),

            const SizedBox(height: 16),

            // Access Point dropdown (only those with Tuya device and no facility link)
            Obx(() {
              final available = lockController.allAccessPoints
                  .where((ap) =>
                      ap['tuya_device_id'] != null &&
                      ap['tuya_device_id'].toString().isNotEmpty &&
                      (ap['facility_id'] == null || ap['facility_id'] == 0))
                  .toList();
              return DropdownButtonFormField<int>(
                decoration: const InputDecoration(
                  labelText: 'Access Point (with lock)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
                value: selectedAccessPointId,
                items: available.map((ap) {
                  return DropdownMenuItem<int>(
                    value: ap['id'] is int ? ap['id'] : int.tryParse(ap['id'].toString()),
                    child: Text(ap['name']?.toString() ?? 'Lock'),
                  );
                }).toList(),
                onChanged: (v) => setState(() => selectedAccessPointId = v),
              );
            }),

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: Obx(() => ElevatedButton.icon(
                onPressed: lockController.isLoading.value ||
                        selectedFacilityId == null ||
                        selectedAccessPointId == null
                    ? null
                    : () async {
                        final success = await lockController.linkFacilityLock(
                          selectedFacilityId!,
                          selectedAccessPointId!,
                        );
                        if (success) Get.back();
                      },
                icon: lockController.isLoading.value
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.link),
                label: const Text('Link Facility to Lock'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              )),
            ),
          ],
        ),
      ),
    );
  }
}
