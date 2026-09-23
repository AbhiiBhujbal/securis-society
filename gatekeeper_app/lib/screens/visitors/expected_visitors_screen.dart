import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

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
      // Load all three lists in parallel
      final results = await Future.wait([
        ApiClient.get('guard/expected-visitors?date=today'),
        ApiClient.get('guard/checked-in-visitors?date=today'),
        ApiClient.get('guard/checked-out-visitors?date=today'),
      ]);

      final expectedResponse = results[0];
      final checkedInResponse = results[1];
      final checkedOutResponse = results[2];

      print('=== Expected Response ===');
      print(expectedResponse);
      print('=== Checked In Response ===');
      print(checkedInResponse);
      print('=== Checked Out Response ===');
      print(checkedOutResponse);

      // Process Expected Visitors
      if (expectedResponse['success'] == true) {
        dynamic data = expectedResponse['data'];
        List<dynamic> expectedList = [];

        if (data is List) {
          expectedList = data;
        } else if (data is Map && data.containsKey('expected_visitors')) {
          expectedList = data['expected_visitors'];
        } else if (data is Map && data.containsKey('visitors')) {
          expectedList = data['visitors'];
        } else {
          expectedList = [];
        }

        setState(() {
          _expected = expectedList;
        });
      }

      // Process Checked In Visitors
      if (checkedInResponse['success'] == true) {
        dynamic data = checkedInResponse['data'];
        List<dynamic> checkedInList = [];

        if (data is List) {
          checkedInList = data;
        } else if (data is Map && data.containsKey('checked_in_visitors')) {
          checkedInList = data['checked_in_visitors'];
        } else if (data is Map && data.containsKey('visitors')) {
          checkedInList = data['visitors'];
        } else {
          checkedInList = [];
        }

        setState(() {
          _checkedIn = checkedInList;
        });
      }

      // Process Checked Out Visitors
      if (checkedOutResponse['success'] == true) {
        dynamic data = checkedOutResponse['data'];
        List<dynamic> checkedOutList = [];

        if (data is List) {
          checkedOutList = data;
        } else if (data is Map && data.containsKey('checked_out_visitors')) {
          checkedOutList = data['checked_out_visitors'];
        } else if (data is Map && data.containsKey('visitors')) {
          checkedOutList = data['visitors'];
        } else {
          checkedOutList = [];
        }

        setState(() {
          _checkedOut = checkedOutList;
        });
      }

      print('Expected count: ${_expected.length}');
      print('Checked In count: ${_checkedIn.length}');
      print('Checked Out count: ${_checkedOut.length}');

    } catch (e) {
      print('Exception: $e');
      AppHelpers.showError('Failed to load visitors');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Expected Visitors', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accent,
          labelColor: AppColors.accent,
          unselectedLabelColor: Colors.white60,
          tabs: [
            Tab(text: 'Expected (${_expected.length})'),
            Tab(text: 'Checked In (${_checkedIn.length})'),
            Tab(text: 'Checked Out (${_checkedOut.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search by name or flat...',
                hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: AppColors.textHint),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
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

  Widget _buildList(List<dynamic> list, {bool showActions = false}) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_off_outlined, size: 56, color: AppColors.textHint),
            const SizedBox(height: 12),
            Text(
              'No visitors found',
              style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAllVisitors,
      color: AppColors.accent,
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

  Widget _buildVisitorCard(Map<String, dynamic> visitor, {bool showActions = false}) {
    final name = visitor['name'] ?? visitor['visitor_name'] ?? 'Unknown';
    final purpose = visitor['purpose'] ?? '';
    final flat = visitor['flat_number'] ?? visitor['flat'] ?? '';
    final time = visitor['valid_from'] ?? visitor['checked_in_at'] ?? visitor['checked_out_at'] ?? '';
    final status = visitor['status'] ?? 'expected';

    return GestureDetector(
      onTap: () => Get.toNamed('/visitors/detail', arguments: visitor),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppHelpers.getStatusBgColor(status),
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppHelpers.getStatusColor(status),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(
                        purpose.isNotEmpty ? '$purpose  |  Flat $flat' : 'Flat $flat',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppHelpers.getStatusBgColor(status),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status.replaceAll('_', ' ').toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppHelpers.getStatusColor(status),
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
                    const SizedBox(width: 56),
                    Icon(Icons.access_time, size: 13, color: AppColors.textHint),
                    const SizedBox(width: 4),
                    Text(
                      AppHelpers.formatTime(time),
                      style: const TextStyle(fontSize: 12, color: AppColors.textHint),
                    ),
                  ],
                ),
              ),
            if (showActions)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    const SizedBox(width: 56),
                    // Expanded(
                    //   child: OutlinedButton.icon(
                    //     onPressed: () => _rejectVisitor(visitor),
                    //     icon: const Icon(Icons.close, size: 16),
                    //     label: const Text('Reject', style: TextStyle(fontSize: 12)),
                    //     style: OutlinedButton.styleFrom(
                    //       foregroundColor: AppColors.error,
                    //       side: const BorderSide(color: AppColors.error),
                    //       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    //       padding: const EdgeInsets.symmetric(vertical: 8),
                    //     ),
                    //   ),
                    // ),
                    const SizedBox(width: 10),
                    // Expanded(
                    //   child: ElevatedButton.icon(
                    //     onPressed: () => _approveVisitor(visitor),
                    //     icon: const Icon(Icons.check, size: 16),
                    //     label: const Text('Approve', style: TextStyle(fontSize: 12)),
                    //     style: ElevatedButton.styleFrom(
                    //       backgroundColor: AppColors.success,
                    //       foregroundColor: Colors.white,
                    //       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    //       padding: const EdgeInsets.symmetric(vertical: 8),
                    //       elevation: 0,
                    //     ),
                    //   ),
                    // ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}