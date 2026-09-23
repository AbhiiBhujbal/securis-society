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
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadFacilities();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  Future<void> _loadFacilities() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('facilities');
      setState(() => _facilities = response['data'] ?? []);
    } catch (e) {
      AppHelpers.showError('Failed to load facilities');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleActive(dynamic id, bool active) async {
    try {
      final response = await ApiClient.put('facilities/$id', body: {'is_active': active});
      if (response['success'] == true) {
        AppHelpers.showSuccess(active ? 'Facility activated' : 'Facility deactivated');
        _loadFacilities();
      }
    } catch (e) {
      AppHelpers.showError('Failed to update');
    }
  }

  // ─── GLASS‑MORPHIC DIALOG WITH EQUAL BUTTONS ──────────────────────
  void _showFacilityDialog({Map<String, dynamic>? facility}) {
    final nameController = TextEditingController(text: facility?['name'] ?? '');
    final capacityController = TextEditingController(
        text: (facility?['capacity'] ?? '').toString());
    final descController =
    TextEditingController(text: facility?['description'] ?? '');
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.textHint.withOpacity(0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ─── Header ──────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        facility == null ? Icons.add_location_alt : Icons.edit,
                        color: Colors.white,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        facility == null ? 'Add Facility' : 'Edit Facility',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                // ─── Form body (scrollable to avoid overflow) ──────
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildTextField(
                            controller: nameController,
                            label: 'Name',
                            icon: Icons.apartment,
                            validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            controller: capacityController,
                            label: 'Capacity',
                            icon: Icons.people_outline,
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            controller: descController,
                            label: 'Description',
                            icon: Icons.description,
                            maxLines: 3,
                          ),
                          const SizedBox(height: 24),
                          // ─── Both buttons (same gradient style) ──
                          Row(
                            children: [
                              Expanded(
                                flex: 1,
                                child: ElevatedButton(
                                  onPressed: () => Get.back(),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                  child: Ink(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
                                      ),
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      alignment: Alignment.center,
                                      child: const Text(
                                        'Cancel',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 1,
                                child: ElevatedButton(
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
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                  child: Ink(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
                                      ),
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      alignment: Alignment.center,
                                      child: const Text(
                                        'Save',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: true,
    );
  }

  // ─── Custom text field with icon ──────────────────────────────────
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      validator: validator,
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
          ? await ApiClient.put('facilities/$id', body: body)
          : await ApiClient.post('facilities', body: body);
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
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
            ),
          ),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_border),
            onPressed: () => Get.toNamed('/booking-requests'),
            tooltip: 'Booking Requests',
          ),
        ],
      ),
      floatingActionButton: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.8, end: 1.0),
        duration: const Duration(milliseconds: 500),
        curve: Curves.elasticOut,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: FloatingActionButton(
              onPressed: () => _showFacilityDialog(),
              backgroundColor: AppColors.accent,
              child: const Icon(Icons.add, color: Colors.white),
            ),
          );
        },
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
        color: AppColors.primary,
        child: AnimatedOpacity(
          opacity: _visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _facilities.length,
            itemBuilder: (_, i) => _buildFacilityTile(_facilities[i], i),
          ),
        ),
      ),
    );
  }

  Widget _buildFacilityTile(Map<String, dynamic> facility, int index) {
    final isActive = facility['is_active'] == true;
    final color = isActive ? AppColors.success : AppColors.textHint;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border(
                left: BorderSide(color: color, width: 4),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.meeting_room, color: color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        facility['name'] ?? '',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Capacity: ${facility['capacity'] ?? 'N/A'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: isActive,
                  onChanged: (val) => _toggleActive(facility['id'], val),
                  activeColor: AppColors.success,
                  inactiveThumbColor: AppColors.textHint,
                  trackColor: MaterialStateProperty.resolveWith((states) {
                    if (states.contains(MaterialState.selected)) {
                      return AppColors.success.withOpacity(0.4);
                    }
                    return AppColors.textHint.withOpacity(0.2);
                  }),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: AppColors.textSecondary,
                  onPressed: () => _showFacilityDialog(facility: facility),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}







