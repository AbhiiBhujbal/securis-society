import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/chat_controller.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/loading_widget.dart';
class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() {
    return _CreateGroupScreenState();
  }
}
class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final controller = Get.find<ChatController>();
  final nameController = TextEditingController();
  final searchController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final RxList<Map<String, dynamic>> residents =
      <Map<String, dynamic>>[].obs;
  final RxList<int> selectedMemberIds = <int>[].obs;
  final RxBool isLoadingResidents = false.obs;

  @override
  void initState() {
    super.initState();
    _fetchResidents();
  }

  @override
  void dispose() {
    nameController.dispose();
    searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchResidents({String? search}) async {
    isLoadingResidents.value = true;

    final params = <String, String>{};

    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }

    print("========== FETCH RESIDENTS ==========");
    print("Search Text: $search");
    print("Request Params: $params");

    final response = await ApiClient.get(
      'resident/list',
      params: params,
    );

    print("API Response:");
    print(response);

    if (response['success'] == true) {
      final data = response['data'];

      print("Success: ${response['success']}");
      print("Data Type: ${data.runtimeType}");
      print("Residents Count: ${data is List ? data.length : 0}");

      if (data is List) {
        for (var resident in data) {
          print(resident);
        }

        residents.assignAll(
          data.map((e) => Map<String, dynamic>.from(e)).toList(),
        );

        print("Residents assigned: ${residents.length}");
      } else {
        print("Data is not a List.");
        residents.clear();
      }
    } else {
      print("API Failed.");
      print("Message: ${response['message']}");
      residents.clear();
    }

    print("=====================================");

    isLoadingResidents.value = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Create Group'),
      body: Form(
        key: formKey,
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.all(16),
              child: CustomTextField(
                label: 'Group Name',
                hint: 'Enter group name',
                controller: nameController,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Group name is required';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 8),
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Members',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: searchController,
                    onChanged: (val) {
                      print("Search Input: $val");
                      _fetchResidents(search: val);
                    },
                    decoration: InputDecoration(
                      hintText: 'Search residents...',
                      hintStyle: const TextStyle(color: AppColors.textHint),
                      prefixIcon: const Icon(Icons.search,
                          color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.background,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Obx(() => selectedMemberIds.isNotEmpty
                ? Container(
                    color: AppColors.surface,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.group,
                            size: 16, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Text(
                          '${selectedMemberIds.length} member(s) selected',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink()),
            Expanded(
              child: Obx(() {
                if (isLoadingResidents.value) {
                  return const LoadingWidget(message: 'Loading residents...');
                }

                if (residents.isEmpty) {
                  return const Center(
                    child: Text(
                      'No residents found',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: residents.length,
                  itemBuilder: (context, index) {
                    final resident = residents[index];
                    final userId = resident['user_id'] ?? resident['id'];
                    final name = resident['name'] ?? 'Unknown';
                    final flat =
                        resident['flat_number'] ?? resident['flat'] ?? '';
                    final tower =
                        resident['tower_name'] ?? resident['tower'] ?? '';
                    final isSelected = selectedMemberIds.contains(userId);

                    return CheckboxListTile(
                      value: isSelected,
                      onChanged: (val) {
                        if (val == true) {
                          selectedMemberIds.add(userId);
                        } else {
                          selectedMemberIds.remove(userId);
                        }
                      },
                      activeColor: AppColors.primary,
                      secondary: CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        child: Text(
                          name[0].toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        '$tower - $flat',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.all(16),
              child: Obx(() => CustomButton(
                    text: 'Create Group',
                    isLoading: controller.isCreating.value,
                    onPressed: _createGroup,
                  )),
            ),
          ],
        ),
      ),
    );
  }

  void _createGroup() async {
    if (!formKey.currentState!.validate()) return;

    if (selectedMemberIds.isEmpty) {
      Get.snackbar('Error', 'Select at least one member',
          backgroundColor: AppColors.error,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(12));
      return;
    }

    final success = await controller.createGroup(
      name: nameController.text.trim(),
      memberIds: selectedMemberIds.toList(),
    );

    if (success) Get.back();
  }
}
