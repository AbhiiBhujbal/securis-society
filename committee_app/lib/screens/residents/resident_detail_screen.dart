import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

// ─── SAFE CAPITALIZE HELPER ──────────────────────────────
String capitalize(String? str) {
  if (str == null || str.isEmpty) return '';
  return str[0].toUpperCase() + str.substring(1);
}
// ───────────────────────────────────────────────────────────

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

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) _resident = args;
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => _isLoading = true);

    try {
      final id = _resident['id'] ?? _resident['resident_id'];
      final residentResponse =
      await ApiClient.get('committee/residents/$id');

      print("Resident Response:");
      print(residentResponse);

      final familyResponse =
      await ApiClient.get('committee/residents/$id/family');

      print("Family Response:");
      print(familyResponse);

      final vehicleResponse =
      await ApiClient.get('committee/residents/$id/vehicles');

      print("Vehicle Response:");
      print(vehicleResponse);

      final billResponse =
      await ApiClient.get(
        'committee/residents/$id/bills',
        params: {'limit': '5'},
      );

      print("Bill Response:");
      print(billResponse);

      final complaintResponse =
      await ApiClient.get(
        'committee/residents/$id/complaints',
        params: {'limit': '5'},
      );

      print("Complaint Response:");
      print(complaintResponse);

      final results = [
        residentResponse,
        familyResponse,
        vehicleResponse,
        billResponse,
        complaintResponse,
      ];

      // final results = await Future.wait([
      //   ApiClient.get('committee/residents/$id'),
      //   ApiClient.get('committee/residents/$id/family'),
      //   ApiClient.get('committee/residents/$id/vehicles'),
      //   ApiClient.get(
      //     'committee/residents/$id/bills',
      //     params: {'limit': '5'},
      //   ),
      //   ApiClient.get(
      //     'committee/residents/$id/complaints',
      //     params: {'limit': '5'},
      //   ),
      // ]);

      /////v1/packages/expect

      // -----------------------------
      // Resident Details
      // -----------------------------
      dynamic residentData = results[0]['data'];

      Map<String, dynamic> resident = _resident;

      // If backend returns a LIST (current API)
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
      }

      // If backend returns a MAP (future/fixed API)
      else if (residentData is Map) {
        resident = Map<String, dynamic>.from(residentData);
      }

      print("Resident = $resident");
      print("Avatar = ${resident['avatar']}");

      setState(() {
        _resident = resident;

        _familyMembers =
        results[1]['data'] is List ? results[1]['data'] : [];
        print("Family Count: ${results[1]['data']?.length}");

        _vehicles =
        results[2]['data'] is List ? results[2]['data'] : [];
        print("Vehicle Count: ${results[2]['data']?.length}");

        _bills =
        results[3]['data'] is List ? results[3]['data'] : [];
        print("Bills Count: ${results[3]['data']?.length}");

        _complaints =
        results[4]['data'] is List ? results[4]['data'] : [];
        print("Complaints Count: ${results[4]['data']?.length}");
      });
    } catch (e) {
      print("Resident Detail Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _resident['status'] ?? 'pending';
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Resident Details'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: (val) => _handleAction(val),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'approve', child: Text('Approve')),
              const PopupMenuItem(value: 'reject', child: Text('Reject')),
              const PopupMenuItem(value: 'remove', child: Text('Remove')),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadDetails,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                ),
                child: Column(
                  children: [


                  // ─── PROFILE AVATAR
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      child: (_resident['avatar'] != null &&
                          _resident['avatar'].toString().isNotEmpty)
                          ? ClipOval(
                        child: Image.network(
                          _resident['avatar'],
                          width: 72,
                          height: 72,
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
                            print("Image Error : $error");
                            print("Image URL : ${_resident['avatar']}");

                            return Text(
                              (_resident['name'] ?? 'R')[0].toUpperCase(),
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            );
                          },
                        ),
                      )
                          : Text(
                        (_resident['name'] ?? 'R')[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    // CircleAvatar(
                    //   radius: 36,
                    //   backgroundColor: AppColors.primary.withOpacity(0.1),
                    //   backgroundImage: _resident['profile_image'] != null &&
                    //       _resident['profile_image'].toString().isNotEmpty
                    //       ? NetworkImage(_resident['profile_image'])
                    //       : null, // fallback to initials
                    //   child: (_resident['profile_image'] == null ||
                    //       _resident['profile_image'].toString().isEmpty)
                    //       ? Text(
                    //     (_resident['name'] ?? 'R')[0].toUpperCase(),
                    //     style: const TextStyle(
                    //       fontSize: 28,
                    //       fontWeight: FontWeight.w700,
                    //       color: AppColors.primary,
                    //     ),
                    //   )
                    //       : null,
                    // ),
                    // ──────────────────────────────────────────────────────────────
                    const SizedBox(height: 12),
                    Text(
                      _resident['name'] ?? 'Unknown',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_resident['tower_name'] ?? ''} - ${_resident['flat_number'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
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
              const SizedBox(height: 16),
              // ─── Contact information (email conditional –
              // ─── Contact information ───
              _buildInfoSection('Contact Information', [
                // 🟢 NEW: Resident ID
                _buildInfoRow(Icons.numbers, 'Resident ID', _resident['id']?.toString() ?? 'N/A'),

                _buildInfoRow(Icons.phone, 'Phone', _resident['phone'] ?? 'N/A'),

                // Email row –
                if (_resident['email'] != null && _resident['email'].isNotEmpty)
                  _buildInfoRow(Icons.email, 'Email', _resident['email']!),

                _buildInfoRow(Icons.calendar_today, 'Move-in Date',
                    AppHelpers.formatDate(_resident['move_in_date'])),
                _buildInfoRow(Icons.badge, 'Ownership',
                    _resident['ownership_type'] ?? 'Owner'),
              ]),
              // ──────────────────────────────────────────────────
              const SizedBox(height: 16),
              // Family members
              _buildListSection(
                'Family Members',
                _familyMembers,
                    (m) => ListTile(
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.info.withOpacity(0.12),
                    child: const Icon(Icons.person, size: 18, color: AppColors.info),
                  ),
                  title: Text(m['name'] ?? '',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text(m['relation'] ?? '',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ),
              ),
              const SizedBox(height: 16),
              // Vehicles
              _buildListSection(
                'Vehicles',
                _vehicles,
                    (v) => ListTile(
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.secondary.withOpacity(0.12),
                    child: const Icon(Icons.directions_car, size: 18, color: AppColors.secondary),
                  ),
                  title: Text(v['vehicle_number'] ?? '',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text('${v['vehicle_type'] ?? ''} - ${v['make'] ?? ''}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ),
              ),
              const SizedBox(height: 16),
              // Recent bills
              _buildListSection(
                'Recent Bills',
                _bills,
                    (b) => ListTile(
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.success.withOpacity(0.12),
                    child: const Icon(Icons.receipt, size: 18, color: AppColors.success),
                  ),
                  title: Text(b['title'] ?? 'Bill',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text(AppHelpers.formatDate(b['due_date']),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  trailing: Text(
                    AppHelpers.formatCurrency(b['amount']),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppHelpers.getStatusColor(b['status'] ?? 'pending'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Recent complaints
              _buildListSection(
                'Recent Complaints',
                _complaints,
                    (c) => ListTile(
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.warning.withOpacity(0.12),
                    child: const Icon(Icons.report, size: 18, color: AppColors.warning),
                  ),
                  title: Text(c['title'] ?? '',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text(AppHelpers.timeAgo(c['created_at']),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
    );
  }

  Widget _buildInfoSection(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Text('$label: ',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }

  Widget _buildListSection(
      String title, List<dynamic> items, Widget Function(Map<String, dynamic>) builder) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(
                  child: Text('No data', style: TextStyle(color: AppColors.textHint))),
            )
          else
            ...items.map((item) => builder(item as Map<String, dynamic>)),
        ],
      ),
    );
  }
  Future<void> _handleAction(String action) async {
    final id = _resident['id'] ?? _resident['resident_id'];

    try {
      dynamic response;

      switch (action) {
        case 'approve':
          response = await ApiClient.put(
            'resident/status/$id',
            body: {
              "status": "approved",
            },
          );
          break;

        case 'reject':
          response = await ApiClient.put(
            'resident/status/$id',
            body: {
              "status": "rejected",
            },
          );
          break;

        case 'remove':
          response = await ApiClient.put(
            'resident/status/$id',
            body: {
              "status": "removed",
            },
          );
          break;

        default:
          return;
      }

      if (response['success'] == true) {
        AppHelpers.showSuccess(response['message'] ?? 'Success');
        _loadDetails();
      } else {
        AppHelpers.showError(response['message'] ?? 'Action failed');
      }
    } catch (e) {
      AppHelpers.showError(e.toString());
    }
  }

  // Future<void> _handleAction(String action) async {
  //   final id = _resident['id'] ?? _resident['resident_id'];
  //   try {
  //     final response =
  //     await ApiClient.put('committee/residents/$id/$action', body: {});
  //     if (response['success'] == true) {
  //       AppHelpers.showSuccess('Resident ${action}ed successfully');
  //       _loadDetails();
  //     } else {
  //       AppHelpers.showError(response['message'] ?? 'Action failed');
  //     }
  //   } catch (e) {
  //     AppHelpers.showError('Failed to perform action');
  //   }
  // }
}