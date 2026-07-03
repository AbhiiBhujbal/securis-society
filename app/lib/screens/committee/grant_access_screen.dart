import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/lock_management_controller.dart';
import '../../models/access_grant_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';

class GrantAccessScreen extends StatefulWidget {
  const GrantAccessScreen({super.key});

  @override
  State<GrantAccessScreen> createState() => _GrantAccessScreenState();
}

class _GrantAccessScreenState extends State<GrantAccessScreen> {
  late final LockManagementController controller;
  late final Map<String, dynamic> accessPoint;

  @override
  void initState() {
    super.initState();
    controller = Get.put(LockManagementController());
    accessPoint = Get.arguments as Map<String, dynamic>;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  void _loadData() {
    final apId = accessPoint['id'] is int
        ? accessPoint['id'] as int
        : int.tryParse(accessPoint['id'].toString()) ?? 0;
    controller.fetchAccessGrants(apId);
    controller.fetchResidents();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(accessPoint['name']?.toString() ?? 'Access Grants'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showGrantDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Grant Access'),
      ),
      body: Column(
        children: [
          _buildAccessPointInfo(),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.grants.isEmpty) {
                return const LoadingWidget(message: 'Loading grants...');
              }

              if (controller.grants.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.people_outline, size: 56, color: AppColors.textHint),
                      SizedBox(height: 12),
                      Text('No access grants yet', style: TextStyle(color: AppColors.textSecondary)),
                      SizedBox(height: 4),
                      Text('Tap + to grant access to a resident', style: TextStyle(fontSize: 12, color: AppColors.textHint)),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async => _loadData(),
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                  itemCount: controller.grants.length,
                  itemBuilder: (context, index) => _grantCard(controller.grants[index]),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessPointInfo() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock, color: AppColors.primaryDark, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  accessPoint['name']?.toString() ?? '',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                ),
                const SizedBox(height: 2),
                Text(
                  (accessPoint['type']?.toString() ?? '').replaceAll('_', ' ').toUpperCase(),
                  style: const TextStyle(fontSize: 12, color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _grantCard(AccessGrantModel grant) {
    final isActive = grant.isActive;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: isActive ? AppColors.success.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
          child: Icon(
            isActive ? Icons.person : Icons.person_off,
            color: isActive ? AppColors.success : Colors.grey,
          ),
        ),
        title: Text(
          grant.userName ?? 'User #${grant.userId}',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (grant.flatNumber != null)
              Text('Flat: ${grant.flatNumber}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            Text(
              'Granted: ${AppHelpers.formatDate(grant.grantedAt)}',
              style: const TextStyle(fontSize: 11, color: AppColors.textHint),
            ),
            if (grant.notes != null && grant.notes!.isNotEmpty)
              Text(grant.notes!, style: const TextStyle(fontSize: 11, color: AppColors.textHint, fontStyle: FontStyle.italic)),
          ],
        ),
        trailing: isActive
            ? IconButton(
                icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                tooltip: 'Revoke Access',
                onPressed: () => _confirmRevoke(grant),
              )
            : StatusBadge(status: grant.status),
      ),
    );
  }

  void _confirmRevoke(AccessGrantModel grant) {
    Get.defaultDialog(
      title: 'Revoke Access',
      middleText: 'Remove access for ${grant.userName ?? 'this user'}?',
      textConfirm: 'Revoke',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: Colors.red,
      onConfirm: () async {
        Get.back();
        final success = await controller.revokeAccess(grantId: grant.id);
        if (success) _loadData();
      },
    );
  }

  void _showGrantDialog() {
    final selectedUserId = Rxn<int>();

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Grant Access', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Obx(() => DropdownButtonFormField<int>(
              key: ValueKey(selectedUserId.value),
              decoration: const InputDecoration(
                labelText: 'Select Resident',
                border: OutlineInputBorder(),
              ),
              value: selectedUserId.value,
              items: controller.residents.map((r) {
                final name = r['name']?.toString() ?? 'Unknown';
                final flat = r['flat_number']?.toString() ?? '';
                return DropdownMenuItem<int>(
                  value: r['user_id'] is int ? r['user_id'] : int.tryParse(r['user_id'].toString()),
                  child: Text('$name${flat.isNotEmpty ? ' ($flat)' : ''}'),
                );
              }).toList(),
              onChanged: (v) => selectedUserId.value = v,
            )),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: Obx(() => ElevatedButton(
                onPressed: controller.isGranting.value
                    ? null
                    : () async {
                        if (selectedUserId.value == null) {
                          AppHelpers.showError('Please select a resident');
                          return;
                        }
                        final apId = accessPoint['id'] is int
                            ? accessPoint['id'] as int
                            : int.tryParse(accessPoint['id'].toString()) ?? 0;
                        Get.back();
                        final success = await controller.grantAccess(
                          accessPointId: apId,
                          userId: selectedUserId.value!,
                        );
                        if (success) _loadData();
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: controller.isGranting.value
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Grant Access'),
              )),
            ),
          ],
        ),
      ),
    );
  }
}
