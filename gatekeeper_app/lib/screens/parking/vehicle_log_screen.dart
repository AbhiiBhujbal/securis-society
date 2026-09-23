import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';
import '../../utils/constants.dart';

// ========== Consistent color palette (sunset theme) ==========
class NewColors {
  static const Color primary = Color(0xFF2C3E7A);
  static const Color primaryDark = Color(0xFF1A235A);
  static const Color accent = Color(0xFFFF6B35);
  static const Color accent2 = Color(0xFF38B2AC);
  static const Color background = Color(0xFFF9FAFB);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1A202C);
  static const Color textSecondary = Color(0xFF4A5568);
  static const Color textHint = Color(0xFFA0AEC0);
  static const Color divider = Color(0xFFE2E8F0);
  static const Color error = Color(0xFFE53E3E);
  static const Color success = Color(0xFF38A169);
  static const Color info = Color(0xFF3182CE);
  static const Color warning = Color(0xFFD69E2E);
  static const Color shadow = Color(0x1A000000);
}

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

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
  Future<void> _loadVehicles() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('guard/vehicle-log', params: {
        'date': _getCurrentDate(),
      });
      if (response['success'] == true) {
        setState(() => _vehicles = response['data'] ?? []);
      }
    } catch (e) {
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
            color: NewColors.surface,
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
                  decoration: BoxDecoration(
                    color: NewColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Register Vehicle Entry',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: NewColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: numberController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'Vehicle Number (e.g. MH12AB1234)',
                  hintStyle: TextStyle(color: NewColors.textHint),
                  filled: true,
                  fillColor: NewColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: NewColors.accent, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: vehicleType,
                decoration: InputDecoration(
                  hintText: 'Vehicle Type',
                  filled: true,
                  fillColor: NewColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: NewColors.accent, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
                items: AppConstants.vehicleTypes.map((t) {
                  return DropdownMenuItem(
                    value: t,
                    child: Text(t[0].toUpperCase() + t.substring(1)),
                  );
                }).toList(),
                onChanged: (v) => setSheetState(() => vehicleType = v ?? 'car'),
              ),
              const SizedBox(height: 14),
              TextField(
                onChanged: (v) => setSheetState(() => selectedFlat = v),
                decoration: InputDecoration(
                  hintText: 'Flat / Tower (optional)',
                  hintStyle: TextStyle(color: NewColors.textHint),
                  filled: true,
                  fillColor: NewColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: NewColors.accent, width: 1.5),
                  ),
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
                    backgroundColor: NewColors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Register Entry',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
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
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      floatingActionButton: _buildFAB(),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: NewColors.accent))
                : _filtered.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
              onRefresh: _loadVehicles,
              color: NewColors.accent,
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

  // ---------- APP BAR (gradient) ----------
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [NewColors.primary, NewColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      title: const Text(
        'Vehicle Log',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
    );
  }

  // ---------- SEARCH BAR (modern) ----------
  Widget _buildSearchBar() {
    return Container(
      color: NewColors.surface,
      padding: const EdgeInsets.all(16),
      child: TextField(
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          hintText: 'Search by vehicle number or flat...',
          hintStyle: TextStyle(color: NewColors.textHint, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: NewColors.textHint),
          filled: true,
          fillColor: NewColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: NewColors.accent, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          isDense: true,
        ),
      ),
    );
  }

  // ---------- EMPTY STATE ----------
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.directions_car_outlined, size: 56, color: NewColors.textHint),
          const SizedBox(height: 12),
          Text(
            'No vehicle entries',
            style: TextStyle(fontSize: 15, color: NewColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------- FLOATING ACTION BUTTON (glass style) ----------
  Widget _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: _showRegisterDialog,
      backgroundColor: NewColors.accent,
      foregroundColor: Colors.white,
      elevation: 4,
      icon: const Icon(Icons.add),
      label: const Text(
        'New Entry',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  // ---------- VEHICLE CARD (glass‑morphism) ----------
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

    // Status colours
    Color statusColor = isInside ? NewColors.success : NewColors.textHint;
    Color statusBgColor = isInside
        ? NewColors.success.withOpacity(0.1)
        : NewColors.textHint.withOpacity(0.1);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statusBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(typeIcon, color: statusColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  number,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: NewColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (flat.isNotEmpty)
                      Text(
                        'Flat $flat',
                        style: const TextStyle(fontSize: 12, color: NewColors.textSecondary),
                      ),
                    if (flat.isNotEmpty) const SizedBox(width: 8),
                    Text(
                      type[0].toUpperCase() + type.substring(1),
                      style: const TextStyle(fontSize: 12, color: NewColors.textHint),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.login, size: 12, color: NewColors.success),
                    const SizedBox(width: 4),
                    Text(
                      entry.isNotEmpty ? AppHelpers.formatTime(entry) : '-',
                      style: const TextStyle(fontSize: 11, color: NewColors.textHint),
                    ),
                    if (exit != null && exit.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Icon(Icons.logout, size: 12, color: NewColors.info),
                      const SizedBox(width: 4),
                      Text(
                        AppHelpers.formatTime(exit),
                        style: const TextStyle(fontSize: 11, color: NewColors.textHint),
                      ),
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
                  backgroundColor: NewColors.warning,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  elevation: 0,
                ),
                child: const Text(
                  'Exit',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: NewColors.textHint.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'EXITED',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: NewColors.textHint,
                ),
              ),
            ),
        ],
      ),
    );
  }
}






