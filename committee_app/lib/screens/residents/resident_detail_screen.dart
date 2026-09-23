import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';

// ─── SAFE CAPITALIZE HELPER ──────────────────────────────────────
String capitalize(String? str) {
  if (str == null || str.isEmpty) return '';
  return str[0].toUpperCase() + str.substring(1);
}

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
  static const Color info = Color(0xFF3B82F6);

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

class ResidentDetailScreen extends StatefulWidget {
  const ResidentDetailScreen({super.key});

  @override
  State<ResidentDetailScreen> createState() => _ResidentDetailScreenState();
}

class _ResidentDetailScreenState extends State<ResidentDetailScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _resident = {};
  List<dynamic> _familyMembers = [];
  List<dynamic> _vehicles = [];
  List<dynamic> _bills = [];
  List<dynamic> _complaints = [];

  // ─── Fade‑in ────────────────────────────────────────────────────
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) _resident = args;
    _loadDetails();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  // ─── Data loading (unchanged) ──────────────────────────────────
  Future<void> _loadDetails() async {
    setState(() => _isLoading = true);

    try {
      final id = _resident['id'] ?? _resident['resident_id'];

      final results = await Future.wait([
        ApiClient.get('residents/family/$id'),
        ApiClient.get('committee/residents/$id/family'),
        ApiClient.get('committee/residents/$id/vehicles'),
        ApiClient.get('committee/residents/$id/bills',
          params: {'limit': '5'},
        ),
        ApiClient.get(
          'committee/resident-profile/$id/complaints',
          params: {'limit': '5'},
        ),
      ]);

      dynamic residentData = results[0]['data'];
      Map<String, dynamic> resident = _resident;

      if (residentData is List) {
        try {
          resident = Map<String, dynamic>.from(
            residentData.firstWhere(
                  (e) => e['id'].toString() == id.toString(),
            ),
          );
        } catch (_) {
          resident = _resident;
        }
      } else if (residentData is Map) {
        resident = Map<String, dynamic>.from(residentData);
      }

      setState(() {
        _resident = resident;
        _familyMembers = results[1]['data'] is List ? results[1]['data'] : [];
        _vehicles = results[2]['data'] is List ? results[2]['data'] : [];
        _bills = results[3]['data'] is List ? results[3]['data'] : [];
        _complaints = results[4]['data'] is List ? results[4]['data'] : [];
      });
    } catch (e) {
      print("Resident Detail Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final status = _resident['status'] ?? 'pending';
    return Scaffold(
      backgroundColor: DetailColors.background,
      appBar: AppBar(
        title: const Text('Resident Details'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: DetailColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            onSelected: (val) => _handleAction(val),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'approve', child: Text('Approve')),
              const PopupMenuItem(value: 'block', child: Text('Block')),
              const PopupMenuItem(value: 'remove', child: Text('Remove')),
            ],
          ),
        ],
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
                // ─── Profile card (glass‑morphic) ────────────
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
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: DetailColors.textHint.withOpacity(0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // ─── Avatar ──────────────────────────
                            CircleAvatar(
                              radius: 40,
                              backgroundColor: DetailColors.primary.withOpacity(0.1),
                              child: (_resident['avatar'] != null &&
                                  _resident['avatar'].toString().isNotEmpty)
                                  ? ClipOval(
                                child: Image.network(
                                  _resident['avatar'],
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                  loadingBuilder: (context, child, progress) {
                                    if (progress == null) return child;
                                    return const SizedBox(
                                      width: 30,
                                      height: 30,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    );
                                  },
                                  errorBuilder: (context, error, stackTrace) {
                                    return Text(
                                      (_resident['name'] ?? 'R')[0].toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.bold,
                                        color: DetailColors.primary,
                                      ),
                                    );
                                  },
                                ),
                              )
                                  : Text(
                                (_resident['name'] ?? 'R')[0].toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: DetailColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _resident['name'] ?? 'Unknown',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: DetailColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_resident['tower_name'] ?? ''} - ${_resident['flat_number'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 14,
                                color: DetailColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppHelpers.getStatusBgColor(status),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                capitalize(status),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppHelpers.getStatusColor(status),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // ─── Contact Information ──────────────────────
                _buildInfoSection('Contact Information', [
                  _buildInfoRow(Icons.numbers, 'Resident ID', _resident['id']?.toString() ?? 'N/A'),
                  _buildInfoRow(Icons.phone, 'Phone', _resident['phone'] ?? 'N/A'),
                  if (_resident['email'] != null && _resident['email'].isNotEmpty)
                    _buildInfoRow(Icons.email, 'Email', _resident['email']!),
                  _buildInfoRow(Icons.calendar_today, 'Move-in Date',
                      AppHelpers.formatDate(_resident['move_in_date'])),
                  _buildInfoRow(Icons.badge, 'Ownership',
                      _resident['ownership_type'] ?? 'Owner'),
                ]),
                const SizedBox(height: 16),

                // ─── Family Members ────────────────────────────
                _buildListSection(
                  'Family Members',
                  _familyMembers,
                      (m) => ListTile(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: DetailColors.info.withOpacity(0.12),
                      child: const Icon(Icons.person, size: 18, color: DetailColors.info),
                    ),
                    title: Text(m['name'] ?? '',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text(m['relation'] ?? '',
                        style: const TextStyle(fontSize: 12, color: DetailColors.textSecondary)),
                  ),
                ),
                const SizedBox(height: 16),

                // ─── Vehicles ──────────────────────────────────
                _buildListSection(
                  'Vehicles',
                  _vehicles,
                      (v) => ListTile(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: DetailColors.secondary.withOpacity(0.12),
                      child: const Icon(Icons.directions_car, size: 18, color: DetailColors.secondary),
                    ),
                    title: Text(v['vehicle_number'] ?? '',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text('${v['vehicle_type'] ?? ''} - ${v['make'] ?? ''}',
                        style: const TextStyle(fontSize: 12, color: DetailColors.textSecondary)),
                  ),
                ),
                const SizedBox(height: 16),

                // ─── Recent Bills ──────────────────────────────
                _buildListSection(
                  'Recent Bills',
                  _bills,
                      (b) => ListTile(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: DetailColors.success.withOpacity(0.12),
                      child: const Icon(Icons.receipt, size: 18, color: DetailColors.success),
                    ),
                    title: Text(b['title'] ?? 'Bill',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text(AppHelpers.formatDate(b['due_date']),
                        style: const TextStyle(fontSize: 12, color: DetailColors.textSecondary)),
                    trailing: Text(
                      AppHelpers.formatCurrency(b['total_amount']),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppHelpers.getStatusColor(b['status'] ?? 'pending'),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ─── Recent Complaints ──────────────────────────
                _buildListSection(
                  'Recent Complaints',
                  _complaints,
                      (c) => ListTile(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: DetailColors.warning.withOpacity(0.12),
                      child: const Icon(Icons.report, size: 18, color: DetailColors.warning),
                    ),
                    title: Text(c['title'] ?? '',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text(AppHelpers.timeAgo(c['created_at']),
                        style: const TextStyle(fontSize: 12, color: DetailColors.textSecondary)),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppHelpers.getStatusBgColor(c['status'] ?? 'pending'),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        capitalize(c['status']),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppHelpers.getStatusColor(c['status'] ?? 'pending'),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── UI Helpers ──────────────────────────────────────────────────

  Widget _buildInfoSection(String title, List<Widget> children) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.95, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: DetailColors.cardGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: DetailColors.textHint.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700, color: DetailColors.textPrimary)),
                const SizedBox(height: 12),
                ...children,
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: DetailColors.textSecondary),
          const SizedBox(width: 10),
          Text('$label: ',
              style: const TextStyle(fontSize: 13, color: DetailColors.textSecondary)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: DetailColors.textPrimary)),
          ),
        ],
      ),
    );
  }

  Widget _buildListSection(
      String title, List<dynamic> items, Widget Function(Map<String, dynamic>) builder) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.95, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: DetailColors.cardGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: DetailColors.textHint.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700, color: DetailColors.textPrimary)),
                const SizedBox(height: 8),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(
                        child: Text('No data', style: TextStyle(color: DetailColors.textHint))),
                  )
                else
                  ...items.map((item) => builder(item as Map<String, dynamic>)),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── Action menu (unchanged) ────────────────────────────────────
  Future<void> _handleAction(String action) async {
    final id = _resident['id'] ?? _resident['resident_id'];
    try {
      dynamic response;
      if (action == 'remove') {
        // DELETE request for removing resident
        // response = await ApiClient.delete('committee/residents/$id/$action');
      } else {
        response = await ApiClient.put('committee/residents/$id/$action', body: {});
      }
      if (response['success'] == true) {
        AppHelpers.showSuccess('Resident ${action}ed successfully');
        _loadDetails();
      } else {
        AppHelpers.showError(response['message'] ?? 'Action failed');
      }
    } catch (e) {
      AppHelpers.showError('Failed to perform action');
    }
  }
}






