import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../screens/complaints/complaint_categories_screen.dart';
import '../../screens/complaints/complaint_detail_screen.dart';

class ComplaintListScreen extends StatefulWidget {
  const ComplaintListScreen({super.key});

  @override
  State<ComplaintListScreen> createState() => _ComplaintListScreenState();
}

class _ComplaintListScreenState extends State<ComplaintListScreen> {
  bool _isLoading = true;
  List<dynamic> _complaints = [];
  List<dynamic> _filtered = [];
  String _statusFilter = 'all';
  String _priorityFilter = 'all';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadComplaints();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadComplaints() async {
    setState(() => _isLoading = true);
    try {
      // final response = await ApiClient.get('committee/complaints');
      final response = await ApiClient.get('complaints');
      setState(() {
        _complaints = response['data'] ?? [];
        _applyFilters();
      });
    } catch (e) {
      AppHelpers.showError('Failed to load complaints');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  //Complaints
  // 7.1 Get Complaint List
  // Method: GET
  // URL: https://securisglobal.com/community/api/v1/complaints
  // Access: Login required (send Bearer token).
  // Body: Not required.
  // Success Response: HTTP 200
  // {
  //   "success": true,
  //   "message": "Complaint retrieved successfully",
  //   "data": {},
  //   "timestamp": "2026-07-09T10:30:00+05:30"
  // }


  void _applyFilters() {
    _filtered = _complaints.where((c) {
      if (_statusFilter != 'all' && c['status'] != _statusFilter) return false;
      if (_priorityFilter != 'all' && c['priority'] != _priorityFilter) {
        return false;
      }
      if (_searchController.text.isNotEmpty) {
        final q = _searchController.text.toLowerCase();
        final title = (c['title'] ?? '').toString().toLowerCase();
        final flat = (c['flat_number'] ?? '').toString().toLowerCase();
        if (!title.contains(q) && !flat.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Complaints'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.category),
            onPressed: () => Get.to(() => const ComplaintCategoriesScreen()),
            // ✅ FIX
            tooltip: 'Categories',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search complaints...',
                    hintStyle: const TextStyle(color: AppColors.textHint),
                    prefixIcon:
                    const Icon(Icons.search, color: AppColors.textHint),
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
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildChip('All', _statusFilter == 'all', () {
                        setState(() {
                          _statusFilter = 'all';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildChip('Open', _statusFilter == 'open', () {
                        setState(() {
                          _statusFilter = 'open';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildChip('In Progress', _statusFilter == 'in_progress',
                              () {
                            setState(() {
                              _statusFilter = 'in_progress';
                              _applyFilters();
                            });
                          }),
                      const SizedBox(width: 8),
                      _buildChip('Resolved', _statusFilter == 'resolved', () {
                        setState(() {
                          _statusFilter = 'resolved';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildChip('Closed', _statusFilter == 'closed', () {
                        setState(() {
                          _statusFilter = 'closed';
                          _applyFilters();
                        });
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildPriorityChip('All Priority', 'all'),
                      const SizedBox(width: 8),
                      _buildPriorityChip('Urgent', 'urgent'),
                      const SizedBox(width: 8),
                      _buildPriorityChip('High', 'high'),
                      const SizedBox(width: 8),
                      _buildPriorityChip('Medium', 'medium'),
                      const SizedBox(width: 8),
                      _buildPriorityChip('Low', 'low'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 56, color: AppColors.textHint),
                  SizedBox(height: 12),
                  Text('No complaints found',
                      style:
                      TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadComplaints,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filtered.length,
                itemBuilder: (_, i) =>
                    _buildComplaintTile(_filtered[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(20),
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

  Widget _buildPriorityChip(String label, String value) {
    final selected = _priorityFilter == value;
    final color = value == 'all'
        ? AppColors.textSecondary
        : AppHelpers.getPriorityColor(value);
    return GestureDetector(
      onTap: () =>
          setState(() {
            _priorityFilter = value;
            _applyFilters();
          }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.15) : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? color : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildComplaintTile(Map<String, dynamic> complaint) {
    final status = complaint['status'] ?? 'open';
    final priority = complaint['priority'] ?? 'medium';

    String displayStatus = status.replaceAll('_', ' ');
    if (displayStatus.isNotEmpty) {
      displayStatus = _capitalize(displayStatus);
    }

    // ✅ Safely get category name
    String categoryName = '';
    final category = complaint['category'];
    if (category is Map) {
      categoryName = category['name'] ?? '';
    } else if (category is String) {
      categoryName = category;
    }

    // ✅ Safely get assigned_to (could be map or null)
    String assignedTo = '';
    final assigned = complaint['assigned_to'];
    if (assigned is Map) {
      assignedTo = assigned['name'] ?? '';
    } else if (assigned is String) {
      assignedTo = assigned;
    }

    return GestureDetector(
      // onTap: () => Get.toNamed('/complaint-detail', arguments: complaint),
      onTap: () async {
        final result = await Get.to(
              () => const ComplaintDetailScreen(),
          arguments: complaint,
        );

        if (result == true) {
          await _loadComplaints();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
          border: Border(
            left: BorderSide(
              color: AppHelpers.getPriorityColor(priority),
              width: 3,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    complaint['title'] ?? 'Untitled',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppHelpers.getStatusBgColor(status),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    displayStatus,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppHelpers.getStatusColor(status),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.apartment, size: 14, color: AppColors.textHint),
                const SizedBox(width: 4),
                Text(
                  'Flat ${complaint['flat_number'] ?? ''}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(width: 16),
                Icon(Icons.category, size: 14, color: AppColors.textHint),
                const SizedBox(width: 4),
                Text(
                  categoryName, // ✅ now safe
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                const Spacer(),
                Text(
                  AppHelpers.timeAgo(complaint['created_at']),
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textHint),
                ),
              ],
            ),
            if (assignedTo.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 14,
                      color: AppColors.textHint),
                  const SizedBox(width: 4),
                  Text(
                    'Assigned: $assignedTo', // ✅ now safe
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
//   Widget _buildComplaintTile(Map<String, dynamic> complaint) {
//     final status = complaint['status'] ?? 'open';
//     final priority = complaint['priority'] ?? 'medium';
//
//     String displayStatus = status.replaceAll('_', ' ');
//     if (displayStatus.isNotEmpty) {
//       displayStatus = _capitalize(displayStatus);
//     }
//
//     return GestureDetector(
//       onTap: () => Get.toNamed('/complaint-detail', arguments: complaint),
//       child: Container(
//         margin: const EdgeInsets.only(bottom: 10),
//         padding: const EdgeInsets.all(14),
//         decoration: BoxDecoration(
//           color: AppColors.surface,
//           borderRadius: BorderRadius.circular(12),
//           boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
//           border: Border(
//             left: BorderSide(
//               color: AppHelpers.getPriorityColor(priority),
//               width: 3,
//             ),
//           ),
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 Expanded(
//                   child: Text(
//                     complaint['title'] ?? 'Untitled',
//                     style: const TextStyle(
//                       fontSize: 15,
//                       fontWeight: FontWeight.w600,
//                       color: AppColors.textPrimary,
//                     ),
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                 ),
//                 Container(
//                   padding:
//                   const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
//                   decoration: BoxDecoration(
//                     color: AppHelpers.getStatusBgColor(status),
//                     borderRadius: BorderRadius.circular(6),
//                   ),
//                   child: Text(
//                     displayStatus,
//                     style: TextStyle(
//                       fontSize: 11,
//                       fontWeight: FontWeight.w600,
//                       color: AppHelpers.getStatusColor(status),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 8),
//             Row(
//               children: [
//                 Icon(Icons.apartment, size: 14, color: AppColors.textHint),
//                 const SizedBox(width: 4),
//                 Text(
//                   'Flat ${complaint['flat_number'] ?? ''}',
//                   style: const TextStyle(
//                       fontSize: 12, color: AppColors.textSecondary),
//                 ),
//                 const SizedBox(width: 16),
//                 Icon(Icons.category, size: 14, color: AppColors.textHint),
//                 const SizedBox(width: 4),
//                 Text(
//                   complaint['category'] ?? '',
//                   style: const TextStyle(
//                       fontSize: 12, color: AppColors.textSecondary),
//                 ),
//                 const Spacer(),
//                 Text(
//                   AppHelpers.timeAgo(complaint['created_at']),
//                   style: const TextStyle(
//                       fontSize: 11, color: AppColors.textHint),
//                 ),
//               ],
//             ),
//             if (complaint['assigned_to'] != null) ...[
//               const SizedBox(height: 6),
//               Row(
//                 children: [
//                   const Icon(Icons.person_outline,
//                       size: 14, color: AppColors.textHint),
//                   const SizedBox(width: 4),
//                   Text(
//                     'Assigned: ${complaint['assigned_to']}',
//                     style: const TextStyle(
//                         fontSize: 12, color: AppColors.textSecondary),
//                   ),
//                 ],
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }
// }