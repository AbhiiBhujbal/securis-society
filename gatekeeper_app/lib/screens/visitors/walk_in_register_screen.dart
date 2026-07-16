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
  int? _selectedFlatId; // ✅ stores the flat ID (integer)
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
    if (!mounted) return;
    setState(() => _loadingFlats = true);
    try {
      final response = await ApiClient.get('guard/flats');
      if (response['success'] == true && response['data'] != null) {
        final flatsData = response['data'];
        if (flatsData is List && flatsData.isNotEmpty) {
          if (mounted) {
            setState(() {
              _flats = List<Map<String, dynamic>>.from(flatsData);
            });
          }
        } else {
          _setHardcodedFlats();
        }
      } else {
        _setHardcodedFlats();
      }
    } catch (e) {
      debugPrint('Error loading flats: $e');
      _setHardcodedFlats();
    } finally {
      if (mounted) {
        setState(() => _loadingFlats = false);
      }
    }
  }

  // Fallback flats – generates fake IDs for demo
  void _setHardcodedFlats() {
    if (!mounted) return;
    setState(() {
      _flats = [
        {'id': 1, 'flat_number': 'A-101', 'tower_name': 'Tower A'},
        {'id': 2, 'flat_number': 'A-102', 'tower_name': 'Tower A'},
        {'id': 3, 'flat_number': 'A-103', 'tower_name': 'Tower A'},
        {'id': 4, 'flat_number': 'A-104', 'tower_name': 'Tower A'},
        {'id': 5, 'flat_number': 'A-201', 'tower_name': 'Tower A'},
        {'id': 6, 'flat_number': 'A-202', 'tower_name': 'Tower A'},
        {'id': 7, 'flat_number': 'A-203', 'tower_name': 'Tower A'},
        {'id': 8, 'flat_number': 'A-204', 'tower_name': 'Tower A'},
        {'id': 9, 'flat_number': 'A-301', 'tower_name': 'Tower A'},
        {'id': 10, 'flat_number': 'A-302', 'tower_name': 'Tower A'},
        {'id': 11, 'flat_number': 'B-101', 'tower_name': 'Tower B'},
        {'id': 12, 'flat_number': 'B-102', 'tower_name': 'Tower B'},
        {'id': 13, 'flat_number': 'C-101', 'tower_name': 'Tower C'},
        {'id': 14, 'flat_number': 'C-102', 'tower_name': 'Tower C'},
      ];
    });
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
      );
      if (picked != null && mounted) {
        setState(() => _photo = File(picked.path));
      }
    } catch (e) {
      if (mounted) {
        AppHelpers.showError('Failed to capture photo');
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedFlatId == null) {
      AppHelpers.showError('Please select a flat');
      return;
    }

    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      // Clean phone number
      String phone = _phoneController.text.trim();
      if (phone.startsWith('+91')) phone = phone.substring(3);

      // Build request data
      final Map<String, String> requestData = {
        'name': _nameController.text.trim(),
        'phone': phone,
        'purpose': _purpose,
        'flat_id': _selectedFlatId.toString(),
        'visitor_type': _purpose,
        'vehicle_number': _vehicleController.text.trim(),
      };

      debugPrint('=== SUBMITTING VISITOR ===');
      debugPrint(requestData.toString());

      Map<String, dynamic> response;

      if (_photo != null) {
        // Upload with photo
        response = await ApiClient.uploadFiles(
          'guard/walk-in',
          fields: requestData,
          files: {'photo': _photo!},
        );
      } else {
        // No photo – pass fields only
        response = await ApiClient.uploadFiles(
          'guard/walk-in',
          fields: requestData,
        );
      }

      debugPrint('=== VISITOR REGISTRATION RESPONSE ===');
      debugPrint(response.toString());

      if (response['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 24),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Visitor registered successfully!',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
            ),
          );

          await Future.delayed(const Duration(milliseconds: 800));
          if (mounted) {
            Get.back(result: true);
          }
        }
      } else {
        if (mounted) {
          AppHelpers.showError(response['message'] ?? 'Registration failed');
        }
      }
    } catch (e) {
      debugPrint('Registration error: $e');
      if (mounted) {
        AppHelpers.showError('Failed to register visitor: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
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
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: _inputDecoration('10-digit phone number', prefix: '+91 '),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Phone is required';
                  if (v.length != 10) return 'Enter valid 10-digit number';
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Purpose / Visitor type – now using String type
              _buildLabel('Visitor Type *'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _purpose,
                decoration: _inputDecoration('Select type'),
                items: AppConstants.visitorTypes.map((t) {
                  return DropdownMenuItem<String>(
                    value: t,
                    child: Text(t[0].toUpperCase() + t.substring(1)),
                  );
                }).toList(),
                onChanged: (v) {
                  if (mounted) {
                    setState(() => _purpose = v ?? 'guest');
                  }
                },
              ),
              const SizedBox(height: 18),

              // Flat Selection – stores integer ID
              _buildLabel('Flat *'),
              const SizedBox(height: 6),
              _loadingFlats
                  ? const LinearProgressIndicator(color: AppColors.accent)
                  : _flats.isEmpty
                  ? Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error),
                ),
                child: const Text(
                  'No flats available. Please contact admin.',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
              )
                  : Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButtonFormField<int>(
                    value: _selectedFlatId,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    hint: const Text('Select a flat', style: TextStyle(color: AppColors.textHint)),
                    isExpanded: true,
                    items: _flats.map((f) {
                      final tower = f['tower_name'] ?? '';
                      final flatNum = f['flat_number'] ?? '';
                      final label = tower.isNotEmpty ? '$tower - $flatNum' : flatNum;
                      final id = f['id'] as int? ?? 0; // get ID
                      return DropdownMenuItem<int>(
                        value: id,
                        child: Text(
                          label,
                          style: const TextStyle(fontSize: 14),
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (mounted) {
                        setState(() => _selectedFlatId = v);
                      }
                    },
                    validator: (v) => v == null ? 'Select a flat' : null,
                  ),
                ),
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

              // Submit Button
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