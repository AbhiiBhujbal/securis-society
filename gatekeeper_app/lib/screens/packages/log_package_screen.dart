import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';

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

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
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
      final response = await ApiClient.get('packages', params: {'date': 'today'});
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
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Form container (modern glass)
            _buildFormContainer(),
            const SizedBox(height: 28),

            // Recent packages
            _buildSectionTitle('Recent Packages Today'),
            const SizedBox(height: 12),

            if (_isLoading)
              const Center(child: CircularProgressIndicator(color: NewColors.accent))
            else if (_recentPackages.isEmpty)
              _buildEmptyState()
            else
              ..._recentPackages.map((pkg) => _buildPackageCard(Map<String, dynamic>.from(pkg))),
          ],
        ),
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
        'Log Package',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
    );
  }

  // ---------- SECTION TITLE ----------
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: NewColors.textPrimary,
      ),
    );
  }

  // ---------- FORM CONTAINER ----------
  Widget _buildFormContainer() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'New Package',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: NewColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            // Flat dropdown
            _loadingFlats
                ? const LinearProgressIndicator(color: NewColors.accent)
                : DropdownButtonFormField<String>(
              value: _selectedFlat,
              decoration: _inputDecoration('Select Flat *'),
              isExpanded: true,
              items: _flats.map((f) {
                final label = '${f['tower_name'] ?? ''} - ${f['flat_number'] ?? ''}';
                return DropdownMenuItem(
                  value: f['id']?.toString(),
                  child: Text(label),
                );
              }).toList(),
              onChanged: (v) => setState(() => _selectedFlat = v),
              validator: (v) => v == null ? 'Select a flat' : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _courierController,
              decoration: _inputDecoration('Courier Name (e.g. Amazon, Flipkart)'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _trackingController,
              decoration: _inputDecoration('Tracking Number (optional)'),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _descriptionController,
              decoration: _inputDecoration('Description (e.g. small brown box)'),
              maxLines: 2,
            ),
            const SizedBox(height: 14),

            // Photo capture
            Row(
              children: [
                GestureDetector(
                  onTap: _pickPhoto,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: NewColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: NewColors.divider),
                      image: _photo != null
                          ? DecorationImage(image: FileImage(_photo!), fit: BoxFit.cover)
                          : null,
                    ),
                    child: _photo == null
                        ? Icon(Icons.camera_alt_outlined, color: NewColors.textHint)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _photo != null ? 'Photo captured' : 'Take photo (optional)',
                  style: TextStyle(fontSize: 13, color: NewColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Submit button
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
                  backgroundColor: NewColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- INPUT DECORATION (modern) ----------
  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: NewColors.textHint, fontSize: 14),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  // ---------- EMPTY STATE ----------
  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: NewColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.inventory_2_outlined, size: 40, color: NewColors.textHint),
            const SizedBox(height: 8),
            Text(
              'No packages logged today',
              style: TextStyle(color: NewColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- PACKAGE CARD (glass) ----------
  Widget _buildPackageCard(Map<String, dynamic> pkg) {
    final flat = pkg['flat_number'] ?? '';
    final courier = pkg['courier_name'] ?? '';
    final desc = pkg['description'] ?? '';
    final time = pkg['created_at'] ?? '';
    final status = pkg['status'] ?? 'pending';

    // Status color mapping
    Color statusColor;
    Color statusBgColor;
    switch (status) {
      case 'delivered':
        statusColor = NewColors.success;
        statusBgColor = NewColors.success.withOpacity(0.12);
        break;
      case 'pending':
        statusColor = NewColors.warning;
        statusBgColor = NewColors.warning.withOpacity(0.12);
        break;
      default:
        statusColor = NewColors.textHint;
        statusBgColor = NewColors.textHint.withOpacity(0.12);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: NewColors.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.inventory_2, size: 20, color: NewColors.warning),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Flat $flat - $courier',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                if (desc.isNotEmpty)
                  Text(
                    desc,
                    style: const TextStyle(fontSize: 12, color: NewColors.textSecondary),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppHelpers.timeAgo(time),
                style: const TextStyle(fontSize: 11, color: NewColors.textHint),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}










