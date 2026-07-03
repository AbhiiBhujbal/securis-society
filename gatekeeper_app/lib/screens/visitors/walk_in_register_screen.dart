import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

class WalkInRegisterScreen extends StatefulWidget {
  const WalkInRegisterScreen({super.key});

  @override
  State<WalkInRegisterScreen> createState() => _WalkInRegisterScreenState();
}

class _WalkInRegisterScreenState extends State<WalkInRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _vehicleController = TextEditingController();
  String _purpose = 'guest';
  String? _selectedFlat;
  File? _photo;
  bool _isLoading = false;
  bool _loadingFlats = true;
  List<Map<String, dynamic>> _flats = [];

  @override
  void initState() {
    super.initState();
    _loadFlats();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _vehicleController.dispose();
    super.dispose();
  }

  Future<void> _loadFlats() async {
    try {
      final response = await ApiClient.get('guard/flats');
      if (response['success'] == true) {
        setState(() {
          _flats = List<Map<String, dynamic>>.from(response['data'] ?? []);
        });
      }
    } catch (_) {}
    setState(() => _loadingFlats = false);
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 70);
      if (picked != null) {
        setState(() => _photo = File(picked.path));
      }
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

    setState(() => _isLoading = true);
    try {
      Map<String, dynamic> response;

      if (_photo != null) {
        response = await ApiClient.uploadFiles(
          'guard/register-walkin',
          fields: {
            'name': _nameController.text.trim(),
            'phone': '+91${_phoneController.text.trim()}',
            'purpose': _purpose,
            'flat_id': _selectedFlat!,
            'vehicle_number': _vehicleController.text.trim(),
          },
          files: {'photo': _photo!},
        );
      } else {
        response = await ApiClient.post('guard/register-walkin', body: {
          'name': _nameController.text.trim(),
          'phone': '+91${_phoneController.text.trim()}',
          'purpose': _purpose,
          'flat_id': _selectedFlat,
          'vehicle_number': _vehicleController.text.trim(),
        });
      }

      if (response['success'] == true) {
        AppHelpers.showSuccess('Walk-in visitor registered');
        Get.back();
      } else {
        AppHelpers.showError(response['message'] ?? 'Registration failed');
      }
    } catch (e) {
      AppHelpers.showError('Failed to register visitor');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Register Walk-in', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo capture
              Center(
                child: GestureDetector(
                  onTap: _pickPhoto,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.divider, width: 1.5),
                      image: _photo != null
                          ? DecorationImage(image: FileImage(_photo!), fit: BoxFit.cover)
                          : null,
                    ),
                    child: _photo == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_alt_outlined, size: 32, color: AppColors.textHint),
                              const SizedBox(height: 4),
                              Text('Photo', style: TextStyle(fontSize: 11, color: AppColors.textHint)),
                            ],
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Name
              _buildLabel('Visitor Name *'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration('Enter visitor name'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 18),

              // Phone
              _buildLabel('Phone Number *'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                decoration: _inputDecoration('10-digit phone number', prefix: '+91 '),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Phone is required';
                  if (v.length != 10) return 'Enter valid 10-digit number';
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Purpose / Visitor type
              _buildLabel('Visitor Type *'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _purpose,
                decoration: _inputDecoration('Select type'),
                items: AppConstants.visitorTypes.map((t) {
                  return DropdownMenuItem(
                    value: t,
                    child: Text(t[0].toUpperCase() + t.substring(1)),
                  );
                }).toList(),
                onChanged: (v) => setState(() => _purpose = v ?? 'guest'),
              ),
              const SizedBox(height: 18),

              // Flat
              _buildLabel('Flat *'),
              const SizedBox(height: 6),
              _loadingFlats
                  ? const LinearProgressIndicator(color: AppColors.accent)
                  : DropdownButtonFormField<String>(
                      value: _selectedFlat,
                      decoration: _inputDecoration('Select flat'),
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
              const SizedBox(height: 18),

              // Vehicle number
              _buildLabel('Vehicle Number (optional)'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _vehicleController,
                textCapitalization: TextCapitalization.characters,
                decoration: _inputDecoration('e.g. MH12AB1234'),
              ),
              const SizedBox(height: 32),

              // Submit
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : const Text('Register Visitor', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
    );
  }

  InputDecoration _inputDecoration(String hint, {String? prefix}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefix,
      hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}
