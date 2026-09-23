
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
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

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  bool _isBroadcasting = false;
  bool _isLoading = true;
  List<dynamic> _recentAlerts = [];

  final List<_EmergencyContact> _contacts = [
    _EmergencyContact('Police', '100', Icons.local_police, const Color(0xFF1565C0)),
    _EmergencyContact('Fire', '101', Icons.local_fire_department, const Color(0xFFD84315)),
    _EmergencyContact('Ambulance', '102', Icons.local_hospital, const Color(0xFF2E7D32)),
    _EmergencyContact('Women Helpline', '1091', Icons.support_agent, const Color(0xFF6A1B9A)),
    _EmergencyContact('Security Office', '', Icons.security, NewColors.primary),
  ];

  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
  Future<void> _loadAlerts() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('guard/recent-alerts');
      if (response['success'] == true) {
        setState(() => _recentAlerts = response['data'] ?? []);
      }
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  Future<void> _makeCall(String number) async {
    if (number.isEmpty) {
      AppHelpers.showInfo('Contact number not available');
      return;
    }
    final uri = Uri.parse('tel:$number');
    try {
      await launchUrl(uri);
    } catch (e) {
      AppHelpers.showError('Could not make call');
    }
  }

  Future<void> _broadcastAlert() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: NewColors.error),
            SizedBox(width: 8),
            Text('Broadcast Alert'),
          ],
        ),
        content: const Text(
          'This will send an emergency alert to ALL residents in the society. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: NewColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Send Alert'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isBroadcasting = true);
    try {
      final response = await ApiClient.post('guard/broadcast-alert', body: {
        'type': 'emergency',
        'message': 'Emergency alert from gate security',
      });
      if (response['success'] == true) {
        AppHelpers.showSuccess('Emergency alert sent to all residents');
        _loadAlerts();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to send alert');
      }
    } catch (e) {
      AppHelpers.showError('Failed to broadcast alert');
    } finally {
      setState(() => _isBroadcasting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // SOS Button (modern with pulse animation)
            _buildSOSButton(),

            const SizedBox(height: 28),

            // Emergency Contacts
            _buildSectionTitle('Emergency Contacts'),
            const SizedBox(height: 12),
            ..._contacts.map((c) => _buildContactTile(c)).toList(),

            const SizedBox(height: 28),

            // Recent alerts
            _buildSectionTitle('Recent Alerts'),
            const SizedBox(height: 12),
            _buildRecentAlertsSection(),
          ],
        ),
      ),
    );
  }

  // ---------- APP BAR (gradient) ----------
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [NewColors.primary, NewColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      title: const Text(
        'Emergency',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
    );
  }

  // ---------- SECTION TITLE ----------
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: NewColors.textPrimary,
      ),
    );
  }

  // ---------- SOS BUTTON (with animated pulse indicator) ----------
  Widget _buildSOSButton() {
    return GestureDetector(
      onTap: _broadcastAlert,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFF4757), Color(0xFFCC2936)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: NewColors.error.withOpacity(0.4),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            if (_isBroadcasting)
              const CircularProgressIndicator(color: Colors.white)
            else
              Stack(
                alignment: Alignment.center,
                children: [
                  // Outer ring pulse (optional animation not implemented for simplicity)
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Container(
                      width: 70,
                      height: 70,
                      margin: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.emergency,
                        size: 44,
                        color: Color(0xFFFF4757),
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            const Text(
              'SOS',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap to broadcast emergency alert',
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- CONTACT TILE (glass‑morphism) ----------
  Widget _buildContactTile(_EmergencyContact c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: c.color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(c.icon, color: c.color, size: 22),
        ),
        title: Text(
          c.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: NewColors.textPrimary,
          ),
        ),
        subtitle: c.number.isNotEmpty
            ? Text(
          c.number,
          style: const TextStyle(fontSize: 12, color: NewColors.textSecondary),
        )
            : null,
        trailing: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: NewColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.call, color: NewColors.success, size: 20),
          ),
          onPressed: () => _makeCall(c.number),
        ),
      ),
    );
  }

  // ---------- RECENT ALERTS SECTION ----------
  Widget _buildRecentAlertsSection() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: NewColors.accent));
    }

    if (_recentAlerts.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: NewColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: NewColors.shadow,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.check_circle_outline, size: 40, color: NewColors.success),
              const SizedBox(height: 8),
              Text(
                'No recent alerts',
                style: TextStyle(color: NewColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _recentAlerts.map((alert) {
        final data = Map<String, dynamic>.from(alert);
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: NewColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: NewColors.error.withOpacity(0.15)),
            boxShadow: [
              BoxShadow(
                color: NewColors.shadow,
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: NewColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.warning_amber, size: 18, color: NewColors.error),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['message'] ?? 'Emergency Alert',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: NewColors.textPrimary,
                      ),
                    ),
                    Text(
                      data['triggered_by'] ?? '',
                      style: const TextStyle(fontSize: 11, color: NewColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Text(
                AppHelpers.timeAgo(data['created_at'] ?? ''),
                style: const TextStyle(fontSize: 11, color: NewColors.textHint),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _EmergencyContact {
  final String name;
  final String number;
  final IconData icon;
  final Color color;
  const _EmergencyContact(this.name, this.number, this.icon, this.color);
}










