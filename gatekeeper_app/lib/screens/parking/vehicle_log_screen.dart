import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../utils/constants.dart';

class VehicleLogScreen extends StatefulWidget {
  const VehicleLogScreen({super.key});

  @override
  State<VehicleLogScreen> createState() => _VehicleLogScreenState();
}

class _VehicleLogScreenState extends State<VehicleLogScreen> {
  bool _isLoading = true;
  List<dynamic> _vehicles = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadVehicles();
  }

  Future<void> _loadVehicles() async {
    setState(() => _isLoading = true);
    try {
      // 🔥 FIXED: Changed 'today' to actual date
      final response = await ApiClient.get('guard/vehicle-log', params: {
        'date': _getCurrentDate(),
      });
      print('=== VEHICLE LOG RESPONSE ===');
      print(response);

      if (response['success'] == true) {
        setState(() => _vehicles = response['data'] ?? []);
        print('Vehicles loaded: ${_vehicles.length}');
      }
    } catch (e) {
      print('Error: $e');
      AppHelpers.showError('Failed to load vehicle log');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _getCurrentDate() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  List<dynamic> get _filtered {
    if (_searchQuery.isEmpty) return _vehicles;
    final q = _searchQuery.toLowerCase();
    return _vehicles.where((v) {
      final number = (v['vehicle_number'] ?? '').toString().toLowerCase();
      final flat = (v['flat_number'] ?? '').toString().toLowerCase();
      return number.contains(q) || flat.contains(q);
    }).toList();
  }

  void _showRegisterDialog() {
    final numberController = TextEditingController();
    String? selectedFlat;
    String vehicleType = 'car';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Register Vehicle Entry',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: numberController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'Vehicle Number (e.g. MH12AB1234)',
                  hintStyle: const TextStyle(color: AppColors.textHint),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: vehicleType,
                decoration: InputDecoration(
                  hintText: 'Vehicle Type',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
                items: AppConstants.vehicleTypes.map((t) {
                  return DropdownMenuItem(value: t, child: Text(t[0].toUpperCase() + t.substring(1)));
                }).toList(),
                onChanged: (v) => setSheetState(() => vehicleType = v ?? 'car'),
              ),
              const SizedBox(height: 14),
              TextField(
                onChanged: (v) => setSheetState(() => selectedFlat = v),
                decoration: InputDecoration(
                  hintText: 'Flat / Tower (optional)',
                  hintStyle: const TextStyle(color: AppColors.textHint),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    if (numberController.text.trim().isEmpty) {
                      AppHelpers.showError('Vehicle number is required');
                      return;
                    }
                    Get.back();
                    try {
                      final response = await ApiClient.post('guard/register-vehicle', body: {
                        'vehicle_number': numberController.text.trim(),
                        'vehicle_type': vehicleType,
                        'flat_number': selectedFlat ?? '',
                      });
                      if (response['success'] == true) {
                        AppHelpers.showSuccess('Vehicle entry registered');
                        _loadVehicles();
                      } else {
                        AppHelpers.showError(response['message'] ?? 'Failed');
                      }
                    } catch (e) {
                      AppHelpers.showError('Failed to register entry');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: const Text('Register Entry', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _markExit(Map<String, dynamic> vehicle) async {
    try {
      final response = await ApiClient.post('guard/vehicle-checkout/${vehicle['id']}');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Vehicle exit recorded');
        _loadVehicles();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed');
      }
    } catch (e) {
      AppHelpers.showError('Failed to record exit');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Vehicle Log', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showRegisterDialog,
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Entry', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          // Search
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search by vehicle number or flat...',
                hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: AppColors.textHint),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                isDense: true,
              ),
            ),
          ),

          // List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : _filtered.isEmpty
                ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.directions_car_outlined, size: 56, color: AppColors.textHint),
                  const SizedBox(height: 12),
                  Text('No vehicle entries', style: TextStyle(fontSize: 15, color: AppColors.textSecondary)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadVehicles,
              color: AppColors.accent,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filtered.length,
                itemBuilder: (context, i) {
                  final v = Map<String, dynamic>.from(_filtered[i]);
                  return _buildVehicleCard(v);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleCard(Map<String, dynamic> v) {
    final number = v['vehicle_number'] ?? 'Unknown';
    final flat = v['flat_number'] ?? '';
    final type = v['vehicle_type'] ?? 'car';
    final entry = v['entry_time'] ?? '';
    final exit = v['exit_time'] ?? '';
    final isInside = exit == null || exit.isEmpty;

    IconData typeIcon;
    switch (type) {
      case 'bike':
      case 'scooter':
        typeIcon = Icons.two_wheeler;
        break;
      case 'bicycle':
        typeIcon = Icons.pedal_bike;
        break;
      default:
        typeIcon = Icons.directions_car;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isInside
                  ? AppColors.success.withOpacity(0.1)
                  : AppColors.textHint.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(typeIcon, color: isInside ? AppColors.success : AppColors.textHint, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(number, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (flat.isNotEmpty)
                      Text('Flat $flat', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    if (flat.isNotEmpty) const SizedBox(width: 8),
                    Text(
                      type[0].toUpperCase() + type.substring(1),
                      style: const TextStyle(fontSize: 12, color: AppColors.textHint),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.login, size: 12, color: AppColors.success),
                    const SizedBox(width: 4),
                    Text(entry.isNotEmpty ? AppHelpers.formatTime(entry) : '-', style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                    if (exit != null && exit.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Icon(Icons.logout, size: 12, color: AppColors.info),
                      const SizedBox(width: 4),
                      Text(AppHelpers.formatTime(exit), style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (isInside)
            SizedBox(
              height: 34,
              child: ElevatedButton(
                onPressed: () => _markExit(v),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.warning,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  elevation: 0,
                ),
                child: const Text('Exit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.textHint.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text('EXITED', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textHint)),
            ),
        ],
      ),
    );
  }
}