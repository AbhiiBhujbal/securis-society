import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  bool isLoading = true;
  List<Map<String, dynamic>> vehicles = [];

  @override
  void initState() {
    super.initState();
    _fetchVehicles();
  }

  Future<void> _fetchVehicles() async {
    setState(() => isLoading = true);

    final response = await ApiClient.get('resident/vehicles');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        vehicles = data.map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to load vehicles');
    }

    setState(() => isLoading = false);
  }

  void _showVehicleDialog({Map<String, dynamic>? vehicle}) {
    final numberCtrl =
    TextEditingController(text: vehicle?['vehicle_number'] ?? '');
    final modelCtrl =
    TextEditingController(text: vehicle?['model'] ?? '');
    final colorCtrl =
    TextEditingController(text: vehicle?['color'] ?? '');
    String selectedType = vehicle?['vehicle_type'] ?? 'car';
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    Get.dialog(
      StatefulBuilder(builder: (context, setDialogState) {
        return AlertDialog(
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            vehicle == null ? 'Add Vehicle' : 'Edit Vehicle',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🚗 Vehicle Type',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                        const BorderSide(color: AppColors.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                        const BorderSide(color: AppColors.divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                        const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                    items: AppConstants.vehicleTypes
                        .map((t) => DropdownMenuItem(
                      value: t,
                      child: Text(t.capitalizeFirst ?? t),
                    ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() => selectedType = v);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    label: '🔢 Vehicle Number *',
                    hint: 'e.g. MH01AB1234',
                    controller: numberCtrl,
                    validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    label: '🚙 Model',
                    hint: 'e.g. Honda City',
                    controller: modelCtrl,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    label: '🎨 Color',
                    hint: 'e.g. White',
                    controller: colorCtrl,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
            CustomButton(
              text: vehicle == null ? '✅ Add' : '✅ Save',
              width: 100,
              height: 50,
              isLoading: isSaving,
              color: const Color(0xFFFF8F00),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;

                setDialogState(() => isSaving = true);

                final body = {
                  'vehicle_type': selectedType,
                  'vehicle_number': numberCtrl.text.trim(),
                  'model': modelCtrl.text.trim(),
                  'color': colorCtrl.text.trim(),
                };

                Map<String, dynamic> response;
                if (vehicle == null) {
                  response =
                  await ApiClient.post('resident/vehicles', body: body);
                } else {
                  response = await ApiClient.put(
                      'resident/vehicles/${vehicle['id']}',
                      body: body);
                }

                setDialogState(() => isSaving = false);

                if (response['success'] == true) {
                  Get.back();
                  AppHelpers.showSuccess(vehicle == null
                      ? 'Vehicle added successfully'
                      : 'Vehicle updated successfully');
                  _fetchVehicles();
                } else {
                  AppHelpers.showError(
                      response['message'] ?? 'Operation failed');
                }
              },
            ),
          ],
        );
      }),
    );
  }

  Future<void> _deleteVehicle(int id) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Vehicle'),
        content: const Text('Are you sure you want to remove this vehicle?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final response = await ApiClient.delete('resident/vehicles/$id');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Vehicle removed successfully');
        _fetchVehicles();
      } else {
        AppHelpers.showError(
            response['message'] ?? 'Failed to remove vehicle');
      }
    }
  }

  IconData _getVehicleIcon(String type) {
    switch (type.toLowerCase()) {
      case 'car':
        return Icons.directions_car;
      case 'bike':
        return Icons.two_wheeler;
      case 'scooter':
        return Icons.electric_scooter;
      case 'bicycle':
        return Icons.pedal_bike;
      default:
        return Icons.commute;
    }
  }

  Color _getVehicleColor(String type) {
    switch (type.toLowerCase()) {
      case 'car':
        return AppColors.primary;
      case 'bike':
        return const Color(0xFF2E7D32); // Green
      case 'scooter':
        return const Color(0xFF6A1B9A); // Purple
      case 'bicycle':
        return const Color(0xFFE65100); // Orange
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ---- Curved Header ----
          ClipPath(
            clipper: _CurvedHeaderClipper(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A237E),
                    Color(0xFF0D47A1),
                    Color(0xFF1976D2),
                    Color(0xFF42A5F5),
                  ],
                  stops: [0.0, 0.3, 0.6, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 4),
                        const Text(
                          'Vehicles',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '🚗 Manage your vehicles',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---- Main Content ----
          Expanded(
            child: isLoading
                ? const LoadingWidget(message: 'Loading vehicles...')
                : vehicles.isEmpty
                ? EmptyStateWidget(
              icon: Icons.directions_car_outlined,
              title: 'No Vehicles',
              subtitle: 'Add your vehicles here',
              buttonText: 'Add Vehicle',
              onButtonPressed: () => _showVehicleDialog(),
            )
                : RefreshIndicator(
              onRefresh: () => _fetchVehicles(),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: vehicles.length,
                itemBuilder: (context, index) {
                  final vehicle = vehicles[index];
                  return _buildVehicleCard(vehicle);
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showVehicleDialog(),
        backgroundColor: const Color(0xFFFF8F00),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // ---- Modern Vehicle Card with left border ----
  Widget _buildVehicleCard(Map<String, dynamic> vehicle) {
    final type = vehicle['vehicle_type'] ?? 'car';
    final number = vehicle['vehicle_number'] ?? '';
    final model = vehicle['model'] ?? '';
    final color = vehicle['color'] ?? '';
    final borderColor = _getVehicleColor(type);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: borderColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: borderColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _getVehicleIcon(type),
                color: borderColor,
                size: 24,
              ),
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
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: borderColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          type.isNotEmpty
                              ? type[0].toUpperCase() + type.substring(1)
                              : '',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: borderColor,
                          ),
                        ),
                      ),
                      if (model.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Text(
                          model,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (color.isNotEmpty) ...[
                        const Text(' | ',
                            style:
                            TextStyle(color: AppColors.textSecondary)),
                        Text(
                          color,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert,
                  color: AppColors.textSecondary),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onSelected: (value) {
                if (value == 'edit') {
                  _showVehicleDialog(vehicle: vehicle);
                } else if (value == 'delete') {
                  _deleteVehicle(vehicle['id']);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 18, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 18, color: AppColors.error),
                      SizedBox(width: 8),
                      Text('Delete',
                          style: TextStyle(color: AppColors.error)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Curved Header Clipper ----
class _CurvedHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 30);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height + 10,
      size.width * 0.5,
      size.height - 15,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 20,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}












