import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  bool isLoading = true;
  List<Map<String, dynamic>> members = [];

  @override
  void initState() {
    super.initState();
    _fetchMembers();
  }

  Future<void> _fetchMembers() async {
    setState(() => isLoading = true);

    final response = await ApiClient.get('resident/family');

    if (response['success'] == true) {
      final data = response['data'];
      if (data is List) {
        members = data.map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } else {
      AppHelpers.showError(
          response['message'] ?? 'Failed to load family members');
    }

    setState(() => isLoading = false);
  }

  void _showMemberDialog({Map<String, dynamic>? member}) {
    final nameCtrl = TextEditingController(text: member?['name'] ?? '');
    final relationCtrl = TextEditingController(text: member?['relation'] ?? '');
    final phoneCtrl = TextEditingController(text: member?['phone'] ?? '');
    final ageCtrl = TextEditingController(text: member?['age']?.toString() ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    Get.dialog(
      StatefulBuilder(builder: (context, setDialogState) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            member == null ? 'Add Family Member' : 'Edit Family Member',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomTextField(
                    label: '👤 Name',
                    hint: 'Full name',
                    controller: nameCtrl,
                    validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    label: '🔗 Relation',
                    hint: 'e.g. Spouse, Child, Parent',
                    controller: relationCtrl,
                    validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    label: '📞 Phone',
                    hint: '10-digit phone number',
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    label: '🎂 Age',
                    hint: 'Age',
                    controller: ageCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
            CustomButton(
              text: member == null ? '✅ Add' : '✅ Save',
              width: 100,
              height: 50,
              isLoading: isSaving,
              color: const Color(0xFFFF8F00),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;

                setDialogState(() => isSaving = true);

                final body = {
                  'name': nameCtrl.text.trim(),
                  'relation': relationCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'age': ageCtrl.text.trim().isNotEmpty
                      ? int.tryParse(ageCtrl.text.trim())
                      : null,
                };

                Map<String, dynamic> response;
                if (member == null) {
                  response = await ApiClient.post('resident/family', body: body);
                } else {
                  response = await ApiClient.put(
                      'resident/family/${member['id']}',
                      body: body);
                }

                setDialogState(() => isSaving = false);

                if (response['success'] == true) {
                  Get.back();
                  AppHelpers.showSuccess(member == null
                      ? 'Member added successfully'
                      : 'Member updated successfully');
                  _fetchMembers();
                } else {
                  AppHelpers.showError(
                      response['message'] ?? 'Operation failed');
                }
              },
            ),
          ],
        );
      }),
    );
  }

  Future<void> _deleteMember(int id) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Member'),
        content: const Text('Are you sure you want to remove this family member?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final response = await ApiClient.delete('resident/family/$id');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Member removed successfully');
        _fetchMembers();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to remove member');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ---- Curved Header ----
          ClipPath(
            clipper: _CurvedHeaderClipper(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A237E),
                    Color(0xFF0D47A1),
                    Color(0xFF1976D2),
                    Color(0xFF42A5F5),
                  ],
                  stops: [0.0, 0.3, 0.6, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 4),
                        const Text(
                          'Family Members',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '👨‍👩‍👧‍👦 Manage your family',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---- Main Content ----
          Expanded(
            child: isLoading
                ? const LoadingWidget(message: 'Loading family members...')
                : members.isEmpty
                ? EmptyStateWidget(
              icon: Icons.family_restroom,
              title: 'No Family Members',
              subtitle: 'Add your family members here',
              buttonText: 'Add Member',
              onButtonPressed: () => _showMemberDialog(),
            )
                : RefreshIndicator(
              onRefresh: () => _fetchMembers(),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: members.length,
                itemBuilder: (context, index) {
                  final member = members[index];
                  return _buildMemberCard(member);
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showMemberDialog(),
        backgroundColor: const Color(0xFFFF8F00),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // ---- Modern Member Card with left border ----
  Widget _buildMemberCard(Map<String, dynamic> member) {
    final name = member['name'] ?? '';
    final relation = member['relation'] ?? '';
    final phone = member['phone'] ?? '';
    final age = member['age'];

    // Determine a color based on relation (for the left border)
    Color borderColor = AppColors.primary;
    if (relation.toLowerCase().contains('spouse')) {
      borderColor = const Color(0xFF6A1B9A); // Purple
    } else if (relation.toLowerCase().contains('child')) {
      borderColor = const Color(0xFF2E7D32); // Green
    } else if (relation.toLowerCase().contains('parent')) {
      borderColor = const Color(0xFFE65100); // Orange
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: borderColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (relation.isNotEmpty) ...[
                        Text(
                          relation,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (age != null || phone.isNotEmpty)
                          const Text(' | ',
                              style: TextStyle(color: AppColors.textSecondary)),
                      ],
                      if (age != null)
                        Text(
                          'Age: $age',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.phone_outlined,
                            size: 12, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          phone,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert,
                  color: AppColors.textSecondary),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onSelected: (value) {
                if (value == 'edit') {
                  _showMemberDialog(member: member);
                } else if (value == 'delete') {
                  _deleteMember(member['id']);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 18, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 18, color: AppColors.error),
                      SizedBox(width: 8),
                      Text('Delete',
                          style: TextStyle(color: AppColors.error)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Curved Header Clipper ----
class _CurvedHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 30);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height + 10,
      size.width * 0.5,
      size.height - 15,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 20,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}















