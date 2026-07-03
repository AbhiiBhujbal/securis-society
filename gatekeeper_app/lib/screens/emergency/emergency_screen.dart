import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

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
    _EmergencyContact('Security Office', '', Icons.security, AppColors.primary),
  ];

  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }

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
            Icon(Icons.warning_amber, color: AppColors.error),
            SizedBox(width: 8),
            Text('Broadcast Alert'),
          ],
        ),
        content: const Text(
          'This will send an emergency alert to ALL residents in the society. Are you sure?',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Send Alert', style: TextStyle(color: Colors.white)),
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Emergency', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // SOS Button
            GestureDetector(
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
                      color: AppColors.error.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    if (_isBroadcasting)
                      const CircularProgressIndicator(color: Colors.white)
                    else
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.emergency, size: 44, color: Colors.white),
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
                      style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Emergency Contacts
            const Text(
              'Emergency Contacts',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),

            ...List.generate(_contacts.length, (i) {
              final c = _contacts[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: c.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(c.icon, color: c.color, size: 22),
                  ),
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: c.number.isNotEmpty
                      ? Text(c.number, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))
                      : null,
                  trailing: IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.call, color: AppColors.success, size: 20),
                    ),
                    onPressed: () => _makeCall(c.number),
                  ),
                ),
              );
            }),
            const SizedBox(height: 28),

            // Recent alerts
            const Text(
              'Recent Alerts',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),

            if (_isLoading)
              const Center(child: CircularProgressIndicator(color: AppColors.accent))
            else if (_recentAlerts.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_outline, size: 40, color: AppColors.success),
                      const SizedBox(height: 8),
                      Text('No recent alerts', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
              )
            else
              ...List.generate(_recentAlerts.length, (i) {
                final alert = Map<String, dynamic>.from(_recentAlerts[i]);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.error.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.warning_amber, size: 18, color: AppColors.error),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              alert['message'] ?? 'Emergency Alert',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              alert['triggered_by'] ?? '',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AppHelpers.timeAgo(alert['created_at'] ?? ''),
                        style: const TextStyle(fontSize: 11, color: AppColors.textHint),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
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
