import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

// ─── Local colour palette (extends AppColors) ──────────────────
class ResidentColors {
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

  // ─── Animation ──────────────────────────────────────────────────
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadResidents();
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

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ResidentColors.background,
      appBar: AppBar(
        title: const Text('All Residents'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: ResidentColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.pending_actions),
            onPressed: () => Get.toNamed('/residents/pending'),
            tooltip: 'Pending Approvals',
          ),
        ],
      ),
      body: Column(
        children: [
          // ─── Search & Filters ──────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: ResidentColors.textHint.withOpacity(0.1),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by name, flat, phone...',
                    hintStyle: const TextStyle(color: ResidentColors.textHint),
                    prefixIcon: const Icon(Icons.search, color: ResidentColors.textHint),
                    filled: true,
                    fillColor: ResidentColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (_) => setState(() => _applyFilters()),
                ),
                const SizedBox(height: 12),
                // ─── Status filter chips ──────────────────────────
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
                        ..._towers.map((t) => _buildTowerChip(t, t)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          // ─── Resident list ──────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline,
                      size: 56, color: ResidentColors.textHint),
                  const SizedBox(height: 12),
                  const Text('No residents found',
                      style: TextStyle(color: ResidentColors.textSecondary)),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadResidents,
              color: ResidentColors.primary,
              child: AnimatedOpacity(
                opacity: _visible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _filtered.length,
                  itemBuilder: (_, i) =>
                      _buildResidentTile(_filtered[i], i),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Filter chip (animated) ─────────────────────────────────────
  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
            colors: [ResidentColors.primary, ResidentColors.secondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : const LinearGradient(
            colors: [ResidentColors.background, ResidentColors.background],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? ResidentColors.primary : ResidentColors.divider,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : ResidentColors.textSecondary,
          ),
        ),
      ),
    );
  }

  // ─── Tower chip ──────────────────────────────────────────────────
  Widget _buildTowerChip(String? tower, String label) {
    final selected = _towerFilter == tower;
    return GestureDetector(
      onTap: () => setState(() {
        _towerFilter = tower;
        _applyFilters();
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
            colors: [ResidentColors.accent, ResidentColors.primary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : const LinearGradient(
            colors: [ResidentColors.background, ResidentColors.background],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? ResidentColors.accent : ResidentColors.divider,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : ResidentColors.textSecondary,
          ),
        ),
      ),
    );
  }

  // ─── Resident tile (glass‑morphic + spring scale) ──────────────
  Widget _buildResidentTile(Map<String, dynamic> resident, int index) {
    final status = resident['status'] ?? 'pending';
    final profileImage = resident['avatar'];

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: GestureDetector(
            onTap: () => Get.toNamed('/residents/detail', arguments: resident),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: ResidentColors.cardGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: ResidentColors.textHint.withOpacity(0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: ResidentColors.primary.withOpacity(0.1),
                    backgroundImage: (profileImage != null &&
                        profileImage.toString().isNotEmpty)
                        ? NetworkImage(profileImage.toString())
                        : null,
                    child: (profileImage == null || profileImage.toString().isEmpty)
                        ? Text(
                      (resident['name'] ?? 'R')[0].toUpperCase(),
                      style: const TextStyle(
                        color: ResidentColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                        : null,
                  ),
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
                            color: ResidentColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${resident['tower_name'] ?? ''} - ${resident['flat_number'] ?? ''}',
                          style: const TextStyle(
                              fontSize: 12, color: ResidentColors.textSecondary),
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
          ),
        );
      },
    );
  }
}







