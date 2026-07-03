import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../controllers/visitor_controller.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class PreRegisterScreen extends StatefulWidget {
  const PreRegisterScreen({super.key});

  @override
  State<PreRegisterScreen> createState() => _PreRegisterScreenState();
}

class _PreRegisterScreenState extends State<PreRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _purposeController = TextEditingController();
  final _vehicleController = TextEditingController();
  final _companyController = TextEditingController();
  String _selectedType = 'guest';
  int _validHours = 24;
  File? _photoFile;
  DateTime? _visitDate;
  TimeOfDay? _visitTime;

  late final VisitorController _controller;

  // Types that need company name instead of photo
  bool get _needsCompanyName => _selectedType == 'delivery' || _selectedType == 'cab';
  // Types that need photo upload
  bool get _needsPhoto => _selectedType == 'guest' || _selectedType == 'staff' || _selectedType == 'vendor';

  @override
  void initState() {
    super.initState();
    _controller = Get.find<VisitorController>();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _purposeController.dispose();
    _vehicleController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final picked = await picker.pickImage(source: source, maxWidth: 800, imageQuality: 80);
    if (picked != null) {
      setState(() => _photoFile = File(picked.path));
    }
  }

  void _showTypeSelector() {
    final types = AppConstants.visitorTypes;
    final labels = {
      'guest': 'Guest / Visitor',
      'delivery': 'Parcel / Food Delivery',
      'staff': 'Domestic Staff',
      'vendor': 'Vendor / Service',
      'cab': 'Cab / Ride',
    };
    final icons = {
      'guest': Icons.person,
      'delivery': Icons.local_shipping,
      'staff': Icons.cleaning_services,
      'vendor': Icons.handyman,
      'cab': Icons.local_taxi,
    };

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('Select Visitor Type', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            const Divider(height: 1),
            ...types.map((type) => ListTile(
                  leading: Icon(icons[type] ?? Icons.person, color: _selectedType == type ? AppColors.primary : AppColors.textSecondary),
                  title: Text(labels[type] ?? type.capitalizeFirst!),
                  trailing: _selectedType == type ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
                  selected: _selectedType == type,
                  onTap: () {
                    setState(() => _selectedType = type);
                    Navigator.pop(ctx);
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showHoursSelector() {
    final options = [1, 2, 4, 8, 12, 24, 48, 72];
    final labels = {1: '1 Hour', 2: '2 Hours', 4: '4 Hours', 8: '8 Hours', 12: '12 Hours', 24: '24 Hours', 48: '2 Days', 72: '3 Days'};

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('Valid For', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            const Divider(height: 1),
            ...options.map((h) => ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: Text(labels[h]!),
                  trailing: _validHours == h ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
                  selected: _validHours == h,
                  onTap: () {
                    setState(() => _validHours = h);
                    Navigator.pop(ctx);
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'Pre-Register Visitor'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppColors.primary, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pre-register your visitor to generate a QR code and PIN for quick entry.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Visitor Name
              CustomTextField(
                label: 'Visitor Name *',
                hint: 'Enter full name',
                controller: _nameController,
                prefixIcon: const Icon(Icons.person_outline),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Visitor name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Phone Number
              CustomTextField(
                label: 'Phone Number',
                hint: 'Enter phone number',
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                prefixIcon: const Icon(Icons.phone_outlined),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
              ),
              const SizedBox(height: 16),

              // Purpose
              CustomTextField(
                label: 'Purpose of Visit',
                hint: 'e.g., Meeting, Delivery, Repair',
                controller: _purposeController,
                prefixIcon: const Icon(Icons.description_outlined),
              ),
              const SizedBox(height: 16),

              // Vehicle Number
              CustomTextField(
                label: 'Vehicle Number',
                hint: 'e.g., MH 01 AB 1234',
                controller: _vehicleController,
                prefixIcon: const Icon(Icons.directions_car_outlined),
                inputFormatters: [
                  UpperCaseTextFormatter(),
                ],
              ),
              const SizedBox(height: 16),

              // Visitor Type (overlay selector)
              const Text('Visitor Type', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              InkWell(
                onTap: _showTypeSelector,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.category_outlined, color: AppColors.textSecondary),
                      const SizedBox(width: 12),
                      Expanded(child: Text(
                        _selectedType == 'delivery' ? 'Parcel / Food Delivery'
                            : _selectedType == 'cab' ? 'Cab / Ride'
                            : '${_selectedType[0].toUpperCase()}${_selectedType.substring(1)}',
                        style: const TextStyle(fontSize: 16),
                      )),
                      const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Company Name (for delivery/cab types)
              if (_needsCompanyName) ...[
                CustomTextField(
                  label: 'Company Name',
                  hint: _selectedType == 'delivery' ? 'e.g., Swiggy, Amazon, Flipkart' : 'e.g., Uber, Ola, Rapido',
                  controller: _companyController,
                  prefixIcon: const Icon(Icons.business_outlined),
                ),
                const SizedBox(height: 16),
              ],

              // Photo Upload (for guest/staff/vendor types)
              if (_needsPhoto) ...[
                const Text('Visitor Photo', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _pickPhoto,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 120,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.divider, style: _photoFile == null ? BorderStyle.solid : BorderStyle.none),
                    ),
                    child: _photoFile != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.file(_photoFile!, fit: BoxFit.cover),
                                Positioned(
                                  top: 8, right: 8,
                                  child: GestureDetector(
                                    onTap: () => setState(() => _photoFile = null),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                      child: const Icon(Icons.close, color: Colors.white, size: 18),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_alt_outlined, size: 32, color: AppColors.textHint),
                              const SizedBox(height: 8),
                              Text('Tap to add photo', style: TextStyle(color: AppColors.textHint, fontSize: 13)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Visit Date & Time
              const Text('Visit Date & Time', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _visitDate ?? DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 30)),
                        );
                        if (date != null) setState(() => _visitDate = date);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today, size: 20, color: AppColors.textSecondary),
                            const SizedBox(width: 10),
                            Text(
                              _visitDate != null
                                  ? '${_visitDate!.day}/${_visitDate!.month}/${_visitDate!.year}'
                                  : 'Today',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: _visitTime ?? TimeOfDay.now(),
                        );
                        if (time != null) setState(() => _visitTime = time);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time, size: 20, color: AppColors.textSecondary),
                            const SizedBox(width: 10),
                            Text(
                              _visitTime != null
                                  ? _visitTime!.format(context)
                                  : 'Now',
                              style: const TextStyle(fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Valid For (overlay selector)
              const Text('Valid For', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              InkWell(
                onTap: _showHoursSelector,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer_outlined, color: AppColors.textSecondary),
                      const SizedBox(width: 12),
                      Expanded(child: Text(
                        _validHours <= 24 ? '$_validHours ${_validHours == 1 ? "Hour" : "Hours"}' : '${_validHours ~/ 24} Days',
                        style: const TextStyle(fontSize: 16),
                      )),
                      const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Submit Button
              Obx(() => CustomButton(
                    text: 'Pre-Register Visitor',
                    icon: Icons.person_add_alt_1,
                    isLoading: _controller.isSubmitting.value,
                    onPressed: _submitForm,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  void _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    // Compute visit start time
    DateTime visitFrom = DateTime.now();
    if (_visitDate != null || _visitTime != null) {
      final date = _visitDate ?? DateTime.now();
      final time = _visitTime ?? TimeOfDay.now();
      visitFrom = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    }

    final success = await _controller.preRegisterVisitor(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      purpose: _purposeController.text.trim(),
      vehicleNumber: _vehicleController.text.trim(),
      visitorType: _selectedType,
      validHours: _validHours,
      validFrom: visitFrom.toIso8601String(),
    );

    if (success && mounted) {
      final visitor = _controller.lastRegistered.value;
      if (visitor != null) {
        _showSuccessSheet(visitor.qrCode, visitor.pinCode, visitor.name);
      } else {
        Get.back();
      }
    }
  }

  void _showSuccessSheet(String? qrCode, String? pinCode, String name) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Icon(
                Icons.check_circle,
                color: AppColors.success,
                size: 56,
              ),
              const SizedBox(height: 12),
              const Text(
                'Visitor Pre-Registered!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Share the QR code or PIN with $name',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // QR Code
              if (qrCode != null && qrCode.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: QrImageView(
                    data: qrCode,
                    version: QrVersions.auto,
                    size: 200,
                    backgroundColor: Colors.white,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // PIN Code
              if (pinCode != null && pinCode.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Entry PIN',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            pinCode,
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark,
                              letterSpacing: 8,
                            ),
                          ),
                          const SizedBox(width: 12),
                          IconButton(
                            onPressed: () {
                              Clipboard.setData(
                                  ClipboardData(text: pinCode));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('PIN copied to clipboard'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy,
                                size: 20, color: AppColors.primary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Share Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final shareText = StringBuffer();
                    shareText.writeln(
                        'You have been pre-registered as a visitor.');
                    shareText.writeln('Name: $name');
                    if (pinCode != null && pinCode.isNotEmpty) {
                      shareText.writeln('Entry PIN: $pinCode');
                    }
                    shareText.writeln(
                        '\nPlease show this to the security guard at the gate.');

                    Share.share(shareText.toString());
                  },
                  icon: const Icon(Icons.share, size: 20),
                  label: const Text(
                    'Share with Visitor',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Done Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Close sheet
                    Get.back(); // Go back to list
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
