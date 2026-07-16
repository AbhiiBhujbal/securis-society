import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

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
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Staff Entry'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Staff Name *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(labelText: 'Staff Type'),
                  items: const [
                    DropdownMenuItem(value: 'maid', child: Text('Maid')),
                    DropdownMenuItem(value: 'driver', child: Text('Driver')),
                    DropdownMenuItem(value: 'cook', child: Text('Cook')),
                    DropdownMenuItem(value: 'gardener', child: Text('Gardener')),
                    DropdownMenuItem(value: 'vendor', child: Text('Vendor')),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (v) => selectedType = v!,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedFlat,
                  decoration: const InputDecoration(labelText: 'Select Flat'),
                  items: flats.map((flat) {
                    return DropdownMenuItem(
                      value: flat['id'].toString(),
                      child: Text(flat['flat_number'].toString()),
                    );
                  }).toList(),
                  onChanged: (v) => selectedFlat = v!,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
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
                    // ✅ Success Snackbar
                    AppHelpers.showSuccess('Staff entry added successfully');
                    _loadStaff();
                  } else {
                    AppHelpers.showError(response['message'] ?? 'Failed to add staff');
                  }
                } catch (e) {
                  AppHelpers.showError('Failed to add staff');
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Staff Entry', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddStaffDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary cards
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Row(
              children: [
                _summaryCard('Total Staff', '${_staffList.length}', AppColors.primary),
                const SizedBox(width: 10),
                _summaryCard('Checked In', '$_totalIn', AppColors.success),
                const SizedBox(width: 10),
                _summaryCard('Not In', '$_totalOut', AppColors.warning),
              ],
            ),
          ),
          // Search
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search staff by name or type...',
                hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: AppColors.textHint),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                isDense: true,
              ),
            ),
          ),
          // List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : _filtered.isEmpty
                ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.badge_outlined, size: 56, color: AppColors.textHint),
                  const SizedBox(height: 12),
                  Text('No staff found', style: TextStyle(fontSize: 15, color: AppColors.textSecondary)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadStaff,
              color: AppColors.accent,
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

  Widget _summaryCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, color: color.withOpacity(0.8))),
          ],
        ),
      ),
    );
  }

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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: isCheckedIn
                ? AppColors.success.withOpacity(0.1)
                : AppColors.warning.withOpacity(0.1),
            child: Icon(
              Icons.badge,
              color: isCheckedIn ? AppColors.success : AppColors.warning,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        type.isNotEmpty ? type[0].toUpperCase() + type.substring(1) : 'Staff',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.secondary),
                      ),
                    ),
                    if (flat.isNotEmpty)
                      Text('Flat $flat', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    if (phone.isNotEmpty)
                      Text(phone, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                  ],
                ),
                if (isCheckedIn && checkIn.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'In at ${AppHelpers.formatTime(checkIn)}',
                      style: const TextStyle(fontSize: 11, color: AppColors.success),
                    ),
                  ),
                if (!isCheckedIn && checkOut.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Out at ${AppHelpers.formatTime(checkOut)}',
                      style: const TextStyle(fontSize: 11, color: AppColors.warning),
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
                backgroundColor: isCheckedIn ? AppColors.warning : AppColors.success,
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