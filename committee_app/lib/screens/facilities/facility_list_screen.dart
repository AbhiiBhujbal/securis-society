import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class FacilityListScreen extends StatefulWidget {
  const FacilityListScreen({super.key});

  @override
  State<FacilityListScreen> createState() => _FacilityListScreenState();
}

class _FacilityListScreenState extends State<FacilityListScreen> {
  bool _isLoading = true;
  List<dynamic> _facilities = [];

  @override
  void initState() {
    super.initState();
    _loadFacilities();
  }

  Future<void> _loadFacilities() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/facilities');
      setState(() => _facilities = response['data'] ?? []);
    } catch (e) {
      AppHelpers.showError('Failed to load facilities');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleActive(dynamic id, bool active) async {
    try {
      final response = await ApiClient.post('committee/facilities/$id/toggle',
          body: {'is_active': active});
      if (response['success'] == true) {
        AppHelpers.showSuccess(active ? 'Facility activated' : 'Facility deactivated');
        _loadFacilities();
      }
    } catch (e) {
      AppHelpers.showError('Failed to update');
    }
  }

  void _showFacilityDialog({Map<String, dynamic>? facility}) {
    final nameController = TextEditingController(text: facility?['name'] ?? '');
    final capacityController = TextEditingController(
        text: (facility?['capacity'] ?? '').toString());
    final descController =
        TextEditingController(text: facility?['description'] ?? '');
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      AlertDialog(
        title: Text(facility == null ? 'Add Facility' : 'Edit Facility'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                      labelText: 'Name', border: OutlineInputBorder()),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: capacityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Capacity', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'Description', border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Get.back();
              await _saveFacility(
                id: facility?['id'],
                name: nameController.text.trim(),
                capacity: int.tryParse(capacityController.text) ?? 0,
                description: descController.text.trim(),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _saveFacility({
    dynamic id,
    required String name,
    required int capacity,
    required String description,
  }) async {
    try {
      final body = {'name': name, 'capacity': capacity, 'description': description};
      final response = id != null
          ? await ApiClient.post('committee/facilities/$id', body: body)
          : await ApiClient.post('committee/facilities', body: body);
      if (response['success'] == true) {
        AppHelpers.showSuccess('Facility saved');
        _loadFacilities();
      }
    } catch (e) {
      AppHelpers.showError('Failed to save');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Facilities'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_border),
            onPressed: () => Get.toNamed('/booking-requests'),
            tooltip: 'Booking Requests',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showFacilityDialog(),
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _facilities.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.meeting_room_outlined,
                          size: 56, color: AppColors.textHint),
                      SizedBox(height: 12),
                      Text('No facilities added',
                          style: TextStyle(color: AppColors.textSecondary)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadFacilities,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _facilities.length,
                    itemBuilder: (_, i) => _buildFacilityTile(_facilities[i]),
                  ),
                ),
    );
  }

  Widget _buildFacilityTile(Map<String, dynamic> facility) {
    final isActive = facility['is_active'] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (isActive ? AppColors.success : AppColors.textHint)
                  .withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.meeting_room,
                color: isActive ? AppColors.success : AppColors.textHint,
                size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(facility['name'] ?? '',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 3),
                Text(
                  'Capacity: ${facility['capacity'] ?? 'N/A'}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Switch(
            value: isActive,
            onChanged: (val) => _toggleActive(facility['id'], val),
            activeColor: AppColors.success,
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            color: AppColors.textSecondary,
            onPressed: () => _showFacilityDialog(facility: facility),
          ),
        ],
      ),
    );
  }
}
