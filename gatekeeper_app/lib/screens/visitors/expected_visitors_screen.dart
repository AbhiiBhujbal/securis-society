import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';

// ========== Use the same color palette as the home screen ==========
class NewColors {
  static const Color primary = Color(0xFF2C3E7A);      // Deep indigo-blue
  static const Color primaryDark = Color(0xFF1A235A);   // Darker navy
  static const Color accent = Color(0xFFFF6B35);        // Warm coral-orange
  static const Color accent2 = Color(0xFF38B2AC);       // Soft teal
  static const Color background = Color(0xFFF9FAFB);    // Light cream
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1A202C);
  static const Color textSecondary = Color(0xFF4A5568);
  static const Color textHint = Color(0xFFA0AEC0);
  static const Color error = Color(0xFFE53E3E);
  static const Color success = Color(0xFF38A169);
  static const Color warning = Color(0xFFD69E2E);
}

class ExpectedVisitorsScreen extends StatefulWidget {
  const ExpectedVisitorsScreen({super.key});

  @override
  State<ExpectedVisitorsScreen> createState() => _ExpectedVisitorsScreenState();
}

class _ExpectedVisitorsScreenState extends State<ExpectedVisitorsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  List<dynamic> _expected = [];
  List<dynamic> _checkedIn = [];
  List<dynamic> _checkedOut = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAllVisitors();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllVisitors() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        ApiClient.get('guard/expected-visitors?date=today'),
        ApiClient.get('guard/checked-in-visitors?date=today'),
        ApiClient.get('guard/checked-out-visitors?date=today'),
      ]);

      final expectedResponse = results[0];
      final checkedInResponse = results[1];
      final checkedOutResponse = results[2];

      // Process Expected
      if (expectedResponse['success'] == true) {
        dynamic data = expectedResponse['data'];
        List<dynamic> expectedList = [];
        if (data is List) {
          expectedList = data;
        } else if (data is Map && data.containsKey('expected_visitors')) {
          expectedList = data['expected_visitors'];
        } else if (data is Map && data.containsKey('visitors')) {
          expectedList = data['visitors'];
        }
        setState(() => _expected = expectedList);
      }

      // Process Checked In
      if (checkedInResponse['success'] == true) {
        dynamic data = checkedInResponse['data'];
        List<dynamic> checkedInList = [];
        if (data is List) {
          checkedInList = data;
        } else if (data is Map && data.containsKey('checked_in_visitors')) {
          checkedInList = data['checked_in_visitors'];
        } else if (data is Map && data.containsKey('visitors')) {
          checkedInList = data['visitors'];
        }
        setState(() => _checkedIn = checkedInList);
      }

      // Process Checked Out
      if (checkedOutResponse['success'] == true) {
        dynamic data = checkedOutResponse['data'];
        List<dynamic> checkedOutList = [];
        if (data is List) {
          checkedOutList = data;
        } else if (data is Map && data.containsKey('checked_out_visitors')) {
          checkedOutList = data['checked_out_visitors'];
        } else if (data is Map && data.containsKey('visitors')) {
          checkedOutList = data['visitors'];
        }
        setState(() => _checkedOut = checkedOutList);
      }
    } catch (e) {
      AppHelpers.showError('Failed to load visitors');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<dynamic> _filterList(List<dynamic> list) {
    if (_searchQuery.isEmpty) return list;
    return list.where((v) {
      final name = (v['visitor_name'] ?? v['name'] ?? '').toString().toLowerCase();
      final flat = (v['flat_number'] ?? v['flat'] ?? '').toString().toLowerCase();
      final q = _searchQuery.toLowerCase();
      return name.contains(q) || flat.contains(q);
    }).toList();
  }

  Future<void> _approveVisitor(Map<String, dynamic> visitor) async {
    try {
      final response = await ApiClient.put('visitors/${visitor['id']}/approve');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Visitor approved');
        _loadAllVisitors();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed');
      }
    } catch (e) {
      AppHelpers.showError('Action failed');
    }
  }

  Future<void> _rejectVisitor(Map<String, dynamic> visitor) async {
    try {
      final response = await ApiClient.put('visitors/${visitor['id']}/reject');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Visitor rejected');
        _loadAllVisitors();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed');
      }
    } catch (e) {
      AppHelpers.showError('Action failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: NewColors.accent))
                : TabBarView(
              controller: _tabController,
              children: [
                _buildList(_filterList(_expected), showActions: true),
                _buildList(_filterList(_checkedIn), showActions: false),
                _buildList(_filterList(_checkedOut), showActions: false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- APP BAR (gradient, consistent with home) ----------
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
        'Visitors',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      bottom: TabBar(
        controller: _tabController,
        indicatorColor: NewColors.accent,
        labelColor: NewColors.accent,
        unselectedLabelColor: Colors.white60,
        tabs: [
          Tab(text: 'Expected (${_expected.length})'),
          Tab(text: 'Checked In (${_checkedIn.length})'),
          Tab(text: 'Checked Out (${_checkedOut.length})'),
        ],
      ),
    );
  }

  // ---------- SEARCH BAR (modern, subtle) ----------
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: NewColors.background,
      child: TextField(
        onChanged: (val) => setState(() => _searchQuery = val),
        decoration: InputDecoration(
          hintText: 'Search by name or flat...',
          hintStyle: TextStyle(color: NewColors.textHint, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: NewColors.textHint),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: NewColors.accent, width: 1.5),
          ),
        ),
      ),
    );
  }

  // ---------- LIST VIEW ----------
  Widget _buildList(List<dynamic> list, {bool showActions = false}) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_off_outlined, size: 56, color: NewColors.textHint),
            const SizedBox(height: 12),
            Text(
              'No visitors found',
              style: TextStyle(fontSize: 15, color: NewColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAllVisitors,
      color: NewColors.accent,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (context, i) {
          final visitor = Map<String, dynamic>.from(list[i]);
          return _buildVisitorCard(visitor, showActions: showActions);
        },
      ),
    );
  }

  // ---------- MODERN VISITOR CARD (glass‑inspired) ----------
  Widget _buildVisitorCard(Map<String, dynamic> visitor, {bool showActions = false}) {
    final name = visitor['name'] ?? visitor['visitor_name'] ?? 'Unknown';
    final purpose = visitor['purpose'] ?? '';
    final flat = visitor['flat_number'] ?? visitor['flat'] ?? '';
    final time = visitor['valid_from'] ?? visitor['checked_in_at'] ?? visitor['checked_out_at'] ?? '';
    final status = visitor['status'] ?? 'expected';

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
        statusColor = NewColors.warning;
        statusBgColor = NewColors.warning.withOpacity(0.12);
    }

    return GestureDetector(
      onTap: () => Get.toNamed('/visitors/detail', arguments: visitor),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: statusBgColor,
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: NewColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        purpose.isNotEmpty ? '$purpose  •  Flat $flat' : 'Flat $flat',
                        style: TextStyle(
                          fontSize: 13,
                          color: NewColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
            if (time.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    const SizedBox(width: 60),
                    Icon(Icons.access_time, size: 14, color: NewColors.textHint),
                    const SizedBox(width: 6),
                    Text(
                      AppHelpers.formatTime(time),
                      style: TextStyle(fontSize: 12, color: NewColors.textHint),
                    ),
                  ],
                ),
              ),
            if (showActions)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    const SizedBox(width: 60),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _rejectVisitor(visitor),
                        icon: const Icon(Icons.close, size: 16),
                        label: const Text('Reject', style: TextStyle(fontSize: 13)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: NewColors.error,
                          side: const BorderSide(color: NewColors.error),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _approveVisitor(visitor),
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('Approve', style: TextStyle(fontSize: 13)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: NewColors.success,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          elevation: 0,
                        ),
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













