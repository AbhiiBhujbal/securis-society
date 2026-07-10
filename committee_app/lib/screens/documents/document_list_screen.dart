import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../api/api_client.dart';
import '../../api/api_config.dart';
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

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/documents');
      if (!mounted) return;
      final List<dynamic> docs = (response['data'] as List?) ?? [];
      final Map<String, List<dynamic>> grouped = {};
      for (final cat in _categories) {
        grouped[cat] = [];
      }
      for (final doc in docs) {
        final cat = (doc['category'] as String?) ?? 'other';
        grouped.putIfAbsent(cat, () => []).add(doc);
      }
      setState(() => _grouped = grouped);
    } catch (e) {
      debugPrint('Load docs error: $e');
      if (!mounted) return;
      setState(() {
        _grouped = {};
        for (final cat in _categories) {
          _grouped[cat] = [];
        }
      });
      AppHelpers.showError('Failed to load documents');
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }
//add newline
  //─── Helper: check if URL points to an image ──────────────────────────────
  bool _isImageFile(String url) {
    final ext = url.split('.').last.toLowerCase();
    return ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(ext);
  }

  // ─── View document – images in‑app, others externally ────────────────────
  Future<void> _viewDocument(String fileUrl) async {
    if (fileUrl.isEmpty) {
      AppHelpers.showError('File URL not available');
      return;
    }

    // Show images in a dialog
    if (_isImageFile(fileUrl)) {
      Get.dialog(
        Dialog(
          child: Container(
            width: double.maxFinite,
            height: 400,
            padding: const EdgeInsets.all(8),
            child: Image.network(
              fileUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const Center(child: CircularProgressIndicator());
              },
              errorBuilder: (context, error, stackTrace) => const Center(
                child: Text('Failed to load image', style: TextStyle(color: Colors.red)),
              ),
            ),
          ),
        ),
        barrierDismissible: true,
      );
      return;
    }

    // For other file types, launch externally
    if (await canLaunchUrl(Uri.parse(fileUrl))) {
      await launchUrl(Uri.parse(fileUrl), mode: LaunchMode.externalApplication);
    } else {
      AppHelpers.showError('Cannot open file');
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
        await _loadDocuments();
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
          final result = await Get.toNamed('/documents/upload');
          if (result == true && mounted) _loadDocuments();
        },
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.upload_file, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadDocuments,
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final bool hasData = _grouped.values.any((list) => list.isNotEmpty);
    if (!hasData) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_off, size: 56, color: AppColors.textHint),
            SizedBox(height: 12),
            Text(
              'No documents uploaded',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: _grouped.entries
          .where((e) => e.value.isNotEmpty)
          .map((entry) => _buildCategorySection(entry.key, entry.value))
          .toList(),
    );
  }

  Widget _buildCategorySection(String category, List<dynamic> docs) {
    final color = _getCategoryColor(category);
    final icon = _getCategoryIcon(category);
    final displayCategory = _capitalize(category);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              displayCategory,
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
                  AppHelpers.formatDate(doc['created_at'] ?? doc['uploaded_at']),
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'view') _viewDocument(doc['file_url'] ?? '');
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


//
  // Future<void> _viewDocument(String filePath) async {
  //   if (filePath == null || filePath.isEmpty) {
  //     AppHelpers.showError('File path not available');
  //     return;
  //   }
  //   String base = ApiConfig.baseUrl;
  //   if (base.endsWith('/')) base = base.substring(0, base.length - 1);
  //   if (base.endsWith('/api/v1')) {
  //     base = base.substring(0, base.length - 7);
  //   } else if (base.endsWith('/api/v1/')) {
  //     base = base.substring(0, base.length - 8);
  //   }
  //   final url = filePath.startsWith('http') ? filePath : '$base$filePath';
  //   if (await canLaunchUrl(Uri.parse(url))) {
  //     await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  //   } else {
  //     AppHelpers.showError('Cannot open file');
  //   }
  // }
  //
  // Future<void> _deleteDocument(dynamic id) async {
  //   final confirm = await Get.dialog<bool>(
  //     AlertDialog(
  //       title: const Text('Delete Document'),
  //       content: const Text('Are you sure?'),
  //       actions: [
  //         TextButton(
  //             onPressed: () => Get.back(result: false),
  //             child: const Text('Cancel')),
  //         ElevatedButton(
  //           onPressed: () => Get.back(result: true),
  //           style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
  //           child: const Text('Delete', style: TextStyle(color: Colors.white)),
  //         ),
  //       ],
  //     ),
  //   );
  //   if (confirm != true) return;
  //   try {
  //     final response = await ApiClient.delete('committee/documents/$id');
  //     if (response['success'] == true) {
  //       AppHelpers.showSuccess('Document deleted');
  //       await _loadDocuments();
  //     }
  //   } catch (e) {
  //     AppHelpers.showError('Failed to delete');
  //   }
  // }
  //
  // IconData _getCategoryIcon(String cat) {
  //   switch (cat) {
  //     case 'rules': return Icons.gavel;
  //     case 'bylaws': return Icons.menu_book;
  //     case 'circular': return Icons.campaign;
  //     case 'minutes': return Icons.notes;
  //     case 'financial': return Icons.account_balance;
  //     default: return Icons.folder;
  //   }
  // }
  //
  // Color _getCategoryColor(String cat) {
  //   switch (cat) {
  //     case 'rules': return AppColors.error;
  //     case 'bylaws': return AppColors.secondary;
  //     case 'circular': return AppColors.info;
  //     case 'minutes': return AppColors.warning;
  //     case 'financial': return AppColors.success;
  //     default: return AppColors.textSecondary;
  //   }
  // }
  //
  // @override
  // Widget build(BuildContext context) {
  //   return Scaffold(
  //     backgroundColor: AppColors.background,
  //     appBar: AppBar(
  //       title: const Text('Documents'),
  //       backgroundColor: AppColors.primary,
  //       foregroundColor: Colors.white,
  //       elevation: 0,
  //     ),
  //     floatingActionButton: FloatingActionButton(
  //       onPressed: () async {
  //         final result = await Get.toNamed('/documents/upload');
  //         if (result == true && mounted) _loadDocuments();
  //       },
  //       backgroundColor: AppColors.accent,
  //       child: const Icon(Icons.upload_file, color: Colors.white),
  //     ),
  //     body: _isLoading
  //         ? const Center(child: CircularProgressIndicator())
  //         : RefreshIndicator(
  //       onRefresh: _loadDocuments,
  //       child: _buildContent(),
  //     ),
  //   );
  // }
  //
  // Widget _buildContent() {
  //   final bool hasData = _grouped.values.any((list) => list.isNotEmpty);
  //   if (!hasData) {
  //     return const Center(
  //       child: Column(
  //         mainAxisAlignment: MainAxisAlignment.center,
  //         children: [
  //           Icon(Icons.folder_off, size: 56, color: AppColors.textHint),
  //           SizedBox(height: 12),
  //           Text(
  //             'No documents uploaded',
  //             style: TextStyle(color: AppColors.textSecondary),
  //           ),
  //         ],
  //       ),
  //     );
  //   }
  //
  //   return ListView(
  //     padding: const EdgeInsets.all(16),
  //     children: _grouped.entries
  //         .where((e) => e.value.isNotEmpty)
  //         .map((entry) => _buildCategorySection(entry.key, entry.value))
  //         .toList(),
  //   );
  // }
  //
  // Widget _buildCategorySection(String category, List<dynamic> docs) {
  //   final color = _getCategoryColor(category);
  //   final icon = _getCategoryIcon(category);
  //   final displayCategory = _capitalize(category);
  //
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       Row(
  //         children: [
  //           Icon(icon, size: 18, color: color),
  //           const SizedBox(width: 8),
  //           Text(
  //             displayCategory,
  //             style: const TextStyle(
  //               fontSize: 16,
  //               fontWeight: FontWeight.w700,
  //               color: AppColors.textPrimary,
  //             ),
  //           ),
  //           const SizedBox(width: 8),
  //           Container(
  //             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  //             decoration: BoxDecoration(
  //               color: color.withOpacity(0.12),
  //               borderRadius: BorderRadius.circular(10),
  //             ),
  //             child: Text(
  //               '${docs.length}',
  //               style: TextStyle(
  //                   fontSize: 11, fontWeight: FontWeight.w700, color: color),
  //             ),
  //           ),
  //         ],
  //       ),
  //       const SizedBox(height: 8),
  //       ...docs.map((doc) => _buildDocTile(doc, color)),
  //       const SizedBox(height: 16),
  //     ],
  //   );
  // }
  //
  // Widget _buildDocTile(Map<String, dynamic> doc, Color color) {
  //   return Container(
  //     margin: const EdgeInsets.only(bottom: 8),
  //     padding: const EdgeInsets.all(14),
  //     decoration: BoxDecoration(
  //       color: AppColors.surface,
  //       borderRadius: BorderRadius.circular(12),
  //       boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
  //     ),
  //     child: Row(
  //       children: [
  //         Container(
  //           padding: const EdgeInsets.all(8),
  //           decoration: BoxDecoration(
  //             color: color.withOpacity(0.12),
  //             borderRadius: BorderRadius.circular(8),
  //           ),
  //           child: Icon(Icons.description, color: color, size: 20),
  //         ),
  //         const SizedBox(width: 12),
  //         Expanded(
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Text(
  //                 doc['title'] ?? 'Untitled',
  //                 style: const TextStyle(
  //                   fontSize: 14,
  //                   fontWeight: FontWeight.w600,
  //                   color: AppColors.textPrimary,
  //                 ),
  //               ),
  //               const SizedBox(height: 3),
  //               Text(
  //                 AppHelpers.formatDate(doc['created_at'] ?? doc['uploaded_at']),
  //                 style: const TextStyle(
  //                     fontSize: 12, color: AppColors.textSecondary),
  //               ),
  //             ],
  //           ),
  //         ),
  //         PopupMenuButton<String>(
  //           onSelected: (val) {
  //             // if (val == 'view') _viewDocument(doc);
  //             if (val == 'view') _viewDocument(doc['file_url'] ?? '');
  //             if (val == 'delete') _deleteDocument(doc['id']);
  //           },
  //           itemBuilder: (_) => [
  //             const PopupMenuItem(value: 'view', child: Text('View')),
  //             const PopupMenuItem(value: 'delete', child: Text('Delete')),
  //           ],
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Widget _buildDocTile(Map<String, dynamic> doc, Color color) {
  //   return Container(
  //     margin: const EdgeInsets.only(bottom: 8),
  //     padding: const EdgeInsets.all(14),
  //     decoration: BoxDecoration(
  //       color: AppColors.surface,
  //       borderRadius: BorderRadius.circular(12),
  //       boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
  //     ),
  //     child: Row(
  //       children: [
  //         Container(
  //           padding: const EdgeInsets.all(8),
  //           decoration: BoxDecoration(
  //             color: color.withOpacity(0.12),
  //             borderRadius: BorderRadius.circular(8),
  //           ),
  //           child: Icon(Icons.description, color: color, size: 20),
  //         ),
  //         const SizedBox(width: 12),
  //         Expanded(
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Text(
  //                 doc['title'] ?? 'Untitled',
  //                 style: const TextStyle(
  //                   fontSize: 14,
  //                   fontWeight: FontWeight.w600,
  //                   color: AppColors.textPrimary,
  //                 ),
  //               ),
  //               const SizedBox(height: 3),
  //               Text(
  //                 AppHelpers.formatDate(doc['created_at'] ?? doc['uploaded_at']),
  //                 style: const TextStyle(
  //                     fontSize: 12, color: AppColors.textSecondary),
  //               ),
  //             ],
  //           ),
  //         ),
  //         PopupMenuButton<String>(
  //           onSelected: (val) {
  //             if (val == 'view') _viewDocument(doc['file_path'] ?? '');
  //             if (val == 'delete') _deleteDocument(doc['id']);
  //           },
  //           itemBuilder: (_) => [
  //             const PopupMenuItem(value: 'view', child: Text('View')),
  //             const PopupMenuItem(value: 'delete', child: Text('Delete')),
  //           ],
  //         ),
  //       ],
  //     ),
  //   );
  // }
