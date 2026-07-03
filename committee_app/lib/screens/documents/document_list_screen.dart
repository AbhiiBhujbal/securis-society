import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class DocumentListScreen extends StatefulWidget {
  const DocumentListScreen({super.key});

  @override
  State<DocumentListScreen> createState() => _DocumentListScreenState();
}

class _DocumentListScreenState extends State<DocumentListScreen> {
  bool _isLoading = true;
  Map<String, List<dynamic>> _grouped = {};
  final List<String> _categories = [
    'rules', 'bylaws', 'circular', 'minutes', 'financial', 'other'
  ];

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/documents');
      final docs = response['data'] ?? [];
      final Map<String, List<dynamic>> grouped = {};
      for (final cat in _categories) {
        grouped[cat] = [];
      }
      for (final doc in docs) {
        final cat = doc['category'] ?? 'other';
        grouped.putIfAbsent(cat, () => []).add(doc);
      }
      setState(() => _grouped = grouped);
    } catch (e) {
      AppHelpers.showError('Failed to load documents');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteDocument(dynamic id) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete Document'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final response = await ApiClient.delete('committee/documents/$id');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Document deleted');
        _loadDocuments();
      }
    } catch (e) {
      AppHelpers.showError('Failed to delete');
    }
  }

  IconData _getCategoryIcon(String cat) {
    switch (cat) {
      case 'rules': return Icons.gavel;
      case 'bylaws': return Icons.menu_book;
      case 'circular': return Icons.campaign;
      case 'minutes': return Icons.notes;
      case 'financial': return Icons.account_balance;
      default: return Icons.folder;
    }
  }

  Color _getCategoryColor(String cat) {
    switch (cat) {
      case 'rules': return AppColors.error;
      case 'bylaws': return AppColors.secondary;
      case 'circular': return AppColors.info;
      case 'minutes': return AppColors.warning;
      case 'financial': return AppColors.success;
      default: return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Documents'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Get.toNamed('/upload-document');
          _loadDocuments();
        },
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.upload_file, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDocuments,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: _grouped.entries
                    .where((e) => e.value.isNotEmpty)
                    .map((entry) => _buildCategorySection(
                        entry.key, entry.value))
                    .toList()
                  ..addAll([
                    if (_grouped.values.every((v) => v.isEmpty))
                      const SizedBox(
                        height: 300,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.folder_off,
                                  size: 56, color: AppColors.textHint),
                              SizedBox(height: 12),
                              Text('No documents uploaded',
                                  style: TextStyle(
                                      color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                      ),
                  ]),
              ),
            ),
    );
  }

  Widget _buildCategorySection(String category, List<dynamic> docs) {
    final color = _getCategoryColor(category);
    final icon = _getCategoryIcon(category);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              category.capitalizeFirst ?? category,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${docs.length}',
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, color: color),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...docs.map((doc) => _buildDocTile(doc, color)),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildDocTile(Map<String, dynamic> doc, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.description, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc['title'] ?? 'Untitled',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  AppHelpers.formatDate(doc['uploaded_at']),
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'delete') _deleteDocument(doc['id']);
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'view', child: Text('View')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}
