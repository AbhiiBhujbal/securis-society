import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

// ─── LOCAL COLOUR PALETTE ────────────────────────────────────────
class DetailColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
  );
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white, Color(0xFFF8F9FE)],
  );
}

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

  // ─── Helpers (UNCHANGED) ──────────────────────────────────────
  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  String _getCategoryName() {
    final cat = _complaint['category'];
    if (cat is Map) return cat['name'] ?? '';
    if (cat is String) return cat;
    return '';
  }

  String _getAssignedToName() {
    final assigned = _complaint['assigned_to'];
    if (assigned is Map) return assigned['name'] ?? '';
    if (assigned is String) return assigned;
    return '';
  }

  // ─── Fade‑in animation ─────────────────────────────────────────
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) _complaint = args;
    _loadDetails();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    _resolutionNoteController.dispose();
    super.dispose();
  }

  // ─── Data loading (UNCHANGED) ──────────────────────────────────
  Future<void> _loadDetails() async {
    setState(() => _isLoading = true);
    try {
      final id = _complaint['id'] ?? _complaint['complaint_id'];
      final results = await Future.wait([
        ApiClient.get('community/$id'),
        ApiClient.get('community/complaints/$id/comments'),
        ApiClient.get('staff'),
      ]);
      setState(() {
        _complaint = results[0]['data'] ?? _complaint;
        _comments = results[1]['data'] ?? [];
        _staff = results[2]['data'] ?? [];
        _selectedStatus = _complaint['status'];
        _assignedTo = _complaint['assigned_to_id']?.toString();
      });
    } catch (_) {
      // silent
    }
    setState(() => _isLoading = false);
  }

  // ─── Status update (UNCHANGED) ─────────────────────────────────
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
      final response = await ApiClient.put(
        endpoint,
        body: {"resolution_note": _resolutionNoteController.text.trim()},
      );
      if (response['success'] == true) {
        AppHelpers.showSuccess("Complaint updated");
        await _loadDetails();
        Navigator.pop(context, true);
      } else {
        AppHelpers.showError(response['message'] ?? 'Update failed');
      }
    } catch (e) {
      AppHelpers.showError("Failed to update");
    } finally {
      setState(() => _isUpdating = false);
    }
  }

  // ─── Add comment (kept but UI removed) ─────────────────────────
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

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final status = _complaint['status'] ?? 'open';
    final priority = _complaint['priority'] ?? 'medium';
    final priorityColor = AppHelpers.getPriorityColor(priority);

    return Scaffold(
      backgroundColor: DetailColors.background,
      appBar: AppBar(
        title: const Text('Complaint Details'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: DetailColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadDetails,
        color: DetailColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: AnimatedOpacity(
            opacity: _visible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Title card (glass‑morphic) ──────────────
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.9, end: 1.0),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.elasticOut,
                  builder: (context, scale, child) {
                    return Transform.scale(
                      scale: scale,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: DetailColors.cardGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: priorityColor.withOpacity(0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border(
                            left: BorderSide(
                              color: priorityColor,
                              width: 4,
                            ),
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
                                    color: priorityColor.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _capitalize(priority),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: priorityColor,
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
                                    _capitalize(status.replaceAll('_', ' ')),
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
                                color: DetailColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _complaint['description'] ?? '',
                              style: const TextStyle(
                                fontSize: 14,
                                color: DetailColors.textSecondary,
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
                                _buildInfoChip(Icons.category, _getCategoryName()),
                                _buildInfoChip(Icons.access_time,
                                    AppHelpers.timeAgo(_complaint['created_at'])),
                                if (_complaint['assigned_to'] != null)
                                  _buildInfoChip(Icons.person_outline, _getAssignedToName()),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // ─── Actions card (glass‑morphic) ────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: DetailColors.cardGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: DetailColors.textHint.withOpacity(0.1),
                        blurRadius: 6,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Update Status',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DetailColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedStatus,
                        decoration: InputDecoration(
                          labelText: 'Status',
                          filled: true,
                          fillColor: DetailColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                        items: ['open', 'in_progress', 'resolved', 'closed']
                            .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(_capitalize(s.replaceAll('_', ' '))),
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
                          fillColor: DetailColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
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
                          fillColor: DetailColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isUpdating ? null : _updateStatus,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: DetailColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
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
                              : const Text(
                            'Update',
                            style: TextStyle(
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Widget helpers ─────────────────────────────────────────────
  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: DetailColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: DetailColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: DetailColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentTile(Map<String, dynamic> comment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: DetailColors.cardGradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: DetailColors.textHint.withOpacity(0.06),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: DetailColors.primary.withOpacity(0.12),
                child: Text(
                  (comment['author'] ?? 'U')[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: DetailColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comment['author'] ?? 'Unknown',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: DetailColors.textPrimary,
                      ),
                    ),
                    Text(
                      AppHelpers.timeAgo(comment['created_at']),
                      style: const TextStyle(
                        fontSize: 11,
                        color: DetailColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            comment['comment'] ?? '',
            style: const TextStyle(
              fontSize: 14,
              color: DetailColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
















