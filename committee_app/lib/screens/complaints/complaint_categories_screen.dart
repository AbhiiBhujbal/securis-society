import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class ComplaintCategoriesScreen extends StatefulWidget {
  const ComplaintCategoriesScreen({super.key});

  @override
  State<ComplaintCategoriesScreen> createState() =>
      _ComplaintCategoriesScreenState();
}

class _ComplaintCategoriesScreenState extends State<ComplaintCategoriesScreen> {
  bool _isLoading = true;
  List<dynamic> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/complaint-categories');
      setState(() => _categories = response['data'] ?? []);
    } catch (e) {
      AppHelpers.showError('Failed to load categories');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showCategoryDialog({Map<String, dynamic>? category}) {
    final nameController =
        TextEditingController(text: category?['name'] ?? '');
    final slaController = TextEditingController(
        text: (category?['sla_hours'] ?? '').toString());
    final descController =
        TextEditingController(text: category?['description'] ?? '');
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      AlertDialog(
        title:
            Text(category == null ? 'Add Category' : 'Edit Category'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Category Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: slaController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'SLA (hours)',
                    border: OutlineInputBorder(),
                    hintText: 'e.g. 24, 48, 72',
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'SLA is required';
                    if (int.tryParse(v) == null) return 'Enter valid hours';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Get.back();
              await _saveCategory(
                id: category?['id'],
                name: nameController.text.trim(),
                slaHours: int.tryParse(slaController.text) ?? 24,
                description: descController.text.trim(),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child:
                Text('Save', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _saveCategory({
    dynamic id,
    required String name,
    required int slaHours,
    required String description,
  }) async {
    try {
      final body = {
        'name': name,
        'sla_hours': slaHours,
        'description': description,
      };
      final response = id != null
          ? await ApiClient.post(
              'committee/complaint-categories/$id', body: body)
          : await ApiClient.post(
              'committee/complaint-categories', body: body);
      if (response['success'] == true) {
        AppHelpers.showSuccess('Category saved');
        _loadCategories();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to save');
      }
    } catch (e) {
      AppHelpers.showError('Failed to save category');
    }
  }

  Future<void> _deleteCategory(dynamic id) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete Category'),
        content: const Text('Are you sure you want to delete this category?'),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child:
                const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final response =
          await ApiClient.delete('committee/complaint-categories/$id');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Category deleted');
        _loadCategories();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to delete');
      }
    } catch (e) {
      AppHelpers.showError('Failed to delete category');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Complaint Categories'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCategoryDialog(),
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _categories.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.category_outlined,
                          size: 56, color: AppColors.textHint),
                      SizedBox(height: 12),
                      Text('No categories yet',
                          style: TextStyle(color: AppColors.textSecondary)),
                      SizedBox(height: 4),
                      Text('Tap + to add a category',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textHint)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadCategories,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _categories.length,
                    itemBuilder: (_, i) =>
                        _buildCategoryTile(_categories[i]),
                  ),
                ),
    );
  }

  Widget _buildCategoryTile(Map<String, dynamic> category) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.info.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.category,
                color: AppColors.info, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category['name'] ?? '',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'SLA: ${category['sla_hours'] ?? 0} hours',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                if (category['description'] != null &&
                    category['description'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      category['description'],
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textHint),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'edit') {
                _showCategoryDialog(category: category);
              } else if (val == 'delete') {
                _deleteCategory(category['id']);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}
