import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../utils/constants.dart';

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

  Future<void> _loadLog() async {
    setState(() => _isLoading = true);

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

      // 🔥 FIXED: API endpoint changed from 'visitors/logs' to 'guard/visitor-log'
      final response = await ApiClient.get(
        'guard/visitor-log',
        params: {
          'date': dateStr,
          'page': '1',
          'limit': '100',
        },
      );

      print(response);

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

    // Search
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();

      list = list.where((v) {
        final name =
        (v['visitor_name'] ?? v['name'] ?? '')
            .toString()
            .toLowerCase();

        return name.contains(q);
      }).toList();
    }

    // Type filter
    if (_filterType != 'all') {
      list = list.where((v) {
        return (v['visitor_type'] ?? '') == _filterType;
      }).toList();
    }

    // Status filter
    if (_filterStatus != 'all') {
      list = list.where((v) {
        return (v['status'] ?? '') == _filterStatus;
      }).toList();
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
              primary: AppColors.accent,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        title: const Text(
          'Visitor Log',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      body: Column(
        children: [

          // DATE BAR
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.divider,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today,
                            size: 18,
                            color: AppColors.accent,
                          ),

                          const SizedBox(width: 10),

                          Text(
                            DateFormat('dd MMM yyyy')
                                .format(_selectedDate),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),

                          const Spacer(),

                          const Icon(
                            Icons.arrow_drop_down,
                            color: AppColors.textHint,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Text(
                  '${_filteredVisitors.length} records',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // SEARCH + FILTER
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [

                TextField(
                  onChanged: (val) {
                    setState(() => _searchQuery = val);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search by name...',
                    hintStyle: const TextStyle(
                      color: AppColors.textHint,
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.textHint,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding:
                    const EdgeInsets.symmetric(vertical: 10),
                    isDense: true,
                  ),
                ),

                const SizedBox(height: 10),

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [

                      _buildFilterChip(
                        'All',
                        'all',
                        _filterType,
                            (v) => setState(() => _filterType = v),
                      ),

                      _buildFilterChip(
                        'Guest',
                        'guest',
                        _filterType,
                            (v) => setState(() => _filterType = v),
                      ),

                      _buildFilterChip(
                        'Delivery',
                        'delivery',
                        _filterType,
                            (v) => setState(() => _filterType = v),
                      ),

                      _buildFilterChip(
                        'Staff',
                        'staff',
                        _filterType,
                            (v) => setState(() => _filterType = v),
                      ),

                      _buildFilterChip(
                        'Cab',
                        'cab',
                        _filterType,
                            (v) => setState(() => _filterType = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // LIST
          Expanded(
            child: _isLoading
                ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.accent,
              ),
            )
                : _filteredVisitors.isEmpty
                ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.receipt_long,
                    size: 56,
                    color: AppColors.textHint,
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'No visitor records found',
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadLog,
              color: AppColors.accent,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filteredVisitors.length,
                itemBuilder: (context, index) {

                  final visitor =
                  Map<String, dynamic>.from(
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

  Widget _buildFilterChip(
      String label,
      String value,
      String current,
      Function(String) onTap,
      ) {
    final isActive = current == value;

    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: () => onTap(value),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.accent
                : AppColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive
                  ? AppColors.accent
                  : AppColors.divider,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isActive
                  ? Colors.white
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogItem(Map<String, dynamic> v) {

    final name =
        v['visitor_name'] ??
            v['name'] ??
            'Unknown';

    final purpose =
        v['purpose'] ?? '';

    final flat =
        v['flat'] ??
            v['flat_number'] ??
            '';

    final status =
        v['status'] ?? '';

    // FIXED FIELD NAMES
    final checkIn =
        v['checked_in_at'] ?? '';

    final checkOut =
        v['checked_out_at'] ?? '';

    return GestureDetector(
      onTap: () {
        Get.toNamed(
          '/visitor-detail',
          arguments: v,
        );
      },

      child: Container(
        margin: const EdgeInsets.only(bottom: 8),

        padding: const EdgeInsets.all(14),

        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),

        child: Row(
          children: [

            CircleAvatar(
              radius: 20,
              backgroundColor:
              AppHelpers.getStatusBgColor(status),

              child: Text(
                name.isNotEmpty
                    ? name[0].toUpperCase()
                    : '?',

                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppHelpers.getStatusColor(status),
                ),
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,

                children: [

                  Row(
                    children: [

                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      Container(
                        padding:
                        const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),

                        decoration: BoxDecoration(
                          color: AppHelpers
                              .getStatusBgColor(status),
                          borderRadius:
                          BorderRadius.circular(6),
                        ),

                        child: Text(
                          status.replaceAll('_', ' '),

                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppHelpers
                                .getStatusColor(status),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  Text(
                    '${purpose.isNotEmpty ? purpose : 'Visitor'} | Flat $flat',

                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),

                  if (checkIn.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),

                      child: Row(
                        children: [

                          Icon(
                            Icons.login,
                            size: 12,
                            color: AppColors.success,
                          ),

                          const SizedBox(width: 4),

                          Text(
                            AppHelpers.formatTime(checkIn),

                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textHint,
                            ),
                          ),

                          if (checkOut.isNotEmpty) ...[

                            const SizedBox(width: 10),

                            Icon(
                              Icons.logout,
                              size: 12,
                              color: AppColors.info,
                            ),

                            const SizedBox(width: 4),

                            Text(
                              AppHelpers.formatTime(checkOut),

                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textHint,
                              ),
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