import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

String capitalize(String? str) {
  if (str == null || str.isEmpty) return '';
  return str[0].toUpperCase() + str.substring(1);
}

class ResidentListScreen extends StatefulWidget {
  const ResidentListScreen({super.key});

  @override
  State<ResidentListScreen> createState() => _ResidentListScreenState();
}

class _ResidentListScreenState extends State<ResidentListScreen> {
  bool _isLoading = true;
  List<dynamic> _residents = [];
  List<dynamic> _filtered = [];
  List<dynamic> _towers = [];
  String _statusFilter = 'all';
  String? _towerFilter;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadResidents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadResidents() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient.get('committee/residents'),
        ApiClient.get('committee/towers'),
      ]);
      setState(() {
        _residents = results[0]['data'] ?? [];
        _towers = results[1]['data'] ?? [];
        _applyFilters();
      });
    } catch (e) {
      try {
        final response = await ApiClient.get('committee/residents');
        setState(() {
          _residents = response['data'] ?? [];
          _towers = [];
          _applyFilters();
        });
      } catch (e2) {
        AppHelpers.showError('Failed to load residents');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    _filtered = _residents.where((r) {
      if (_statusFilter != 'all' && r['status'] != _statusFilter) return false;
      if (_towerFilter != null && r['tower_name'] != _towerFilter) return false;
      if (_searchController.text.isNotEmpty) {
        final q = _searchController.text.toLowerCase();
        final name = (r['name'] ?? '').toString().toLowerCase();
        final flat = (r['flat_number'] ?? '').toString().toLowerCase();
        final phone = (r['phone'] ?? '').toString().toLowerCase();
        if (!name.contains(q) && !flat.contains(q) && !phone.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('All Residents'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [

          IconButton(
            icon: const Icon(Icons.pending_actions),
            onPressed: () {
              debugPrint('debug');
              Get.toNamed('/residents/pending');
            },
            tooltip: 'Pending Approvals',
          ),

        ],
      ),
      body: Column(
        children: [
          // Search & Filters
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by name, flat, phone...',
                    hintStyle: const TextStyle(color: AppColors.textHint),
                    prefixIcon: const Icon(Icons.search, color: AppColors.textHint),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (_) => setState(() => _applyFilters()),
                ),
                const SizedBox(height: 12),
                // ─── FIX: Horizontal scrollable filter chips ───
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('All', _statusFilter == 'all', () {
                        setState(() {
                          _statusFilter = 'all';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildFilterChip('Approved', _statusFilter == 'approved', () {
                        setState(() {
                          _statusFilter = 'approved';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildFilterChip('Pending', _statusFilter == 'pending', () {
                        setState(() {
                          _statusFilter = 'pending';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildFilterChip('Rejected', _statusFilter == 'rejected', () {
                        setState(() {
                          _statusFilter = 'rejected';
                          _applyFilters();
                        });
                      }),
                    ],
                  ),
                ),
                if (_towers.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _buildTowerChip(null, 'All Towers'),
                        ..._towers.map((t) =>
                            _buildTowerChip(t, t)), // ✅ fixed
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          // List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.people_outline,
                      size: 56, color: AppColors.textHint),
                  const SizedBox(height: 12),
                  const Text('No residents found',
                      style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadResidents,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filtered.length,
                itemBuilder: (_, i) =>
                    _buildResidentTile(_filtered[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), // added horizontal padding
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildTowerChip(String? tower, String label) {
    final selected = _towerFilter == tower;
    return GestureDetector(
      onTap: () => setState(() {
        _towerFilter = tower;
        _applyFilters();
      }),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  // Widget _buildResidentTile(Map<String, dynamic> resident) {
  //   final status = resident['status'] ?? 'pending';

  Widget _buildResidentTile(Map<String, dynamic> resident) {
    final status = resident['status'] ?? 'pending';
    final profileImage = resident['avatar'];

    print(resident);

    // return GestureDetector(

    // print(resident); ////


    return GestureDetector(
      onTap: () => Get.toNamed('/residents/detail', arguments: resident),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
        ),
        child: Row(
          children: [

        // final profileImage = resident['profile_image']; //
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.primary.withOpacity(0.1),
              backgroundImage: (profileImage != null &&
                  profileImage.toString().isNotEmpty)
                  ? NetworkImage(profileImage.toString())
                  : null,
              child: (profileImage == null || profileImage.toString().isEmpty)
                  ? Text(
                (resident['name'] ?? 'R')[0].toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              )
                  : null,
            ),

        // final profileImage = resident['profile_image'];/////
        //
        //     CircleAvatar(
        //       radius: 22,
        //       backgroundColor: AppColors.primary.withOpacity(0.1),
        //     backgroundImage: profileImage != null &&//////
        //       child: Text(
        //         (resident['name'] ?? 'R')[0].toUpperCase(),
        //         style: const TextStyle(
        //           color: AppColors.primary,
        //           fontWeight: FontWeight.w700,
        //         ),
        //       ),
        //     ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    resident['name'] ?? 'Unknown',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${resident['tower_name'] ?? ''} - ${resident['flat_number'] ?? ''}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppHelpers.getStatusBgColor(status),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                capitalize(status),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppHelpers.getStatusColor(status),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}