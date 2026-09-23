import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

// ─── LOCAL COLOUR PALETTE ────────────────────────────────────────
class CategoryColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color info = Color(0xFF3B82F6);
  static const Color error = Color(0xFFEF4444);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
  );
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white, Color(0xFFF8F9FE)],
  );
}

class ComplaintCategoriesScreen extends StatefulWidget {
  const ComplaintCategoriesScreen({super.key});

  @override
  State<ComplaintCategoriesScreen> createState() =>
      _ComplaintCategoriesScreenState();
}

class _ComplaintCategoriesScreenState extends State<ComplaintCategoriesScreen> {
  bool _isLoading = true;
  List<dynamic> _categories = [];

  // ─── Fade‑in ────────────────────────────────────────────────────
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  // ─── Data loading (unchanged) ──────────────────────────────────
  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('complaints/categories');
      setState(() => _categories = response['data'] ?? []);
    } catch (e) {
      AppHelpers.showError('Failed to load categories');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ─── Dialog (unchanged) ────────────────────────────────────────
  void _showCategoryDialog({Map<String, dynamic>? category}) {
    final nameController =
    TextEditingController(text: category?['name'] ?? '');
    final slaController = TextEditingController(
        text: (category?['default_sla_hours'] ?? '').toString());
    final descController =
    TextEditingController(text: category?['description'] ?? '');
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(category == null ? 'Add Category' : 'Edit Category'),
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
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: CategoryColors.textSecondary)),
          ),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: CategoryColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ─── CRUD (unchanged) ──────────────────────────────────────────
  Future<void> _saveCategory({
    dynamic id,
    required String name,
    required int slaHours,
    required String description,
  }) async {
    try {
      final body = {
        'name': name,
        "default_sla_hours": slaHours,
        'description': description,
      };
      final response = id != null
          ? await ApiClient.post('complaints/categories/$id', body: body)
          : await ApiClient.post('complaints/categories', body: body);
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Category'),
        content: const Text('Are you sure you want to delete this category?'),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Cancel', style: TextStyle(color: CategoryColors.textSecondary))),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: CategoryColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final response = await ApiClient.delete('complaints/categories/$id');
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

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CategoryColors.background,
      appBar: AppBar(
        title: const Text('Complaint Categories'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: CategoryColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.8, end: 1.0),
        duration: const Duration(milliseconds: 500),
        curve: Curves.elasticOut,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: FloatingActionButton(
              onPressed: () => _showCategoryDialog(),
              backgroundColor: CategoryColors.accent,
              child: const Icon(Icons.add, color: Colors.white),
            ),
          );
        },
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _categories.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.category_outlined,
                size: 56, color: CategoryColors.textHint),
            const SizedBox(height: 12),
            Text('No categories yet',
                style: TextStyle(color: CategoryColors.textSecondary)),
            const SizedBox(height: 4),
            Text('Tap + to add a category',
                style: TextStyle(
                    fontSize: 12, color: CategoryColors.textHint)),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadCategories,
        color: CategoryColors.primary,
        child: AnimatedOpacity(
          opacity: _visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _categories.length,
            itemBuilder: (_, i) =>
                _buildCategoryTile(_categories[i], i),
          ),
        ),
      ),
    );
  }

  // ─── Category Tile (glass‑morphic with spring scale) ──────────
  Widget _buildCategoryTile(Map<String, dynamic> category, int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: CategoryColors.cardGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: CategoryColors.textHint.withOpacity(0.1),
                  blurRadius: 6,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CategoryColors.info.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.category,
                      color: CategoryColors.info, size: 22),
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
                          color: CategoryColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'SLA: ${category['default_sla_hours'] ?? 0} hours',
                        style: const TextStyle(
                            fontSize: 12, color: CategoryColors.textSecondary),
                      ),
                      if (category['description'] != null &&
                          category['description'].toString().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            category['description'],
                            style: const TextStyle(
                                fontSize: 12, color: CategoryColors.textHint),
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
                  icon: const Icon(Icons.more_vert, color: CategoryColors.textHint),
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}














