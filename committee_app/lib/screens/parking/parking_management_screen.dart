import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class ParkingManagementScreen extends StatefulWidget {
  const ParkingManagementScreen({super.key});

  @override
  State<ParkingManagementScreen> createState() =>
      _ParkingManagementScreenState();
}

class _ParkingManagementScreenState extends State<ParkingManagementScreen> {
  bool _isLoading = true;
  List<dynamic> _slots = [];
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final response = await ApiClient.get('parking/overview');

      if (response['success'] == true) {
        setState(() {
          _slots = List<Map<String, dynamic>>.from(response['data']);

          _stats = {
            'total': _slots.length,
            'assigned':
            _slots.where((e) => e['status'] == 'assigned').length,
            'available':
            _slots.where((e) => e['status'] == 'available').length,
          };
        });
      }
    } catch (e) {
      AppHelpers.showError('Failed to load parking data');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Parking Management'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.warning_amber),
            onPressed: () => Get.toNamed('/parking-violations'),
            tooltip: 'Violations',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats
                    Row(
                      children: [
                        _buildStatCard('Total Slots',
                            '${_stats['total'] ?? 0}', AppColors.info),
                        const SizedBox(width: 8),
                        _buildStatCard('Assigned',
                            '${_stats['assigned'] ?? 0}', AppColors.success),
                        const SizedBox(width: 8),
                        _buildStatCard('Available',
                            '${_stats['available'] ?? 0}', AppColors.warning),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text('Parking Slots',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 12),
                    if (_slots.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                            child: Text('No parking slots configured',
                                style:
                                    TextStyle(color: AppColors.textHint))),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: _slots.length,
                        itemBuilder: (_, i) => _buildSlotCard(_slots[i]),
                      ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildSlotCard(Map<String, dynamic> slot) {
    final isOccupied = slot['status'] == 'assigned';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isOccupied
            ? AppColors.error.withOpacity(0.08)
            : AppColors.success.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOccupied
              ? AppColors.error.withOpacity(0.3)
              : AppColors.success.withOpacity(0.3),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isOccupied ? Icons.directions_car : Icons.local_parking,
            color: isOccupied ? AppColors.error : AppColors.success,
            size: 28,
          ),
          const SizedBox(height: 6),
          Text(
            slot['slot_number'] ?? '',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isOccupied
                ? (slot['flat']?['flat_number'] ?? 'Assigned')
                : 'Available',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isOccupied ? AppColors.error : AppColors.success,
            ),
          ),
          if (isOccupied && slot['vehicle_number'] != null) ...[
            const SizedBox(height: 2),
            Text(
              slot['vehicle_number'],
              style: const TextStyle(
                  fontSize: 9, color: AppColors.textHint),
            ),
          ],
        ],
      ),
    );
  }
}
