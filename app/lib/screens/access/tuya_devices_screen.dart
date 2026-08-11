import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/tuya_device_controller.dart';
import '../../services/tuya_service.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';

class TuyaDevicesScreen extends StatelessWidget {
  TuyaDevicesScreen({super.key});

  final controller = Get.put(TuyaDeviceController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Smart Locks',
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => _navigateToPairing(),
            tooltip: 'Pair Device',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.fetchDevices(),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const ShimmerLoading();
        }

        if (controller.devices.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.lock_outline,
            title: 'No smart locks yet',
            subtitle: 'Tap + in the top bar to pair your first smart lock',
          );
        }

        final personal = controller.personalDevices;
        final common = controller.commonDevices;

        return RefreshIndicator(
          onRefresh: controller.fetchDevices,
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Section 1: My Locks ──
              if (personal.isNotEmpty) ...[
                _SectionHeader(title: 'My Locks'),
                const SizedBox(height: 8),
                ...personal.map((device) => _DeviceCard(
                      device: device,
                      type: 'Personal',
                    )),
              ],

              // ── Section 2: Common Doors ──
              if (common.isNotEmpty) ...[
                const SizedBox(height: 16),
                _SectionHeader(title: 'Common Doors'),
                const SizedBox(height: 8),
                ...common.map((device) => _DeviceCard(
                      device: device,
                      type: 'Common Door',
                    )),
              ],
            ],
          ),
        );
      }),
    );
  }

  Future<void> _navigateToPairing() async {
    debugPrint('➕ Pair button clicked');

    try {
      debugPrint('🏠 Calling TuyaService.ensureHome()...');

      final homeId = await TuyaService.ensureHome();

      debugPrint('🏠 ensureHome() returned: $homeId');

      if (homeId != null) {
        debugPrint('➡️ Navigating to /pair-device');

        final result = await Get.toNamed(
          '/pair-device',
          arguments: homeId,
        );

        debugPrint('⬅️ Returned from /pair-device: $result');
      } else {
        debugPrint('❌ homeId is NULL - navigation skipped');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Pairing navigation error: $e');
      debugPrint('$stackTrace');
    }
  }
}

// ─── Section Header ──────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}

// ─── Device Card ─────────────────────────────────────────────
class _DeviceCard extends StatelessWidget {
  final Map<String, dynamic> device;
  final String type;

  const _DeviceCard({
    required this.device,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    final bool isOnline = device['online'] == true;
    final String name = device['name'] ?? 'Unnamed Device';
    final String category = _formatCategory(device['device_category']);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: InkWell(
        onTap: () => _navigateToControl(),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Lock icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isOnline
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.lock,
                  color: isOnline ? AppColors.primary : AppColors.textHint,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),

              // Name + category
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      category,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Type badge
              _buildTypeBadge(),

              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textHint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeBadge() {
    final bool isCommon = type == 'Common Door';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isCommon ? AppColors.pendingBg : AppColors.approvedBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        type.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isCommon ? AppColors.pendingText : AppColors.approvedText,
        ),
      ),
    );
  }

  String _formatCategory(dynamic cat) {
    if (cat == null || cat is! String || cat.isEmpty) return 'Lock';
    return cat[0].toUpperCase() + cat.substring(1);
  }

  void _navigateToControl() {
    Get.toNamed('/smart-lock-control', arguments: {
      'tuya_device_id': device['tuya_device_id'],
      'name': device['name'],
      'tuya_home_id': device['tuya_home_id'],
      'access_point_id': device['id'],
    });
  }
}
