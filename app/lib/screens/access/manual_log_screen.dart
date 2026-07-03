import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/lock_management_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class ManualLogScreen extends StatefulWidget {
  const ManualLogScreen({super.key});

  @override
  State<ManualLogScreen> createState() => _ManualLogScreenState();
}

class _ManualLogScreenState extends State<ManualLogScreen> {
  late final LockManagementController controller;
  final notesController = TextEditingController();

  int? selectedAccessPointId;
  String direction = 'entry';
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    controller = Get.put(LockManagementController());
    controller.fetchAllAccessPoints();
  }

  @override
  void dispose() {
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Log Manual Access'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.amber, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Use this to log when access was given manually (physical key, guard opened, etc.)',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Access Point dropdown
            Obx(() => DropdownButtonFormField<int>(
              decoration: const InputDecoration(
                labelText: 'Access Point',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
              value: selectedAccessPointId,
              items: controller.allAccessPoints.map((ap) {
                return DropdownMenuItem<int>(
                  value: ap['id'] is int ? ap['id'] : int.tryParse(ap['id'].toString()),
                  child: Text(ap['name']?.toString() ?? 'Unknown'),
                );
              }).toList(),
              onChanged: (v) => setState(() => selectedAccessPointId = v),
            )),
            const SizedBox(height: 16),

            // Direction toggle
            const Text('Direction', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'entry', label: Text('Entry'), icon: Icon(Icons.login)),
                ButtonSegment(value: 'exit', label: Text('Exit'), icon: Icon(Icons.logout)),
              ],
              selected: {direction},
              onSelectionChanged: (v) => setState(() => direction = v.first),
              style: SegmentedButton.styleFrom(selectedBackgroundColor: AppColors.primaryLight),
            ),
            const SizedBox(height: 16),

            // Notes
            TextFormField(
              controller: notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'e.g., Guard opened for delivery',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isSubmitting || selectedAccessPointId == null
                    ? null
                    : () async {
                        setState(() => isSubmitting = true);
                        final success = await controller.logManualAccess(
                          accessPointId: selectedAccessPointId!,
                          direction: direction,
                          notes: notesController.text.isNotEmpty ? notesController.text : 'Manual access',
                        );
                        setState(() => isSubmitting = false);
                        if (success) Get.back();
                      },
                icon: isSubmitting
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save),
                label: const Text('Log Manual Access'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
