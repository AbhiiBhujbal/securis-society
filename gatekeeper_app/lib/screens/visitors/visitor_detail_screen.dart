import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';

// ========== Consistent color palette (sunset theme) ==========
class NewColors {
  static const Color primary = Color(0xFF2C3E7A);
  static const Color primaryDark = Color(0xFF1A235A);
  static const Color accent = Color(0xFFFF6B35);
  static const Color accent2 = Color(0xFF38B2AC);
  static const Color background = Color(0xFFF9FAFB);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1A202C);
  static const Color textSecondary = Color(0xFF4A5568);
  static const Color textHint = Color(0xFFA0AEC0);
  static const Color divider = Color(0xFFE2E8F0);
  static const Color error = Color(0xFFE53E3E);
  static const Color success = Color(0xFF38A169);
  static const Color info = Color(0xFF3182CE);
  static const Color warning = Color(0xFFD69E2E);
  static const Color shadow = Color(0x1A000000);
}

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
  String get _checkIn => _visitor['check_in_at'] ?? '';
  String get _checkOut => _visitor['check_out_at'] ?? '';
  String get _pin => _visitor['pin'] ?? '';
  String get _vehicle => _visitor['vehicle_number'] ?? '';
  String get _photo => _visitor['photo_url'] ?? '';

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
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
      backgroundColor: NewColors.background,
      body: CustomScrollView(
        slivers: [
          // ---------- GRADIENT SLIVER APP BAR ----------
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [NewColors.primary, NewColors.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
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
                          backgroundColor: NewColors.accent.withOpacity(0.2),
                          child: Text(
                            _name.isNotEmpty ? _name[0].toUpperCase() : '?',
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: NewColors.accent,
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
                            color: _getStatusColor(_status).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _status.replaceAll('_', ' ').toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _getStatusColor(_status),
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

          // ---------- CONTENT ----------
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // PIN / QR section (glass)
                  if (_pin.isNotEmpty) _buildPinCard(),
                  const SizedBox(height: 20),

                  // Details card (glass)
                  _buildDetailsCard(),
                  const SizedBox(height: 28),

                  // Action buttons
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator(color: NewColors.accent))
                  else
                    _buildActionButtons(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- HELPER: STATUS COLOR ----------
  Color _getStatusColor(String status) {
    switch (status) {
      case 'approved':
        return NewColors.success;
      case 'checked_in':
        return NewColors.success;
      case 'checked_out':
        return NewColors.textHint;
      case 'rejected':
        return NewColors.error;
      default:
        return NewColors.warning;
    }
  }

  // ---------- PIN CARD (glass) ----------
  Widget _buildPinCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: NewColors.accent.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Visitor PIN',
            style: TextStyle(fontSize: 12, color: NewColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            _pin,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: NewColors.accent,
              letterSpacing: 8,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- DETAILS CARD (glass) ----------
  Widget _buildDetailsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Visitor Details',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: NewColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          _infoRow(Icons.phone, 'Phone', _phone),
          _infoRow(Icons.category, 'Purpose', _purpose),
          _infoRow(Icons.apartment, 'Flat', '$_tower - $_flat'),
          if (_vehicle.isNotEmpty) _infoRow(Icons.directions_car, 'Vehicle', _vehicle),
          if (_checkIn.isNotEmpty) _infoRow(Icons.login, 'Check In', AppHelpers.formatDateTime(_checkIn)),
          if (_checkOut.isNotEmpty) _infoRow(Icons.logout, 'Check Out', AppHelpers.formatDateTime(_checkOut)),
        ],
      ),
    );
  }

  // ---------- INFO ROW (refined) ----------
  Widget _infoRow(IconData icon, String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: NewColors.accent),
          const SizedBox(width: 12),
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: NewColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: NewColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- ACTION BUTTONS ----------
  Widget _buildActionButtons() {
    final isExpected = _status == 'expected' || _status == 'approved';
    final isCheckedIn = _status == 'checked_in';

    return Column(
      children: [
        if (isExpected)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => _performAction('check-in'),
              icon: const Icon(Icons.login),
              label: const Text(
                'Check In',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: NewColors.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        if (isCheckedIn)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => _performAction('check-out'),
              icon: const Icon(Icons.logout),
              label: const Text(
                'Check Out',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: NewColors.info,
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
                    // Placeholder – you can implement phone call here
                  },
                  icon: const Icon(Icons.call, size: 18),
                  label: const Text('Call Resident'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: NewColors.accent,
                    side: const BorderSide(color: NewColors.accent),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            if (isExpected) ...[
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _performAction('reject-visitor'),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: NewColors.error,
                    side: const BorderSide(color: NewColors.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}











