import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class LogPackageScreen extends StatefulWidget {
  const LogPackageScreen({super.key});

  @override
  State<LogPackageScreen> createState() => _LogPackageScreenState();
}

class _LogPackageScreenState extends State<LogPackageScreen> {
  final _formKey = GlobalKey<FormState>();
  final _courierController = TextEditingController();
  final _trackingController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _selectedFlat;
  File? _photo;
  bool _isSubmitting = false;
  bool _isLoading = true;
  bool _loadingFlats = true;
  List<Map<String, dynamic>> _flats = [];
  List<dynamic> _recentPackages = [];

  @override
  void initState() {
    super.initState();
    _loadFlats();
    _loadRecentPackages();
  }

  @override
  void dispose() {
    _courierController.dispose();
    _trackingController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadFlats() async {
    try {
      final response = await ApiClient.get('guard/flats');
      if (response['success'] == true) {
        setState(() => _flats = List<Map<String, dynamic>>.from(response['data'] ?? []));
      }
    } catch (_) {}
    setState(() => _loadingFlats = false);
  }

  Future<void> _loadRecentPackages() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('guard/packages', params: {'date': 'today'});
      if (response['success'] == true) {
        setState(() => _recentPackages = response['data'] ?? []);
      }
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 70);
      if (picked != null) setState(() => _photo = File(picked.path));
    } catch (e) {
      AppHelpers.showError('Failed to capture photo');
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFlat == null) {
      AppHelpers.showError('Please select a flat');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      Map<String, dynamic> response;
      if (_photo != null) {
        response = await ApiClient.uploadFiles(
          'guard/log-package',
          fields: {
            'flat_id': _selectedFlat!,
            'courier_name': _courierController.text.trim(),
            'tracking_number': _trackingController.text.trim(),
            'description': _descriptionController.text.trim(),
          },
          files: {'photo': _photo!},
        );
      } else {
        response = await ApiClient.post('guard/log-package', body: {
          'flat_id': _selectedFlat,
          'courier_name': _courierController.text.trim(),
          'tracking_number': _trackingController.text.trim(),
          'description': _descriptionController.text.trim(),
        });
      }

      if (response['success'] == true) {
        AppHelpers.showSuccess('Package logged & resident notified');
        _formKey.currentState!.reset();
        _courierController.clear();
        _trackingController.clear();
        _descriptionController.clear();
        setState(() {
          _photo = null;
          _selectedFlat = null;
        });
        _loadRecentPackages();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to log package');
      }
    } catch (e) {
      AppHelpers.showError('Failed to log package');
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Log Package', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Form
            Form(
              key: _formKey,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'New Package',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 16),

                    // Flat
                    _loadingFlats
                        ? const LinearProgressIndicator(color: AppColors.accent)
                        : DropdownButtonFormField<String>(
                            value: _selectedFlat,
                            decoration: _inputDeco('Select Flat *'),
                            isExpanded: true,
                            items: _flats.map((f) {
                              final label = '${f['tower_name'] ?? ''} - ${f['flat_number'] ?? ''}';
                              return DropdownMenuItem(value: f['id']?.toString(), child: Text(label));
                            }).toList(),
                            onChanged: (v) => setState(() => _selectedFlat = v),
                            validator: (v) => v == null ? 'Select a flat' : null,
                          ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _courierController,
                      decoration: _inputDeco('Courier Name (e.g. Amazon, Flipkart)'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _trackingController,
                      decoration: _inputDeco('Tracking Number (optional)'),
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _descriptionController,
                      decoration: _inputDeco('Description (e.g. small brown box)'),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 14),

                    // Photo
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _pickPhoto,
                          child: Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.divider),
                              image: _photo != null
                                  ? DecorationImage(image: FileImage(_photo!), fit: BoxFit.cover)
                                  : null,
                            ),
                            child: _photo == null
                                ? const Icon(Icons.camera_alt_outlined, color: AppColors.textHint)
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _photo != null ? 'Photo captured' : 'Take photo (optional)',
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.inventory_2),
                        label: Text(
                          _isSubmitting ? 'Logging...' : 'Log Package',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Recent packages
            const SizedBox(height: 28),
            const Text(
              'Recent Packages Today',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),

            if (_isLoading)
              const Center(child: CircularProgressIndicator(color: AppColors.accent))
            else if (_recentPackages.isEmpty)
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 40, color: AppColors.textHint),
                      const SizedBox(height: 8),
                      Text('No packages logged today', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
              )
            else
              ...List.generate(_recentPackages.length, (i) {
                final pkg = Map<String, dynamic>.from(_recentPackages[i]);
                return _buildPackageCard(pkg);
              }),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
      filled: true,
      fillColor: AppColors.background,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  Widget _buildPackageCard(Map<String, dynamic> pkg) {
    final flat = pkg['flat_number'] ?? '';
    final courier = pkg['courier_name'] ?? '';
    final desc = pkg['description'] ?? '';
    final time = pkg['created_at'] ?? '';
    final status = pkg['status'] ?? 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.inventory_2, size: 20, color: AppColors.warning),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Flat $flat - $courier', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                if (desc.isNotEmpty)
                  Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(AppHelpers.timeAgo(time), style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppHelpers.getStatusBgColor(status),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppHelpers.getStatusColor(status)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
