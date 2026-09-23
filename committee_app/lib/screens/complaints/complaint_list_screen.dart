import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../screens/complaints/complaint_categories_screen.dart';
import '../../screens/complaints/complaint_detail_screen.dart';

// ─── LOCAL COLOUR PALETTE ────────────────────────────────────────
class ComplaintColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color divider = Color(0xFFE5E7EB);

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

  // ─── Fade‑in ────────────────────────────────────────────────────
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadComplaints();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── Data loading (unchanged) ──────────────────────────────────
  Future<void> _loadComplaints() async {
    setState(() => _isLoading = true);
    try {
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

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ComplaintColors.background,
      appBar: AppBar(
        title: const Text('Complaints'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: ComplaintColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.category),
            onPressed: () => Get.to(() => const ComplaintCategoriesScreen()),
            tooltip: 'Categories',
          ),
        ],
      ),
      body: Column(
        children: [
          // ─── Search & Filters (glass‑morphic) ────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: ComplaintColors.cardGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: ComplaintColors.textHint.withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search complaints...',
                    hintStyle: const TextStyle(color: ComplaintColors.textHint),
                    prefixIcon:
                    const Icon(Icons.search, color: ComplaintColors.textHint),
                    filled: true,
                    fillColor: ComplaintColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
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
                      _buildFilterChip('All', _statusFilter == 'all', () {
                        setState(() {
                          _statusFilter = 'all';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildFilterChip('Open', _statusFilter == 'open', () {
                        setState(() {
                          _statusFilter = 'open';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildFilterChip('In Progress', _statusFilter == 'in_progress',
                              () {
                            setState(() {
                              _statusFilter = 'in_progress';
                              _applyFilters();
                            });
                          }),
                      const SizedBox(width: 8),
                      _buildFilterChip('Resolved', _statusFilter == 'resolved', () {
                        setState(() {
                          _statusFilter = 'resolved';
                          _applyFilters();
                        });
                      }),
                      const SizedBox(width: 8),
                      _buildFilterChip('Closed', _statusFilter == 'closed', () {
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
          // ─── Complaint list ──────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 56, color: ComplaintColors.textHint),
                  const SizedBox(height: 12),
                  const Text('No complaints found',
                      style:
                      TextStyle(color: ComplaintColors.textSecondary)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadComplaints,
              color: ComplaintColors.primary,
              child: AnimatedOpacity(
                opacity: _visible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _filtered.length,
                  itemBuilder: (_, i) =>
                      _buildComplaintTile(_filtered[i], i),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Status filter chip (animated) ─────────────────────────────
  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
            colors: [ComplaintColors.primary, ComplaintColors.secondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : const LinearGradient(
            colors: [ComplaintColors.background, ComplaintColors.background],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? ComplaintColors.primary : ComplaintColors.divider,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : ComplaintColors.textSecondary,
          ),
        ),
      ),
    );
  }

  // ─── Priority filter chip (with colour) ────────────────────────
  Widget _buildPriorityChip(String label, String value) {
    final selected = _priorityFilter == value;
    final color = value == 'all'
        ? ComplaintColors.textSecondary
        : AppHelpers.getPriorityColor(value);
    return GestureDetector(
      onTap: () =>
          setState(() {
            _priorityFilter = value;
            _applyFilters();
          }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
            colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : const LinearGradient(
            colors: [ComplaintColors.background, ComplaintColors.background],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : ComplaintColors.divider,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? color : ComplaintColors.textSecondary,
          ),
        ),
      ),
    );
  }

  // ─── Complaint tile (glass‑morphic with priority border) ──────
  Widget _buildComplaintTile(Map<String, dynamic> complaint, int index) {
    final status = complaint['status'] ?? 'open';
    final priority = complaint['priority'] ?? 'medium';
    final priorityColor = AppHelpers.getPriorityColor(priority);

    String displayStatus = status.replaceAll('_', ' ');
    if (displayStatus.isNotEmpty) {
      displayStatus = _capitalize(displayStatus);
    }

    String categoryName = '';
    final category = complaint['category'];
    if (category is Map) {
      categoryName = category['name'] ?? '';
    } else if (category is String) {
      categoryName = category;
    }

    String assignedTo = '';
    final assigned = complaint['assigned_to'];
    if (assigned is Map) {
      assignedTo = assigned['name'] ?? '';
    } else if (assigned is String) {
      assignedTo = assigned;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: GestureDetector(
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
                gradient: ComplaintColors.cardGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: priorityColor.withOpacity(0.08),
                    blurRadius: 6,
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
                      Expanded(
                        child: Text(
                          complaint['title'] ?? 'Untitled',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: ComplaintColors.textPrimary,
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
                      Icon(Icons.apartment, size: 14, color: ComplaintColors.textHint),
                      const SizedBox(width: 4),
                      Text(
                        'Flat ${complaint['flat_number'] ?? ''}',
                        style: const TextStyle(
                            fontSize: 12, color: ComplaintColors.textSecondary),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.category, size: 14, color: ComplaintColors.textHint),
                      const SizedBox(width: 4),
                      Text(
                        categoryName,
                        style: const TextStyle(
                            fontSize: 12, color: ComplaintColors.textSecondary),
                      ),
                      const Spacer(),
                      Text(
                        AppHelpers.timeAgo(complaint['created_at']),
                        style: const TextStyle(
                            fontSize: 11, color: ComplaintColors.textHint),
                      ),
                    ],
                  ),
                  if (assignedTo.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.person_outline, size: 14,
                            color: ComplaintColors.textHint),
                        const SizedBox(width: 4),
                        Text(
                          'Assigned: $assignedTo',
                          style: const TextStyle(
                              fontSize: 12, color: ComplaintColors.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
