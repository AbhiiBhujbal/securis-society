import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../api/api_client.dart';
import '../../utils/constants.dart';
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
  static const Color shadow = Color(0x1A000000);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _profile = {};
  Map<String, dynamic> _shiftSummary = {};

  final _storage = GetStorage();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient.get('guard/profile'),
        ApiClient.get('guard/shift-summary'),
      ]);

      if (results[0]['success'] == true) {
        setState(() => _profile = results[0]['data'] ?? {});
      }
      if (results[1]['success'] == true) {
        setState(() => _shiftSummary = results[1]['data'] ?? {});
      }
    } catch (e) {
      // Use local storage fallback
      setState(() {
        _profile = {
          'name': _storage.read(AppConstants.keyUserName) ?? 'Guard',
          'phone': _storage.read(AppConstants.keyUserPhone) ?? '',
          'society_name': _storage.read(AppConstants.keySocietyName) ?? '',
        };
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile['name'] ?? _storage.read(AppConstants.keyUserName) ?? 'Guard';
    final phone = _profile['phone'] ?? _storage.read(AppConstants.keyUserPhone) ?? '';
    final society = _profile['society_name'] ?? _storage.read(AppConstants.keySocietyName) ?? '';
    final guardId = _profile['guard_id'] ?? '';
    final joinedDate = _profile['joined_date'] ?? '';
    final assignedGate = _profile['assigned_gate'] ?? '';

    return Scaffold(
      backgroundColor: NewColors.background,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: NewColors.accent))
          : CustomScrollView(
        slivers: [
          // ---------- GRADIENT HEADER (SliverAppBar) ----------
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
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
                        CircleAvatar(
                          radius: 44,
                          backgroundColor: NewColors.accent.withOpacity(0.2),
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'G',
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                              color: NewColors.accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: NewColors.accent.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Security Guard',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: NewColors.accent,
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
                  // Personal info (glass card)
                  _sectionCard(
                    'Personal Information',
                    [
                      _infoRow(Icons.phone, 'Phone', phone),
                      if (guardId.isNotEmpty) _infoRow(Icons.badge, 'Guard ID', guardId),
                      if (joinedDate.isNotEmpty) _infoRow(Icons.calendar_today, 'Joined', AppHelpers.formatDate(joinedDate)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Society assignment (glass card)
                  _sectionCard(
                    'Current Assignment',
                    [
                      _infoRow(Icons.apartment, 'Society', society),
                      if (assignedGate.isNotEmpty) _infoRow(Icons.door_front_door, 'Gate', assignedGate),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Shift summary (glass card)
                  _sectionCard(
                    'Shift Summary',
                    [
                      _infoRow(Icons.schedule, 'Total Shifts', '${_shiftSummary['total_shifts'] ?? 0}'),
                      _infoRow(Icons.check_circle, 'Completed', '${_shiftSummary['completed_shifts'] ?? 0}'),
                      _infoRow(Icons.timer, 'Hours This Month', '${_shiftSummary['hours_this_month'] ?? 0}h'),
                      if (_shiftSummary['next_shift'] != null)
                        _infoRow(Icons.upcoming, 'Next Shift', _shiftSummary['next_shift'] ?? ''),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // Logout (modern outline)
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Get.dialog(
                          AlertDialog(
                            title: const Text('Logout'),
                            content: const Text('Are you sure you want to logout?'),
                            actions: [
                              TextButton(
                                onPressed: () => Get.back(),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () {
                                  GetStorage().erase();
                                  Get.offAllNamed('/login');
                                },
                                child: Text('Logout', style: TextStyle(color: NewColors.error)),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: Icon(Icons.logout, color: NewColors.error),
                      label: Text('Logout', style: TextStyle(color: NewColors.error, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: NewColors.error, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      'SecurIS Gatekeeper v${AppConstants.appVersion}',
                      style: const TextStyle(fontSize: 12, color: NewColors.textHint),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- GLASS‑MORPHISM SECTION CARD ----------
  Widget _sectionCard(String title, List<Widget> children) {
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
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: NewColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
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
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: NewColors.textSecondary,
              ),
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
}

















