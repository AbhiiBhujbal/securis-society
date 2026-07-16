import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class VisitorDetailScreen extends StatefulWidget {
  const VisitorDetailScreen({super.key});

  @override
  State<VisitorDetailScreen> createState() => _VisitorDetailScreenState();
}

class _VisitorDetailScreenState extends State<VisitorDetailScreen> {
  late Map<String, dynamic> _visitor;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _visitor = Map<String, dynamic>.from(Get.arguments ?? {});
  }

  String get _name => _visitor['visitor_name'] ?? _visitor['name'] ?? 'Unknown';
  String get _phone => _visitor['phone'] ?? '';
  String get _purpose => _visitor['purpose'] ?? '';
  String get _flat => _visitor['flat_number'] ?? '';
  String get _tower => _visitor['tower_name'] ?? '';
  String get _status => _visitor['status'] ?? '';
  String get _checkIn => _visitor['check_in_at'] ?? ''; //..time
  String get _checkOut => _visitor['check_out_at'] ?? ''; //..time
  String get _pin => _visitor['pin'] ?? '';
  String get _vehicle => _visitor['vehicle_number'] ?? '';
  String get _photo => _visitor['photo_url'] ?? '';

  Future<void> _performAction(String action) async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.post('guard/$action', body: {
        'visitor_id': _visitor['id'],
      });
      if (response['success'] == true) {
        AppHelpers.showSuccess('${action.replaceAll('-', ' ').capitalize} successful');
        setState(() {
          if (action == 'check-in') _visitor['status'] = 'checked_in';
          if (action == 'check-out') _visitor['status'] = 'checked_out';
          if (action == 'reject-visitor') _visitor['status'] = 'rejected';
        });
      } else {
        AppHelpers.showError(response['message'] ?? 'Action failed');
      }
    } catch (e) {
      AppHelpers.showError('Action failed');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // Header
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: AppColors.headerGradient),
                child: SafeArea(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 32),
                        _photo.isNotEmpty
                            ? CircleAvatar(
                                radius: 40,
                                backgroundImage: NetworkImage(_photo),
                              )
                            : CircleAvatar(
                                radius: 40,
                                backgroundColor: AppColors.accent.withOpacity(0.2),
                                child: Text(
                                  _name.isNotEmpty ? _name[0].toUpperCase() : '?',
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ),
                        const SizedBox(height: 12),
                        Text(
                          _name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppHelpers.getStatusColor(_status).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _status.replaceAll('_', ' ').toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppHelpers.getStatusColor(_status),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // PIN / QR section
                  if (_pin.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.accent.withOpacity(0.3)),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Visitor PIN',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _pin,
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accent,
                              letterSpacing: 8,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Details card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Visitor Details',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _infoRow(Icons.phone, 'Phone', _phone),
                        _infoRow(Icons.category, 'Purpose', _purpose),
                        _infoRow(Icons.apartment, 'Flat', '$_tower - $_flat'),
                        if (_vehicle.isNotEmpty)
                          _infoRow(Icons.directions_car, 'Vehicle', _vehicle),
                        if (_checkIn.isNotEmpty)
                          _infoRow(Icons.login, 'Check In', AppHelpers.formatDateTime(_checkIn)),
                        if (_checkOut.isNotEmpty)
                          _infoRow(Icons.logout, 'Check Out', AppHelpers.formatDateTime(_checkOut)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Action buttons
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  else ...[
                    if (_status == 'expected' || _status == 'approved')
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () => _performAction('check-in'),
                          icon: const Icon(Icons.login),
                          label: const Text('Check In', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    if (_status == 'checked_in')
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () => _performAction('check-out'),
                          icon: const Icon(Icons.logout),
                          label: const Text('Check Out', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.info,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (_phone.isNotEmpty)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                // Call resident - would use url_launcher
                              },
                              icon: const Icon(Icons.call, size: 18),
                              label: const Text('Call Resident'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.accent,
                                side: const BorderSide(color: AppColors.accent),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        if (_status == 'expected' || _status == 'approved') ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _performAction('reject-visitor'),
                              icon: const Icon(Icons.close, size: 18),
                              label: const Text('Reject'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: const BorderSide(color: AppColors.error),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textHint),
          const SizedBox(width: 12),
          SizedBox(
            width: 70,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
