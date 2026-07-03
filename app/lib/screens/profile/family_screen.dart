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

    final response = await ApiClient.get('profile/family');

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
    final relationCtrl =
        TextEditingController(text: member?['relation'] ?? '');
    final phoneCtrl = TextEditingController(text: member?['phone'] ?? '');
    final ageCtrl =
        TextEditingController(text: member?['age']?.toString() ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    Get.dialog(
      StatefulBuilder(builder: (context, setDialogState) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                    label: 'Name',
                    hint: 'Full name',
                    controller: nameCtrl,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    label: 'Relation',
                    hint: 'e.g. Spouse, Child, Parent',
                    controller: relationCtrl,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    label: 'Phone',
                    hint: '10-digit phone number',
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    label: 'Age',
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
              text: member == null ? 'Add' : 'Save',
              width: 100,
              height: 40,
              isLoading: isSaving,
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
                  response = await ApiClient.post('profile/family', body: body);
                } else {
                  response = await ApiClient.put(
                      'profile/family/${member['id']}',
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
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Member'),
        content:
            const Text('Are you sure you want to remove this family member?'),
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
      final response = await ApiClient.delete('profile/family/$id');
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
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Family Members'),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showMemberDialog(),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: isLoading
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
    );
  }

  Widget _buildMemberCard(Map<String, dynamic> member) {
    final name = member['name'] ?? '';
    final relation = member['relation'] ?? '';
    final phone = member['phone'] ?? '';
    final age = member['age'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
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
                              style:
                                  TextStyle(color: AppColors.textSecondary)),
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
