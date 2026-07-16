import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';


class ComplaintDetailScreen extends StatefulWidget {
  const ComplaintDetailScreen({super.key});

  @override
  State<ComplaintDetailScreen> createState() => _ComplaintDetailScreenState();
}

class _ComplaintDetailScreenState extends State<ComplaintDetailScreen> {
  bool _isLoading = true;
  bool _isUpdating = false;
  Map<String, dynamic> _complaint = {};
  List<dynamic> _comments = [];
  final _commentController = TextEditingController();
  final _resolutionNoteController = TextEditingController();
  String? _selectedStatus;
  String? _assignedTo;
  List<dynamic> _staff = [];

  //  Helper: capitalize first letter
  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  // new line Safely extract category name (handles Map or String)
  String _getCategoryName() {
    final cat = _complaint['category'];
    if (cat is Map) return cat['name'] ?? '';
    if (cat is String) return cat;
    return '';
  }

  // Safely extract assigned_to name (handles Map or String)
  String _getAssignedToName() {
    final assigned = _complaint['assigned_to'];
    if (assigned is Map) return assigned['name'] ?? '';
    if (assigned is String) return assigned;
    return '';
  }

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) _complaint = args;
    _loadDetails();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _resolutionNoteController.dispose();
    super.dispose();
  }

  Future<void> _loadDetails() async {
    setState(() => _isLoading = true);
    try {
      final id = _complaint['id'] ?? _complaint['complaint_id'];
      final results = await Future.wait([

        ApiClient.get('community/$id'),
        ApiClient.get('community/complaints/$id/comments'),
        ApiClient.get('staff'),

        // ApiClient.get('complaints/$id'),
        // // ApiClient.get('complaints/$id/comments'),
        // ApiClient.get('committee/complaints/$id/comments'),
        // ApiClient.get('staff'),


        // ApiClient.get('committee/complaints/$id'),
        // ApiClient.get('committee/complaints/$id/comments'),
        // ApiClient.get('committee/staff-members'),
      ]);
      setState(() {
        _complaint = results[0]['data'] ?? _complaint;
        _comments = results[1]['data'] ?? [];
        _staff = results[2]['data'] ?? [];
        _selectedStatus = _complaint['status'];
        _assignedTo = _complaint['assigned_to_id']?.toString();
      });
    } catch (_) {
      // Optionally show error
    }
    setState(() => _isLoading = false);
  }
  Future<void> _updateStatus() async {
    if (_selectedStatus == null) return;

    setState(() => _isUpdating = true);

    try {
      final id = _complaint['id'] ?? _complaint['complaint_id'];

      String endpoint = '';

      switch (_selectedStatus) {
        case 'open':
          endpoint = 'complaints/$id/reopen';
          break;

        case 'in_progress':
          endpoint = 'complaints/$id/assign';
          break;

        case 'resolved':
          endpoint = 'complaints/$id/resolve';
          break;

        case 'closed':
          endpoint = 'complaints/$id/close';
          break;
      }

      print("Selected Status : $_selectedStatus");
      print("Endpoint : $endpoint");

      final response = await ApiClient.put(
        endpoint,
        body: {
          "resolution_note": _resolutionNoteController.text.trim(),
        },
      );

      print(response);

      if (response['success'] == true) {
        AppHelpers.showSuccess("Complaint updated");
        await _loadDetails();
        Navigator.pop(context, true);
      } else {
        AppHelpers.showError(response['message'] ?? 'Update failed');
      }
    } catch (e) {
      print(e);
      AppHelpers.showError("Failed to update");
    } finally {
      setState(() => _isUpdating = false);
    }
  }

  Future<void> _addComment() async {
    if (_commentController.text.trim().isEmpty) return;
    try {
      final id = _complaint['id'] ?? _complaint['complaint_id'];
      final response = await ApiClient.post('complaints/$id/comments', body: {
        'comment': _commentController.text.trim(),
      });
      if (response['success'] == true) {
        _commentController.clear();
        _loadDetails();
      }
    } catch (e) {
      AppHelpers.showError('Failed to add comment');
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _complaint['status'] ?? 'open';
    final priority = _complaint['priority'] ?? 'medium';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Complaint Details'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadDetails,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                        border: Border(
                          left: BorderSide(
                              color: AppHelpers.getPriorityColor(priority),
                              width: 4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppHelpers.getPriorityColor(priority)
                                      .withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _capitalize(priority), //
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppHelpers.getPriorityColor(priority),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppHelpers.getStatusBgColor(status),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _capitalize(status.replaceAll('_', ' ')), //
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppHelpers.getStatusColor(status),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _complaint['title'] ?? 'Untitled',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _complaint['description'] ?? '',
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              _buildInfoChip(Icons.apartment,
                                  'Flat ${_complaint['flat_number'] ?? ''}'),
                              _buildInfoChip(Icons.category, _getCategoryName()), //
                              _buildInfoChip(Icons.access_time,
                                  AppHelpers.timeAgo(_complaint['created_at'])),
                              if (_complaint['assigned_to'] != null)
                                _buildInfoChip(Icons.person_outline, _getAssignedToName()),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Actions card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Update Status',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary)),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            value: _selectedStatus,
                            decoration: InputDecoration(
                              labelText: 'Status',
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: ['open', 'in_progress', 'resolved', 'closed']
                                .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(_capitalize(s.replaceAll('_', ' '))), //
                            ))
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedStatus = v),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            value: _assignedTo,
                            decoration: InputDecoration(
                              labelText: 'Assign To',
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: _staff
                                .map((s) => DropdownMenuItem<String>(
                              value: s['id'].toString(),
                              child: Text(s['name'] ?? ''),
                            ))
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _assignedTo = v),
                          ),
                          const SizedBox(height: 12),

                          TextField(
                            controller: _resolutionNoteController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              labelText: 'Resolution Note',
                              hintText: 'Enter resolution note',
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed:
                              _isUpdating ? null : _updateStatus,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 14),
                                elevation: 0,
                              ),
                              child: _isUpdating
                                  ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white))
                                  : const Text('Update',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // const SizedBox(height: 16),////////
                    // // Comments
                    // const Text('Comments',
                    //     style: TextStyle(
                    //         fontSize: 16,
                    //         fontWeight: FontWeight.w700,
                    //         color: AppColors.textPrimary)),
                    // const SizedBox(height: 8),
                    // if (_comments.isEmpty)
                    //   Container(
                    //     padding: const EdgeInsets.all(16),
                    //     decoration: BoxDecoration(
                    //       color: AppColors.surface,
                    //       borderRadius: BorderRadius.circular(12),
                    //     ),
                    //     child: const Center(
                    //         child: Text('No comments yet',
                    //             style: TextStyle(
                    //                 color: AppColors.textHint))),
                    //   )
                    // else
                    //   ..._comments.map((c) => _buildCommentTile(c)),
                    // const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ),
          // Comment input
  //         Container(
  //           padding: const EdgeInsets.all(12),
  //           color: AppColors.surface,
  //           child: SafeArea(
  //             child: Row(
  //               children: [
  //                 Expanded(
  //                   child: TextField(
  //                     controller: _commentController,
  //                     decoration: InputDecoration(
  //                       hintText: 'Add a comment...',
  //                       hintStyle:
  //                       const TextStyle(color: AppColors.textHint),
  //                       filled: true,
  //                       fillColor: AppColors.background,
  //                       border: OutlineInputBorder(
  //                         borderRadius: BorderRadius.circular(24),
  //                         borderSide: BorderSide.none,
  //                       ),
  //                       contentPadding: const EdgeInsets.symmetric(
  //                           horizontal: 16, vertical: 10),
  //                     ),
  //                   ),
  //                 ),
  //                 const SizedBox(width: 8),
  //                 CircleAvatar(
  //                   backgroundColor: AppColors.accent,
  //                   child: IconButton(
  //                     icon: const Icon(Icons.send,
  //                         color: Colors.white, size: 18),
  //                     onPressed: _addComment,
  //                   ),
  //                 ),
  //               ],
  //             ),
  //           ),
  //         ),


        ],

      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textHint),
        const SizedBox(width: 4),
        Text(text,
            style:
            const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildCommentTile(Map<String, dynamic> comment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primary.withOpacity(0.1),
                child: Text(
                  (comment['author'] ?? 'U')[0].toUpperCase(),
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                comment['author'] ?? 'Unknown',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
              ),
              const Spacer(),
              Text(
                AppHelpers.timeAgo(comment['created_at']),
                style:
                const TextStyle(fontSize: 11, color: AppColors.textHint),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            comment['comment'] ?? '',
            style: const TextStyle(
                fontSize: 13, color: AppColors.textSecondary, height: 1.4),
          ),
        ],
      ),
    );
  }
}