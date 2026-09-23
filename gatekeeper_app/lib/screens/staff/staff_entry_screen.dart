import 'package:flutter/material.dart';
import 'package:get/get.dart';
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

class StaffEntryScreen extends StatefulWidget {
  const StaffEntryScreen({super.key});

  @override
  State<StaffEntryScreen> createState() => _StaffEntryScreenState();
}

class _StaffEntryScreenState extends State<StaffEntryScreen> {
  bool _isLoading = true;
  List<dynamic> _staffList = [];
  String _searchQuery = '';
  int _totalIn = 0;
  int _totalOut = 0;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
  Future<void> _loadStaff() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('guard/staff-entries');
      if (response['success'] == true) {
        final list = response['data'] ?? [];
        setState(() {
          _staffList = list;
          _totalIn = list.where((s) => s['check_out'] == null).length;
          _totalOut = list.where((s) => s['check_out'] != null).length;
        });
      }
    } catch (e) {
      AppHelpers.showError('Failed to load staff list');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<dynamic> get _filtered {
    if (_searchQuery.isEmpty) return _staffList;
    final q = _searchQuery.toLowerCase();
    return _staffList.where((s) {
      final name = (s['staff_name'] ?? '').toString().toLowerCase();
      final type = (s['staff_type'] ?? '').toString().toLowerCase();
      return name.contains(q) || type.contains(q);
    }).toList();
  }

  Future<void> _toggleCheckIn(Map<String, dynamic> staff) async {
    final isCheckedIn = staff['check_out'] == null;

    if (isCheckedIn) {
      // Check out
      try {
        final response = await ApiClient.post('guard/staff-checkout/${staff['id']}');
        if (response['success'] == true) {
          AppHelpers.showSuccess('Staff checked out successfully');
          _loadStaff();
        } else {
          AppHelpers.showError(response['message'] ?? 'Checkout failed');
        }
      } catch (e) {
        AppHelpers.showError('Failed to check out');
      }
    } else {
      // Check in – add new entry
      _showAddStaffDialog();
    }
  }

  // ---------- FIXED: MODERN ADD STAFF DIALOG (with scroll & dark text) ----------
  Future<void> _showAddStaffDialog() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    String selectedType = 'maid';
    String? selectedFlat;

    // Load flats
    List<Map<String, dynamic>> flats = [];
    try {
      final flatResponse = await ApiClient.get('guard/flats');
      if (flatResponse['success'] == true) {
        flats = List<Map<String, dynamic>>.from(flatResponse['data'] ?? []);
      }
    } catch (e) {
      print('Error loading flats: $e');
    }

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
              maxWidth: 400,
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: NewColors.shadow,
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ---------- GRADIENT HEADER ----------
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [NewColors.primary, NewColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Add Staff Entry',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Register a new staff member',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),

                  // ---------- FORM BODY (scrollable) ----------
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Name – dark text
                          TextField(
                            controller: nameController,
                            decoration: _dialogInputDecoration('Staff Name *'),
                            style: const TextStyle(
                              fontSize: 14,
                              color: NewColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Phone – dark text
                          TextField(
                            controller: phoneController,
                            decoration: _dialogInputDecoration('Phone Number'),
                            keyboardType: TextInputType.phone,
                            style: const TextStyle(
                              fontSize: 14,
                              color: NewColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Staff Type – dark text
                          DropdownButtonFormField<String>(
                            value: selectedType,
                            decoration: _dialogInputDecoration('Staff Type'),
                            items: const [
                              DropdownMenuItem(value: 'maid', child: Text('Maid')),
                              DropdownMenuItem(value: 'driver', child: Text('Driver')),
                              DropdownMenuItem(value: 'cook', child: Text('Cook')),
                              DropdownMenuItem(value: 'gardener', child: Text('Gardener')),
                              DropdownMenuItem(value: 'vendor', child: Text('Vendor')),
                              DropdownMenuItem(value: 'other', child: Text('Other')),
                            ],
                            onChanged: (v) => selectedType = v!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: NewColors.textPrimary,
                            ),
                            dropdownColor: Colors.white,
                            icon: Icon(Icons.arrow_drop_down, color: NewColors.textHint),
                          ),
                          const SizedBox(height: 14),

                          // Flat – dark text
                          DropdownButtonFormField<String>(
                            value: selectedFlat,
                            decoration: _dialogInputDecoration('Select Flat'),
                            items: flats.map((flat) {
                              return DropdownMenuItem(
                                value: flat['id'].toString(),
                                child: Text(
                                  flat['flat_number'].toString(),
                                  style: const TextStyle(color: NewColors.textPrimary),
                                ),
                              );
                            }).toList(),
                            onChanged: (v) => selectedFlat = v!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: NewColors.textPrimary,
                            ),
                            dropdownColor: Colors.white,
                            icon: Icon(Icons.arrow_drop_down, color: NewColors.textHint),
                          ),
                          const SizedBox(height: 20),

                          // ---------- ACTION BUTTONS ----------
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.pop(context),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: NewColors.divider),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  child: const Text(
                                    'Cancel',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: NewColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
                                    if (nameController.text.trim().isEmpty) {
                                      AppHelpers.showError('Staff name is required');
                                      return;
                                    }
                                    Navigator.pop(context);

                                    try {
                                      final response = await ApiClient.post('guard/staff-entry', body: {
                                        'staff_name': nameController.text.trim(),
                                        'staff_type': selectedType,
                                        'phone': phoneController.text.trim(),
                                        'flat_id': selectedFlat ?? '1',
                                      });

                                      if (response['success'] == true) {
                                        AppHelpers.showSuccess('Staff entry added successfully');
                                        _loadStaff();
                                      } else {
                                        AppHelpers.showError(response['message'] ?? 'Failed to add staff');
                                      }
                                    } catch (e) {
                                      AppHelpers.showError('Failed to add staff');
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: NewColors.accent,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    elevation: 0,
                                  ),
                                  child: const Text(
                                    'Add Staff',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------- INPUT DECORATION (with dark hint text) ----------
  InputDecoration _dialogInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: NewColors.textHint,
        fontSize: 13,
      ),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      isDense: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Summary cards (glass)
          _buildSummaryCards(),
          // Search bar (refined)
          _buildSearchBar(),
          // List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: NewColors.accent))
                : _filtered.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
              onRefresh: _loadStaff,
              color: NewColors.accent,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filtered.length,
                itemBuilder: (context, i) {
                  final staff = Map<String, dynamic>.from(_filtered[i]);
                  return _buildStaffCard(staff);
                },
              ),
            ),
          ),
        ],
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
        'Staff Entry',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
      actions: [
        IconButton(
          icon: const Icon(Icons.add, color: Colors.white),
          onPressed: _showAddStaffDialog,
        ),
      ],
    );
  }

  // ---------- SUMMARY CARDS (glass) ----------
  Widget _buildSummaryCards() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: NewColors.surface,
      child: Row(
        children: [
          _summaryCard('Total Staff', '${_staffList.length}', NewColors.primary),
          const SizedBox(width: 10),
          _summaryCard('Checked In', '$_totalIn', NewColors.success),
          const SizedBox(width: 10),
          _summaryCard('Not In', '$_totalOut', NewColors.warning),
        ],
      ),
    );
  }

  Widget _summaryCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- SEARCH BAR ----------
  Widget _buildSearchBar() {
    return Container(
      color: NewColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: TextField(
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          hintText: 'Search staff by name or type...',
          hintStyle: TextStyle(color: NewColors.textHint, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: NewColors.textHint),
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
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          isDense: true,
        ),
      ),
    );
  }

  // ---------- EMPTY STATE ----------
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.badge_outlined, size: 56, color: NewColors.textHint),
          const SizedBox(height: 12),
          Text(
            'No staff found',
            style: TextStyle(fontSize: 15, color: NewColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------- STAFF CARD (glass) ----------
  Widget _buildStaffCard(Map<String, dynamic> staff) {
    final name = staff['staff_name'] ?? 'Unknown';
    final type = staff['staff_type'] ?? '';
    final flat = staff['flat_number'] ?? '';
    final phone = staff['phone'] ?? '';
    final checkIn = staff['check_in'] ?? '';
    final checkOut = staff['check_out'];
    final isCheckedIn = checkOut == null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: isCheckedIn
                ? NewColors.success.withOpacity(0.12)
                : NewColors.warning.withOpacity(0.12),
            child: Icon(
              Icons.badge,
              color: isCheckedIn ? NewColors.success : NewColors.warning,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: NewColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: NewColors.accent2.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        type.isNotEmpty ? type[0].toUpperCase() + type.substring(1) : 'Staff',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: NewColors.accent2,
                        ),
                      ),
                    ),
                    if (flat.isNotEmpty)
                      Text(
                        'Flat $flat',
                        style: const TextStyle(fontSize: 12, color: NewColors.textSecondary),
                      ),
                    if (phone.isNotEmpty)
                      Text(
                        phone,
                        style: const TextStyle(fontSize: 11, color: NewColors.textHint),
                      ),
                  ],
                ),
                if (isCheckedIn && checkIn.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'In at ${AppHelpers.formatTime(checkIn)}',
                      style: const TextStyle(fontSize: 11, color: NewColors.success),
                    ),
                  ),
                if (!isCheckedIn && checkOut.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Out at ${AppHelpers.formatTime(checkOut)}',
                      style: const TextStyle(fontSize: 11, color: NewColors.warning),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 36,
            child: ElevatedButton(
              onPressed: () => _toggleCheckIn(staff),
              style: ElevatedButton.styleFrom(
                backgroundColor: isCheckedIn ? NewColors.warning : NewColors.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                elevation: 0,
              ),
              child: Text(
                isCheckedIn ? 'Out' : 'In',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}











