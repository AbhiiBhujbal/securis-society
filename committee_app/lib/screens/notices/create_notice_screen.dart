import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
// ⬇️ Import your actual dashboard screen
import '../../screens/home/committee_home.dart';

class CreateNoticeScreen extends StatefulWidget {
  const CreateNoticeScreen({super.key});

  @override
  State<CreateNoticeScreen> createState() => _CreateNoticeScreenState();
}

class _CreateNoticeScreenState extends State<CreateNoticeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _type = 'general';
  bool _isLoading = false;
  bool _isEditing = false;
  dynamic _noticeId;

  // File attachment state
  File? _selectedFile;
  String? _fileName;

  final List<Map<String, dynamic>> _types = [
    {'value': 'general', 'label': 'General', 'icon': Icons.info_outline},
    {'value': 'urgent', 'label': 'Urgent', 'icon': Icons.warning_amber},
    {'value': 'important', 'label': 'Important', 'icon': Icons.priority_high},
    {'value': 'event', 'label': 'Event', 'icon': Icons.event},
    {'value': 'maintenance', 'label': 'Maintenance', 'icon': Icons.build},
  ];

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) {
      _isEditing = true;
      _noticeId = args['id'];
      _titleController.text = args['title'] ?? '';
      _contentController.text = args['content'] ?? '';
      _type = args['type'] ?? 'general';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  // File picker
  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        setState(() {
          _selectedFile = File(file.path!);
          _fileName = file.name;
        });
        AppHelpers.showSuccess('File selected: $_fileName');
      }
    } catch (e) {
      AppHelpers.showError('Failed to pick file');
    }
  }

  Future<void> _saveNotice() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final fields = {
        'title': _titleController.text.trim(),
        'content': _contentController.text.trim(),
        'type': _type,
      };

      dynamic response;

      if (_selectedFile != null) {
        final endpoint = _isEditing
            ? 'committee/notices/$_noticeId'
            : 'committee/notices';

        if (_isEditing) {
          fields['_method'] = 'PUT';
        }

        response = await ApiClient.uploadFiles(
          endpoint,
          fields: fields,
          files: {'attachment': _selectedFile!},
        );
      } else {
        response = _isEditing
            ? await ApiClient.post('committee/notices/$_noticeId', body: fields)
            : await ApiClient.post('committee/notices', body: fields);
      }

      if (response['success'] == true) {
        // ✅ Green success snackbar (same as schedule meeting)
        Get.snackbar(
          'Success',
          _isEditing ? 'Notice updated' : 'Notice created',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
        // ✅ Navigate directly to CommitteeHome – no delay, no splash screen
        Get.offAll(() => CommitteeHome());
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to save notice');
      }
    } catch (e) {
      AppHelpers.showError('Failed to save notice');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Notice' : 'Create Notice'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Type selector
                const Text('Notice Type',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _types.map((t) {
                    final selected = _type == t['value'];
                    return GestureDetector(
                      onTap: () => setState(() => _type = t['value']),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.divider,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(t['icon'] as IconData,
                                size: 16,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textSecondary),
                            const SizedBox(width: 6),
                            Text(
                              t['label'] as String,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                // Title
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Title',
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (v) =>
                  v == null || v.isEmpty ? 'Title is required' : null,
                ),
                const SizedBox(height: 14),
                // Content
                TextFormField(
                  controller: _contentController,
                  maxLines: 8,
                  decoration: InputDecoration(
                    labelText: 'Content',
                    alignLabelWithHint: true,
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (v) =>
                  v == null || v.isEmpty ? 'Content is required' : null,
                ),
                const SizedBox(height: 14),
                // File attachment
                GestureDetector(
                  onTap: _pickFile,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 20, horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.divider,
                          style: BorderStyle.solid),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _selectedFile == null
                              ? Icons.cloud_upload_outlined
                              : Icons.attach_file,
                          size: 32,
                          color: _selectedFile == null
                              ? AppColors.textHint
                              : AppColors.accent,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _selectedFile == null
                              ? 'Tap to attach a file'
                              : _fileName!,
                          style: TextStyle(
                            fontSize: 13,
                            color: _selectedFile == null
                                ? AppColors.textHint
                                : AppColors.textPrimary,
                            fontWeight: _selectedFile == null
                                ? FontWeight.normal
                                : FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _selectedFile == null
                              ? 'PDF, Image, Document'
                              : 'Tap to change',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textHint),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Submit
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveNotice,
                    icon: _isLoading
                        ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                        : Icon(_isEditing ? Icons.save : Icons.send),
                    label: Text(_isLoading
                        ? 'Saving...'
                        : _isEditing
                        ? 'Update Notice'
                        : 'Publish Notice'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}