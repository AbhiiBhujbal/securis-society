import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';
import '../../api/api_client.dart';
import '../../api/api_config.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class UploadDocumentScreen extends StatefulWidget {
  const UploadDocumentScreen({super.key});

  @override
  State<UploadDocumentScreen> createState() => _UploadDocumentScreenState();
}

class _UploadDocumentScreenState extends State<UploadDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  String _category = 'circular';
  bool _isLoading = false;
  PlatformFile? _selectedFile;

  final List<Map<String, dynamic>> _categories = [
    {'value': 'rules', 'label': 'Rules & Regulations', 'icon': Icons.gavel},
    {'value': 'bylaws', 'label': 'Bylaws', 'icon': Icons.menu_book},
    {'value': 'circular', 'label': 'Circular', 'icon': Icons.campaign},
    {'value': 'minutes', 'label': 'Meeting Minutes', 'icon': Icons.notes},
    {'value': 'financial', 'label': 'Financial', 'icon': Icons.account_balance},
    {'value': 'other', 'label': 'Other', 'icon': Icons.folder},
  ];

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'jpg', 'jpeg', 'png'],
    );
    if (result != null) {
      setState(() => _selectedFile = result.files.first);
    }
  }

  Future<void> _uploadDocument() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFile == null) {
      AppHelpers.showError('Please select a file');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String baseUrl = ApiConfig.baseUrl;
      final Uri uri = Uri.parse('$baseUrl/committee/documents');

      final request = http.MultipartRequest('POST', uri);

      final token = ApiClient.token;
      // 🔥 DEBUG: check token
      print("========== TOKEN ==========");
      print(token);
      print("===========================");
      if (token == null || token.isEmpty) {
        AppHelpers.showError('Please login again');
        Get.offAllNamed('/login');
        setState(() => _isLoading = false);
        return;
      }

      request.headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });

      request.fields['title'] = _titleController.text.trim();
      request.fields['category'] = _category;

      final filePath = _selectedFile!.path!;
      final mimeType = lookupMimeType(filePath) ?? 'application/octet-stream';
      final file = await http.MultipartFile.fromPath(
        'file',
        filePath,
        contentType: MediaType.parse(mimeType),
      );
      request.files.add(file);

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      // if (response.statusCode == 200 || response.statusCode == 201) {
      //   AppHelpers.showSuccess('Document uploaded successfully');
      //   if (mounted) Get.back(result: true);
      // }

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Show snackbar
        Get.snackbar(
          'Success',
          'Document uploaded successfully',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.green,
          colorText: Colors.white,
          margin: const EdgeInsets.all(12),
        );
        // Wait a moment so the snackbar is visible, then pop
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          //  Navigate to list and pass a refresh flag
          Get.offAllNamed('/documents', arguments: {'refresh': true});
        }
      }
      else {
        final body = jsonDecode(response.body);
        AppHelpers.showError(body['message'] ?? 'Upload failed');
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Upload error: $e');
      AppHelpers.showError('Failed to upload: $e');
      if (mounted) setState(() => _isLoading = false);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Upload Document'),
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
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Document Title',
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
                const Text('Category',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _categories.map((c) {
                    final selected = _category == c['value'];
                    return GestureDetector(
                      onTap: () =>
                          setState(() => _category = c['value'] as String),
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
                            Icon(c['icon'] as IconData,
                                size: 16,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textSecondary),
                            const SizedBox(width: 6),
                            Text(
                              c['label'] as String,
                              style: TextStyle(
                                fontSize: 12,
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
                GestureDetector(
                  onTap: _pickFile,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 30, horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _selectedFile != null
                              ? Icons.check_circle
                              : Icons.cloud_upload_outlined,
                          size: 40,
                          color: _selectedFile != null
                              ? AppColors.success
                              : AppColors.textHint,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _selectedFile != null
                              ? _selectedFile!.name
                              : 'Tap to select a file',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: _selectedFile != null
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: _selectedFile != null
                                ? AppColors.textPrimary
                                : AppColors.textHint,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'PDF, DOC, XLS, IMG supported',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textHint),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _uploadDocument,
                    icon: _isLoading
                        ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.upload),
                    label: Text(_isLoading ? 'Uploading...' : 'Upload'),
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