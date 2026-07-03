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
      final response = await ApiClient.get('guard/staff-list', params: {'date': 'today'});
      if (response['success'] == true) {
        final list = response['data'] ?? [];
        setState(() {
          _staffList = list;
          _totalIn = list.where((s) => s['checked_in'] == true).length;
          _totalOut = list.length - _totalIn;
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
      final name = (s['name'] ?? '').toString().toLowerCase();
      final type = (s['staff_type'] ?? '').toString().toLowerCase();
      return name.contains(q) || type.contains(q);
    }).toList();
  }

  Future<void> _toggleCheckIn(Map<String, dynamic> staff) async {
    final isCheckedIn = staff['checked_in'] == true;
    final action = isCheckedIn ? 'check-out' : 'check-in';
    try {
      final response = await ApiClient.post('guard/staff-$action', body: {
        'staff_id': staff['id'],
      });
      if (response['success'] == true) {
        AppHelpers.showSuccess('Staff ${action.replaceAll('-', ' ')} successful');
        _loadStaff();
      } else {
        AppHelpers.showError(response['message'] ?? 'Action failed');
      }
    } catch (e) {
      AppHelpers.showError('Action failed');
    }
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
      ),
      body: Column(
        children: [
          // Summary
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
    final name = staff['name'] ?? 'Unknown';
    final type = staff['staff_type'] ?? '';
    final flats = staff['assigned_flats'] ?? '';
    final isCheckedIn = staff['checked_in'] == true;
    final checkInTime = staff['check_in_time'] ?? '';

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
                : AppColors.textHint.withOpacity(0.1),
            child: Icon(
              Icons.badge,
              color: isCheckedIn ? AppColors.success : AppColors.textHint,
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
                Row(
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
                    if (flats.toString().isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text('Flat $flats', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ],
                ),
                if (isCheckedIn && checkInTime.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'In at ${AppHelpers.formatTime(checkInTime)}',
                      style: const TextStyle(fontSize: 11, color: AppColors.success),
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
