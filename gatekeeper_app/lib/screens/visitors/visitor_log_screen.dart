import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../api/api_client.dart';
import '../../utils/helpers.dart';
import '../../utils/constants.dart';

// ========== Consistent color palette ==========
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
  static const Color shadow = Color(0x1A000000);
}

class VisitorLogScreen extends StatefulWidget {
  const VisitorLogScreen({super.key});

  @override
  State<VisitorLogScreen> createState() => _VisitorLogScreenState();
}

class _VisitorLogScreenState extends State<VisitorLogScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = true;
  List<dynamic> _visitors = [];
  String _searchQuery = '';
  String _filterType = 'all';
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadLog();
  }

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
  Future<void> _loadLog() async {
    setState(() => _isLoading = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final response = await ApiClient.get(
        'guard/visitor-log',
        params: {
          'date': dateStr,
          'page': '1',
          'limit': '100',
        },
      );
      if (response['success'] == true) {
        setState(() {
          _visitors = response['data']['visitors'] ?? [];
        });
      }
    } catch (e) {
      AppHelpers.showError('Failed to load visitor log');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<dynamic> get _filteredVisitors {
    var list = _visitors;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((v) {
        final name = (v['visitor_name'] ?? v['name'] ?? '').toString().toLowerCase();
        return name.contains(q);
      }).toList();
    }
    if (_filterType != 'all') {
      list = list.where((v) => (v['visitor_type'] ?? '') == _filterType).toList();
    }
    if (_filterStatus != 'all') {
      list = list.where((v) => (v['status'] ?? '') == _filterStatus).toList();
    }
    return list;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: NewColors.accent,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadLog();
    }
  }

  // ---------- MODERN UI BUILD ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Date bar (modern)
          _buildDateBar(),
          // Search + filter
          _buildSearchAndFilter(),
          // List
          Expanded(
            child: _isLoading
                ? const Center(
              child: CircularProgressIndicator(color: NewColors.accent),
            )
                : _filteredVisitors.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
              onRefresh: _loadLog,
              color: NewColors.accent,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filteredVisitors.length,
                itemBuilder: (context, index) {
                  final visitor = Map<String, dynamic>.from(
                    _filteredVisitors[index],
                  );
                  return _buildLogItem(visitor);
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
        'Visitor Log',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
    );
  }

  // ---------- DATE BAR (elevated, modern) ----------
  Widget _buildDateBar() {
    return Container(
      color: NewColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: NewColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: NewColors.divider),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, size: 18, color: NewColors.accent),
                    const SizedBox(width: 10),
                    Text(
                      DateFormat('dd MMM yyyy').format(_selectedDate),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: NewColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.arrow_drop_down, color: NewColors.textHint),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: NewColors.accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_filteredVisitors.length}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: NewColors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- SEARCH + FILTER CHIPS ----------
  Widget _buildSearchAndFilter() {
    return Container(
      color: NewColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        children: [
          TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Search by name...',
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
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All', 'all', _filterType, (v) => setState(() => _filterType = v)),
                _buildFilterChip('Guest', 'guest', _filterType, (v) => setState(() => _filterType = v)),
                _buildFilterChip('Delivery', 'delivery', _filterType, (v) => setState(() => _filterType = v)),
                _buildFilterChip('Staff', 'staff', _filterType, (v) => setState(() => _filterType = v)),
                _buildFilterChip('Cab', 'cab', _filterType, (v) => setState(() => _filterType = v)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, String current, Function(String) onTap) {
    final isActive = current == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: () => onTap(value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isActive ? NewColors.accent : NewColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? NewColors.accent : NewColors.divider,
              width: 1.2,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.white : NewColors.textSecondary,
            ),
          ),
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
          Icon(Icons.receipt_long, size: 56, color: NewColors.textHint),
          const SizedBox(height: 12),
          Text(
            'No visitor records found',
            style: TextStyle(fontSize: 15, color: NewColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------- MODERN LOG ITEM CARD ----------
  Widget _buildLogItem(Map<String, dynamic> v) {
    final name = v['visitor_name'] ?? v['name'] ?? 'Unknown';
    final purpose = v['purpose'] ?? '';
    final flat = v['flat'] ?? v['flat_number'] ?? '';
    final status = v['status'] ?? '';
    final checkIn = v['checked_in_at'] ?? '';
    final checkOut = v['checked_out_at'] ?? '';

    // Status color mapping
    Color statusColor;
    Color statusBgColor;
    switch (status) {
      case 'approved':
        statusColor = NewColors.success;
        statusBgColor = NewColors.success.withOpacity(0.12);
        break;
      case 'checked_in':
        statusColor = NewColors.accent2;
        statusBgColor = NewColors.accent2.withOpacity(0.12);
        break;
      case 'checked_out':
        statusColor = NewColors.textHint;
        statusBgColor = NewColors.textHint.withOpacity(0.12);
        break;
      case 'rejected':
        statusColor = NewColors.error;
        statusBgColor = NewColors.error.withOpacity(0.12);
        break;
      default: // expected
        statusColor = NewColors.accent;
        statusBgColor = NewColors.accent.withOpacity(0.12);
    }

    return GestureDetector(
      onTap: () => Get.toNamed('/visitor-detail', arguments: v),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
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
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: statusBgColor,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: NewColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusBgColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status.replaceAll('_', ' ').toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${purpose.isNotEmpty ? purpose : 'Visitor'} • Flat $flat',
                    style: TextStyle(
                      fontSize: 13,
                      color: NewColors.textSecondary,
                    ),
                  ),
                  if (checkIn.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Icon(Icons.login, size: 12, color: NewColors.success),
                          const SizedBox(width: 4),
                          Text(
                            AppHelpers.formatTime(checkIn),
                            style: TextStyle(fontSize: 11, color: NewColors.textHint),
                          ),
                          if (checkOut.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            Icon(Icons.logout, size: 12, color: NewColors.info),
                            const SizedBox(width: 4),
                            Text(
                              AppHelpers.formatTime(checkOut),
                              style: TextStyle(fontSize: 11, color: NewColors.textHint),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}















