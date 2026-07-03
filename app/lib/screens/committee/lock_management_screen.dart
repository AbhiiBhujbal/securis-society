import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../controllers/lock_management_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/loading_widget.dart';

class LockManagementScreen extends StatelessWidget {
  LockManagementScreen({super.key});

  final controller = Get.put(LockManagementController());

  static const _typeLabels = {
    'main_gate': 'Main Gate',
    'tower_gate': 'Tower Gate',
    'door': 'Flat Door',
    'parking_gate': 'Parking',
    'community_hall': 'Community Hall',
    'gym': 'Gym',
    'swimming_pool': 'Pool',
    'temple': 'Temple',
    'garden': 'Garden',
    'clubhouse': 'Clubhouse',
    'custom_facility': 'Custom',
  };

  static const _typeIcons = {
    'main_gate': Icons.door_front_door,
    'tower_gate': Icons.apartment,
    'door': Icons.sensor_door,
    'parking_gate': Icons.local_parking,
    'community_hall': Icons.meeting_room,
    'gym': Icons.fitness_center,
    'swimming_pool': Icons.pool,
    'temple': Icons.temple_hindu,
    'garden': Icons.park,
    'clubhouse': Icons.nightlife,
    'custom_facility': Icons.lock,
  };

  @override
  Widget build(BuildContext context) {
    controller.fetchAllAccessPoints();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Lock Management'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: controller.fetchAllAccessPoints,
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.allAccessPoints.isEmpty) {
          return const LoadingWidget(message: 'Loading access points...');
        }

        if (controller.allAccessPoints.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_open, size: 64, color: AppColors.textHint),
                SizedBox(height: 16),
                Text('No access points found', style: TextStyle(color: AppColors.textSecondary)),
                SizedBox(height: 8),
                Text('Pair a Tuya device first', style: TextStyle(color: AppColors.textHint, fontSize: 13)),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.fetchAllAccessPoints,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: controller.allAccessPoints.length,
            itemBuilder: (context, index) {
              final ap = controller.allAccessPoints[index];
              return _accessPointCard(ap);
            },
          ),
        );
      }),
    );
  }

  Widget _accessPointCard(Map<String, dynamic> ap) {
    final type = ap['type']?.toString() ?? 'door';
    final hasTuya = ap['tuya_device_id'] != null && ap['tuya_device_id'].toString().isNotEmpty;
    final status = ap['status']?.toString() ?? 'inactive';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: hasTuya
            ? () => Get.toNamed('/grant-access', arguments: ap)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (hasTuya ? AppColors.primary : AppColors.textHint).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _typeIcons[type] ?? Icons.lock,
                  color: hasTuya ? AppColors.primary : AppColors.textHint,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ap['name']?.toString() ?? 'Unknown',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _typeLabels[type] ?? type.replaceAll('_', ' ').toUpperCase(),
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.primaryDark),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (hasTuya)
                          const Icon(Icons.bluetooth_connected, size: 14, color: AppColors.success)
                        else
                          const Icon(Icons.bluetooth_disabled, size: 14, color: AppColors.textHint),
                        const SizedBox(width: 4),
                        Text(
                          hasTuya ? 'Smart Lock' : 'No Lock',
                          style: TextStyle(
                            fontSize: 11,
                            color: hasTuya ? AppColors.success : AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                    if (ap['location'] != null && ap['location'].toString().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        ap['location'].toString(),
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              if (hasTuya)
                const Icon(Icons.chevron_right, color: AppColors.textHint),
            ],
          ),
        ),
      ),
    );
  }
}
