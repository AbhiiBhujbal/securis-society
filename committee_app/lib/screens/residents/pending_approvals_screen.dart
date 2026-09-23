import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

// ─── Local colour palette ──────────────────────────────────────
class PendingColors {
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

class PendingApprovalsScreen extends StatefulWidget {
  const PendingApprovalsScreen({super.key});

  @override
  State<PendingApprovalsScreen> createState() => _PendingApprovalsScreenState();
}

class _PendingApprovalsScreenState extends State<PendingApprovalsScreen> {
  bool _isLoading = true;
  List<dynamic> _pendingResidents = [];
  final Set<String> _processingIds = {};

  // ─── Fade‑in ──────────────────────────────────────────────────
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadPending();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  // ─── Data loading (unchanged) ──────────────────────────────────
  Future<void> _loadPending() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/pending-approvals',
          params: {'status': 'pending'});
      setState(() {
        _pendingResidents = response['data'] ?? [];
      });
    } catch (e) {
      AppHelpers.showError('Failed to load pending residents');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleApproval(String id, String action) async {
    setState(() => _processingIds.add(id));

    try {
      final response = await ApiClient.put(
        'resident/status/$id',
        body: {
          "status": action == "approve" ? "approved" : "rejected",
        },
      );

      if (response['success'] == true) {
        AppHelpers.showSuccess(
          'Resident ${action == 'approve' ? 'approved' : 'rejected'}',
        );

        setState(() {
          _pendingResidents.removeWhere(
                (r) => (r['id'] ?? r['resident_id']).toString() == id,
          );
        });
      } else {
        AppHelpers.showError(response['message'] ?? 'Action failed');
      }
    } catch (e) {
      AppHelpers.showError('Failed to $action resident');
    } finally {
      setState(() => _processingIds.remove(id));
    }
  }

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PendingColors.background,
      appBar: AppBar(
        title: const Text('Pending Approvals'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: PendingColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _pendingResidents.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline,
                size: 64, color: PendingColors.success.withOpacity(0.5)),
            const SizedBox(height: 16),
            const Text(
              'No pending approvals',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: PendingColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'All residents have been reviewed',
              style: TextStyle(
                  fontSize: 13, color: PendingColors.textHint),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadPending,
        color: PendingColors.primary,
        child: AnimatedOpacity(
          opacity: _visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _pendingResidents.length,
            itemBuilder: (_, i) =>
                _buildPendingTile(_pendingResidents[i], i),
          ),
        ),
      ),
    );
  }

  // ─── Pending tile (glass‑morphic + spring scale) ──────────────
  Widget _buildPendingTile(Map<String, dynamic> resident, int index) {
    final id = (resident['id'] ?? resident['resident_id']).toString();
    final isProcessing = _processingIds.contains(id);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: PendingColors.cardGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: PendingColors.textHint.withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: PendingColors.warning.withOpacity(0.15),
                      child: Text(
                        (resident['name'] ?? 'R')[0].toUpperCase(),
                        style: const TextStyle(
                          color: PendingColors.warning,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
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
                              fontWeight: FontWeight.w700,
                              color: PendingColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${resident['tower_name'] ?? ''} - ${resident['flat_number'] ?? ''}',
                            style: const TextStyle(
                                fontSize: 12, color: PendingColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      AppHelpers.timeAgo(resident['created_at']),
                      style: const TextStyle(
                          fontSize: 11, color: PendingColors.textHint),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildInfoChip(Icons.phone, resident['phone'] ?? ''),
                    const SizedBox(width: 8),
                    _buildInfoChip(
                        Icons.person, resident['ownership_type'] ?? 'Owner'),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isProcessing
                            ? null
                            : () => _showRejectDialog(id, resident['name'] ?? ''),
                        icon: isProcessing
                            ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.close, size: 18),
                        label: const Text('Reject'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: PendingColors.error,
                          side: const BorderSide(color: PendingColors.error),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed:
                        isProcessing ? null : () => _handleApproval(id, 'approve'),
                        icon: isProcessing
                            ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.check, size: 18),
                        label: const Text('Approve'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PendingColors.success,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: PendingColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: PendingColors.textSecondary),
          const SizedBox(width: 4),
          Text(text,
              style: const TextStyle(
                  fontSize: 12, color: PendingColors.textSecondary)),
        ],
      ),
    );
  }

  void _showRejectDialog(String id, String name) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Reject Resident'),
        content: Text('Are you sure you want to reject $name?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: PendingColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              _handleApproval(id, 'reject');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: PendingColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }
}












