import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../controllers/access_controller.dart';
import '../../models/digital_key_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class GenerateKeyScreen extends StatefulWidget {
  const GenerateKeyScreen({super.key});

  @override
  State<GenerateKeyScreen> createState() => _GenerateKeyScreenState();
}

class _GenerateKeyScreenState extends State<GenerateKeyScreen> {
  final controller = Get.find<AccessController>();
  final _formKey = GlobalKey<FormState>();
  final _labelController = TextEditingController();
  final _validHoursController = TextEditingController(text: '24');
  final _maxUsesController = TextEditingController(text: '0');

  int? _selectedAccessPointId;
  String _selectedKeyType = 'temporary';
  double _validHoursSlider = 24;

  final List<Map<String, dynamic>> _keyTypes = [
    {
      'value': 'temporary',
      'label': 'Temporary',
      'icon': Icons.timer,
      'description': 'Valid for a set duration',
    },
    {
      'value': 'one_time',
      'label': 'One-Time',
      'icon': Icons.looks_one,
      'description': 'Single use only',
    },
    {
      'value': 'scheduled',
      'label': 'Scheduled',
      'icon': Icons.calendar_today,
      'description': 'Recurring schedule',
    },
  ];

  @override
  void dispose() {
    _labelController.dispose();
    _validHoursController.dispose();
    _maxUsesController.dispose();
    super.dispose();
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
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Get.back(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Generate Digital Key',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '🔑 Create a new access key',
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

          // ---- Form Content ----
          Expanded(
            child: Obx(() {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Info card (modernised with a left border)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(12),
                            border: Border(
                              left: BorderSide(
                                color: AppColors.primary,
                                width: 4,
                              ),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline,
                                  color: AppColors.primary, size: 20),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Generate a digital key to grant access to gates, doors, and facilities.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Access Point Dropdown (with left border)
                        _buildSectionCard(
                          title: '🚪 Access Point',
                          children: [
                            DropdownButtonFormField<int>(
                              value: _selectedAccessPointId,
                              hint: const Text('Select access point'),
                              decoration: _inputDecoration(),
                              items: controller.accessPoints.map((point) {
                                return DropdownMenuItem<int>(
                                  value: point['id'],
                                  child: Text(point['name'] ?? 'Unknown'),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedAccessPointId = value;
                                });
                              },
                              validator: (value) {
                                if (value == null) return 'Please select an access point';
                                return null;
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Key Type Selector
                        _buildSectionCard(
                          title: '🏷️ Key Type',
                          children: [
                            Row(
                              children: _keyTypes.map((type) {
                                final isSelected =
                                    _selectedKeyType == type['value'];
                                return Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _selectedKeyType = type['value'];
                                        if (_selectedKeyType == 'one_time') {
                                          _maxUsesController.text = '1';
                                        } else {
                                          _maxUsesController.text = '0';
                                        }
                                      });
                                    },
                                    child: Container(
                                      margin: EdgeInsets.only(
                                        right: type != _keyTypes.last ? 8 : 0,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12, horizontal: 8),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.primary.withOpacity(0.1)
                                            : Colors.grey.shade50,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.divider,
                                          width: isSelected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Column(
                                        children: [
                                          Icon(
                                            type['icon'],
                                            color: isSelected
                                                ? AppColors.primary
                                                : AppColors.textSecondary,
                                            size: 24,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            type['label'],
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: isSelected
                                                  ? FontWeight.w600
                                                  : FontWeight.w500,
                                              color: isSelected
                                                  ? AppColors.primary
                                                  : AppColors.textSecondary,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Valid Duration (hours)
                        _buildSectionCard(
                          title: '⏳ Valid Duration (hours)',
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Slider(
                                    value: _validHoursSlider,
                                    min: 1,
                                    max: 168,
                                    divisions: 167,
                                    activeColor: AppColors.primary,
                                    label: '${_validHoursSlider.round()}h',
                                    onChanged: (value) {
                                      setState(() {
                                        _validHoursSlider = value;
                                        _validHoursController.text =
                                            value.round().toString();
                                      });
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: 70,
                                  child: TextFormField(
                                    controller: _validHoursController,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: InputDecoration(
                                      suffixText: 'h',
                                      contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 10),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        borderSide: BorderSide(color: AppColors.divider),
                                      ),
                                    ),
                                    onChanged: (value) {
                                      final hours = int.tryParse(value) ?? 24;
                                      setState(() {
                                        _validHoursSlider =
                                            hours.clamp(1, 168).toDouble();
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              _getHumanDuration(_validHoursSlider.round()),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textHint,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Max Uses (only for temporary)
                        if (_selectedKeyType == 'temporary') ...[
                          _buildSectionCard(
                            title: '🔢 Max Uses',
                            children: [
                              CustomTextField(
                                label: 'Max Uses (0 = unlimited)',
                                hint: 'Enter maximum number of uses',
                                controller: _maxUsesController,
                                keyboardType: TextInputType.number,
                                prefixIcon: const Icon(Icons.confirmation_number_outlined),
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Label
                        _buildSectionCard(
                          title: '🏷️ Label / Description',
                          children: [
                            CustomTextField(
                              label: '',
                              hint: 'e.g., Guest key for John',
                              controller: _labelController,
                              prefixIcon: const Icon(Icons.label_outline),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Generate Button (orange)
                        CustomButton(
                          text: '✅ Generate Key',
                          icon: Icons.vpn_key,
                          isLoading: controller.isGenerating.value,
                          onPressed: _generateKey,
                          color: const Color(0xFFFF8F00),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ---- Section card with a coloured left border ----
  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.primary, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  // ---- Input decoration (shared) ----
  InputDecoration _inputDecoration() {
    return InputDecoration(
      hintText: 'Select option',
      hintStyle: const TextStyle(color: AppColors.textHint),
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      prefixIcon: const Icon(Icons.door_front_door_outlined),
    );
  }

  String _getHumanDuration(int hours) {
    if (hours < 24) return '$hours hour${hours == 1 ? '' : 's'}';
    final days = hours ~/ 24;
    final remaining = hours % 24;
    if (remaining == 0) return '$days day${days == 1 ? '' : 's'}';
    return '$days day${days == 1 ? '' : 's'} $remaining hour${remaining == 1 ? '' : 's'}';
  }

  Future<void> _generateKey() async {
    if (!_formKey.currentState!.validate()) return;

    final validHours = int.tryParse(_validHoursController.text) ?? 24;
    final maxUses = int.tryParse(_maxUsesController.text) ?? 0;

    final key = await controller.generateKey(
      accessPointId: _selectedAccessPointId!,
      keyType: _selectedKeyType,
      validHours: validHours,
      maxUses: _selectedKeyType == 'one_time' ? 1 : maxUses,
      label: _labelController.text.trim().isNotEmpty
          ? _labelController.text.trim()
          : null,
    );

    if (key != null && mounted) {
      _showGeneratedKeySheet(key);
    }
  }

  void _showGeneratedKeySheet(DigitalKeyModel key) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),

            // Success icon
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.approvedBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: AppColors.success, size: 32),
            ),
            const SizedBox(height: 16),

            const Text(
              'Key Generated!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              key.accessPointName,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 24),

            // QR Code
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.divider),
              ),
              child: QrImageView(
                data: key.qrCode,
                version: QrVersions.auto,
                size: 200,
                backgroundColor: Colors.white,
              ),
            ),

            const SizedBox(height: 16),

            // PIN
            if (key.pinCode != null && key.pinCode!.isNotEmpty) ...[
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'PIN: ',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      key.pinCode!,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        color: AppColors.textPrimary,
                        letterSpacing: 4,
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon:
                      const Icon(Icons.copy, color: AppColors.primary),
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: key.pinCode!));
                        AppHelpers.showSuccess('PIN copied');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Valid until
            Text(
              'Valid until ${AppHelpers.formatDateTime(key.validUntil)}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 20),

            // Share button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  final buffer = StringBuffer();
                  buffer.writeln('SecurIS Smart Access Key');
                  buffer.writeln(
                      'Access Point: ${key.accessPointName}');
                  if (key.pinCode != null && key.pinCode!.isNotEmpty) {
                    buffer.writeln('PIN: ${key.pinCode}');
                  }
                  buffer.writeln('QR Code: ${key.qrCode}');
                  buffer.writeln(
                      'Valid Until: ${AppHelpers.formatDateTime(key.validUntil)}');
                  Share.share(buffer.toString());
                },
                icon: const Icon(Icons.share),
                label: const Text('Share Key'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Done button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Get.back(); // close sheet
                  Get.back(); // go back to keys list
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Done'),
              ),
            ),

            const SizedBox(height: 8),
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








