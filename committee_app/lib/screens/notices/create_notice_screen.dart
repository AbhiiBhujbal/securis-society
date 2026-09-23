import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';
import '../../screens/home/committee_home.dart';

// ─── Colour palette ──────────────────────────────────────────────
class NoticeColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color tertiary = Color(0xFFF27121);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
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

  File? _selectedFile;
  String? _fileName;

  // ─── Simple fade‑in flag ──────────────────────────────────────
  bool _visible = false;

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

    // ─── Read edit arguments ──────────────────────────────────
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) {
      _isEditing = true;
      _noticeId = args['id'];
      _titleController.text = args['title'] ?? '';
      _contentController.text = args['content'] ?? '';
      _type = args['type'] ?? 'general';
    }

    // ─── Trigger fade‑in after a short delay ──────────────────
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  // ─── File picker ──────────────────────────────────────────────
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

  // ─── Save notice ──────────────────────────────────────────────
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
        Get.snackbar(
          'Success',
          _isEditing ? 'Notice updated' : 'Notice created',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: NoticeColors.success,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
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

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NoticeColors.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Notice' : 'Create Notice'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: NoticeColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: AnimatedOpacity(
          opacity: _visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: Form(
            key: _formKey,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: NoticeColors.cardGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: NoticeColors.textHint.withOpacity(0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Type selector (animated chips) ────────────────
                  const Text(
                    'Notice Type',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: NoticeColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _types.map((t) {
                      final selected = _type == t['value'];
                      return GestureDetector(
                        onTap: () => setState(() => _type = t['value']),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: selected
                                ? const LinearGradient(
                              colors: [NoticeColors.primary, NoticeColors.secondary],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                                : const LinearGradient(
                              colors: [NoticeColors.background, NoticeColors.background],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? NoticeColors.primary
                                  : NoticeColors.divider,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(t['icon'] as IconData,
                                  size: 16,
                                  color: selected
                                      ? Colors.white
                                      : NoticeColors.textSecondary),
                              const SizedBox(width: 6),
                              Text(
                                t['label'] as String,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? Colors.white
                                      : NoticeColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // ─── Title field ──────────────────────────────────
                  TextFormField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: 'Title',
                      filled: true,
                      fillColor: NoticeColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                    validator: (v) =>
                    v == null || v.isEmpty ? 'Title is required' : null,
                    style: const TextStyle(
                      fontSize: 14,
                      color: NoticeColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ─── Content field ────────────────────────────────
                  TextFormField(
                    controller: _contentController,
                    maxLines: 8,
                    decoration: InputDecoration(
                      labelText: 'Content',
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: NoticeColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                    validator: (v) =>
                    v == null || v.isEmpty ? 'Content is required' : null,
                    style: const TextStyle(
                      fontSize: 14,
                      color: NoticeColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ─── File attachment (enhanced) ───────────────────
                  GestureDetector(
                    onTap: _pickFile,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 24, horizontal: 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            NoticeColors.background,
                            NoticeColors.background.withOpacity(0.5),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _selectedFile == null
                              ? NoticeColors.divider
                              : NoticeColors.accent,
                          width: _selectedFile == null ? 1.5 : 2.0,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            _selectedFile == null
                                ? Icons.cloud_upload_outlined
                                : Icons.attach_file,
                            size: 36,
                            color: _selectedFile == null
                                ? NoticeColors.textHint
                                : NoticeColors.accent,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _selectedFile == null
                                ? 'Tap to attach a file'
                                : _fileName!,
                            style: TextStyle(
                              fontSize: 14,
                              color: _selectedFile == null
                                  ? NoticeColors.textHint
                                  : NoticeColors.textPrimary,
                              fontWeight: _selectedFile == null
                                  ? FontWeight.normal
                                  : FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _selectedFile == null
                                ? 'PDF, Image, Document (max 5MB)'
                                : 'Tap to change',
                            style: const TextStyle(
                              fontSize: 12,
                              color: NoticeColors.textHint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ─── Submit button ─────────────────────────────────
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
                        backgroundColor: NoticeColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}










