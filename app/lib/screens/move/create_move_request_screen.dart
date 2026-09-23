import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

// ---------------------------------------------------------------------
// Flat model
// ---------------------------------------------------------------------
class Flat {
  final int id;
  final String flatNumber;
  final String towerName;
  Flat({required this.id, required this.flatNumber, required this.towerName});
  factory Flat.fromJson(Map<String, dynamic> json) => Flat(
    id: json['id'],
    flatNumber: json['flat_number'] ?? '',
    towerName: json['tower_name'] ?? '',
  );
}

// ---------------------------------------------------------------------
// Main form screen
// ---------------------------------------------------------------------
class CreateMoveRequestScreen extends StatefulWidget {
  const CreateMoveRequestScreen({super.key});

  @override
  State<CreateMoveRequestScreen> createState() =>
      _CreateMoveRequestScreenState();
}

class _CreateMoveRequestScreenState extends State<CreateMoveRequestScreen> {
  final formKey = GlobalKey<FormState>();
  final dateController = TextEditingController();
  final timeController = TextEditingController();
  final companyController = TextEditingController();
  final vehicleController = TextEditingController();
  final notesController = TextEditingController();

  String selectedType = 'move_in';
  bool elevatorRequired = false;
  DateTime? scheduledDate;
  TimeOfDay? scheduledTime;
  final isSubmitting = false.obs;

  List<Flat> flats = [];
  Flat? selectedFlat;
  String residentType = 'owner';
  bool isPrimary = true;
  bool isLoadingFlats = true;

  @override
  void initState() {
    super.initState();
    _fetchFlats();
  }

  @override
  void dispose() {
    dateController.dispose();
    timeController.dispose();
    companyController.dispose();
    vehicleController.dispose();
    notesController.dispose();
    super.dispose();
  }

  // ─── Fetch Flats with fallback ──────────────────────────
  Future<void> _fetchFlats() async {
    setState(() => isLoadingFlats = true);
    try {
      final response = await ApiClient.get('society/flats');
      if (response['success'] == true && response['data'] is List) {
        final list = (response['data'] as List)
            .map((e) => Flat.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        setState(() {
          flats = list;
          if (flats.isNotEmpty) selectedFlat = flats.first;
        });
      } else {
        // Fallback
        setState(() {
          flats = [
            Flat(id: 1, flatNumber: 'A-101', towerName: 'Tower A'),
            Flat(id: 2, flatNumber: 'A-102', towerName: 'Tower A'),
            Flat(id: 3, flatNumber: 'A-103', towerName: 'Tower A'),
            Flat(id: 4, flatNumber: 'A-104', towerName: 'Tower A'),
            Flat(id: 5, flatNumber: 'A-105', towerName: 'Tower A'),
            Flat(id: 6, flatNumber: 'B-101', towerName: 'Tower B'),
            Flat(id: 7, flatNumber: 'B-102', towerName: 'Tower B'),
            Flat(id: 8, flatNumber: 'B-103', towerName: 'Tower B'),
            Flat(id: 9, flatNumber: 'C-101', towerName: 'Tower C'),
          ];
          selectedFlat = flats.first;
        });
      }
    } catch (e) {
      setState(() {
        flats = [
          Flat(id: 1, flatNumber: 'A-101', towerName: 'Tower A'),
          Flat(id: 2, flatNumber: 'A-102', towerName: 'Tower A'),
          Flat(id: 3, flatNumber: 'A-103', towerName: 'Tower A'),
          Flat(id: 4, flatNumber: 'B-101', towerName: 'Tower B'),
          Flat(id: 5, flatNumber: 'B-102', towerName: 'Tower B'),
        ];
        selectedFlat = flats.first;
      });
    } finally {
      setState(() => isLoadingFlats = false);
    }
  }

  // ─── Date / Time pickers ────────────────────────────────
  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (date != null) {
      setState(() {
        scheduledDate = date;
        dateController.text = DateFormat('dd MMM yyyy').format(date);
      });
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (time != null) {
      setState(() {
        scheduledTime = time;
        final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
        final period = time.period == DayPeriod.am ? 'AM' : 'PM';
        timeController.text =
        '$hour:${time.minute.toString().padLeft(2, '0')} $period';
      });
    }
  }

  // ─── Submit – Navigate to success screen ────────────────
  Future<void> _submit() async {
    if (!formKey.currentState!.validate()) return;
    if (selectedFlat == null) {
      AppHelpers.showError('Please select a flat');
      return;
    }
    if (scheduledDate == null) {
      AppHelpers.showError('Please select a date');
      return;
    }

    isSubmitting.value = true;

    final body = <String, dynamic>{
      'flat_id': selectedFlat!.id,
      'flat_number': selectedFlat!.flatNumber,
      'tower_name': selectedFlat!.towerName,
      'resident_type': residentType,
      'is_primary': isPrimary ? 1 : 0,
      'type': selectedType,
      'scheduled_date': scheduledDate!.toIso8601String(),
      'elevator_required': elevatorRequired,
      'moving_company': companyController.text.trim(),
      'vehicle_number': vehicleController.text.trim(),
      'notes': notesController.text.trim(),
    };

    if (scheduledTime != null) {
      body['scheduled_time'] =
      '${scheduledTime!.hour.toString().padLeft(2, '0')}:${scheduledTime!.minute.toString().padLeft(2, '0')}';
    }

    final response = await ApiClient.post('move-requests', body: body);

    isSubmitting.value = false;

    if (response['success'] == true) {
      Get.off(() => MoveRequestSuccessScreen(data: body));
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to submit request');
    }
  }

  // ─── Build ──────────────────────────────────────────────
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
                            'Create Move Request',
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
                      '🚚 Schedule a move in/out',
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

          // ---- Form Content (scrollable) ----
          Expanded(
            child: SingleChildScrollView(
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
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTypeToggle(),
                      const SizedBox(height: 20),
                      _buildFlatDropdown(),
                      const SizedBox(height: 16),
                      _buildResidentTypeToggle(),
                      const SizedBox(height: 16),
                      _buildIsPrimaryToggle(),
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: '📅 Scheduled Date *',
                        hint: 'Select date',
                        controller: dateController,
                        readOnly: true,
                        onTap: _pickDate,
                        suffixIcon: const Icon(Icons.calendar_today,
                            color: AppColors.textSecondary, size: 20),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please select a date';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: '⏰ Scheduled Time',
                        hint: 'Select time (optional)',
                        controller: timeController,
                        readOnly: true,
                        onTap: _pickTime,
                        suffixIcon: const Icon(Icons.access_time,
                            color: AppColors.textSecondary, size: 20),
                      ),
                      const SizedBox(height: 16),
                      _buildElevatorToggle(),
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: '🚚 Moving Company',
                        hint: 'Company name (optional)',
                        controller: companyController,
                        prefixIcon: const Icon(Icons.local_shipping_outlined,
                            color: AppColors.textSecondary, size: 20),
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: '🚗 Vehicle Number',
                        hint: 'e.g., MH-01-AB-1234',
                        controller: vehicleController,
                        prefixIcon: const Icon(Icons.directions_car_outlined,
                            color: AppColors.textSecondary, size: 20),
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: '📝 Notes',
                        hint: 'Any additional information...',
                        controller: notesController,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 24),
                      Obx(() => CustomButton(
                        text: '✅ Submit Request',
                        onPressed: _submit,
                        isLoading: isSubmitting.value,
                        icon: Icons.send,
                        color: const Color(0xFFFF8F00),
                      )),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Type Toggle (Move In / Move Out) with left border card ──
  Widget _buildTypeToggle() {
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
          const Text(
            ' Move Type',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => selectedType = 'move_in'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: selectedType == 'move_in'
                          ? AppColors.primary
                          : Colors.grey.shade50,
                      borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(12)),
                      border: Border.all(
                        color: selectedType == 'move_in'
                            ? AppColors.primary
                            : AppColors.divider,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.login,
                          size: 18,
                          color: selectedType == 'move_in'
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Move In',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: selectedType == 'move_in'
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => selectedType = 'move_out'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: selectedType == 'move_out'
                          ? AppColors.primary
                          : Colors.grey.shade50,
                      borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(12)),
                      border: Border.all(
                        color: selectedType == 'move_out'
                            ? AppColors.primary
                            : AppColors.divider,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.logout,
                          size: 18,
                          color: selectedType == 'move_out'
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Move Out',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: selectedType == 'move_out'
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Flat Dropdown (with left border) ──────────────────────
  Widget _buildFlatDropdown() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.info, width: 6),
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
          const Text(
            '🏠 Select Flat',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: isLoadingFlats
                ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(child: CircularProgressIndicator()),
            )
                : DropdownButtonHideUnderline(
              child: DropdownButton<Flat>(
                value: selectedFlat,
                isExpanded: true,
                hint: const Text('Select a flat'),
                items: flats.map((flat) {
                  return DropdownMenuItem(
                    value: flat,
                    child: Text('${flat.flatNumber} - ${flat.towerName}'),
                  );
                }).toList(),
                onChanged: (flat) => setState(() => selectedFlat = flat),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Resident Type Toggle (with left border) ──────────────
  Widget _buildResidentTypeToggle() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.warning, width: 6),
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
          const Text(
            '👤 Resident Type',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => residentType = 'owner'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: residentType == 'owner'
                          ? AppColors.primary
                          : Colors.grey.shade50,
                      borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(12)),
                      border: Border.all(
                        color: residentType == 'owner'
                            ? AppColors.primary
                            : AppColors.divider,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'Owner',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: residentType == 'owner'
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => residentType = 'tenant'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: residentType == 'tenant'
                          ? AppColors.primary
                          : Colors.grey.shade50,
                      borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(12)),
                      border: Border.all(
                        color: residentType == 'tenant'
                            ? AppColors.primary
                            : AppColors.divider,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'Tenant',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: residentType == 'tenant'
                              ? Colors.white
                              : AppColors.textSecondary,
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
    );
  }

  // ─── Is Primary Toggle ──────────────────────────────────
  Widget _buildIsPrimaryToggle() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.success, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.person_outline,
              size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Primary Resident',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Switch(
            value: isPrimary,
            onChanged: (val) => setState(() => isPrimary = val),
            activeColor: AppColors.primary,
          ),
        ],
      ),
    );
  }

  // ─── Elevator Toggle ────────────────────────────────────
  Widget _buildElevatorToggle() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.warning, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.elevator_outlined,
              size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Elevator Required',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Switch(
            value: elevatorRequired,
            onChanged: (val) => setState(() => elevatorRequired = val),
            activeColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// SUCCESS SCREEN (with modern UI)
// =====================================================================
class MoveRequestSuccessScreen extends StatelessWidget {
  final Map<String, dynamic> data;

  const MoveRequestSuccessScreen({super.key, required this.data});

  String _formatType(String type) =>
      type == 'move_in' ? 'Move In' : 'Move Out';

  String _formatResidentType(String type) =>
      type == 'owner' ? 'Owner' : 'Tenant';

  String _formatBool(dynamic value) {
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is int) return value == 1 ? 'Yes' : 'No';
    return 'No';
  }

  String _formatDate(String isoString) {
    try {
      final date = DateTime.parse(isoString);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (_) {
      return isoString;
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
                        const SizedBox(width: 12),
                        const Text(
                          'Request Submitted!',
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
                      '✅ Move request sent',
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

          // ---- Content ----
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle,
                        color: AppColors.success,
                        size: 80,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      'Your move request has been submitted successfully!',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ---- Details Card ----
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border(
                        left: BorderSide(color: AppColors.success, width: 6),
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
                        _buildDetailRow('Move Type', _formatType(data['type'])),
                        const Divider(),
                        _buildDetailRow('Flat',
                            '${data['flat_number'] ?? ''} - ${data['tower_name'] ?? ''}'),
                        const Divider(),
                        _buildDetailRow('Resident Type',
                            _formatResidentType(data['resident_type'])),
                        const Divider(),
                        _buildDetailRow('Primary Resident',
                            _formatBool(data['is_primary'])),
                        const Divider(),
                        _buildDetailRow('Scheduled Date',
                            _formatDate(data['scheduled_date'])),
                        const Divider(),
                        _buildDetailRow('Scheduled Time',
                            data['scheduled_time'] ?? 'Not specified'),
                        const Divider(),
                        _buildDetailRow('Elevator Required',
                            _formatBool(data['elevator_required'])),
                        const Divider(),
                        _buildDetailRow('Moving Company',
                            data['moving_company']?.isNotEmpty == true
                                ? data['moving_company']
                                : 'Not specified'),
                        const Divider(),
                        _buildDetailRow('Vehicle Number',
                            data['vehicle_number']?.isNotEmpty == true
                                ? data['vehicle_number']
                                : 'Not specified'),
                        if (data['notes'] != null && data['notes'].isNotEmpty) ...[
                          const Divider(),
                          _buildDetailRow('Notes', data['notes']),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Done button (orange)
                  CustomButton(
                    text: '✅ Done',
                    onPressed: () => Get.back(),
                    icon: Icons.check,
                    color: const Color(0xFFFF8F00),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'N/A' : value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                fontSize: 14,
              ),
            ),
          ),
        ],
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

