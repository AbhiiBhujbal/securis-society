import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class HandoverScreen extends StatefulWidget {
  const HandoverScreen({super.key});

  @override
  State<HandoverScreen> createState() => _HandoverScreenState();
}

class _HandoverScreenState extends State<HandoverScreen> {
  final _notesController = TextEditingController();
  bool _isLoading = true;
  bool _isSubmitting = false;
  Map<String, dynamic> _shiftSummary = {};

  final List<_CheckItem> _checklist = [
    _CheckItem('All entry/exit gates locked', false),
    _CheckItem('Visitor log updated', false),
    _CheckItem('Key register updated', false),
    _CheckItem('CCTV systems functional', false),
    _CheckItem('Emergency equipment checked', false),
    _CheckItem('Intercom system working', false),
    _CheckItem('Parking area secured', false),
    _CheckItem('Night lights turned on/off', false),
  ];

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadSummary() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('guard/shift-summary');
      if (response['success'] == true) {
        setState(() => _shiftSummary = response['data'] ?? {});
      }
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  Future<void> _submitHandover() async {
    final uncheckedItems = _checklist.where((c) => !c.checked).toList();
    if (uncheckedItems.isNotEmpty) {
      final proceed = await Get.dialog<bool>(
        AlertDialog(
          title: const Text('Incomplete Checklist'),
          content: Text(
            '${uncheckedItems.length} items are unchecked. Are you sure you want to submit?',
          ),
          actions: [
            TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
            TextButton(onPressed: () => Get.back(result: true), child: const Text('Submit Anyway')),
          ],
        ),
      );
      if (proceed != true) return;
    }

    setState(() => _isSubmitting = true);
    try {
      final response = await ApiClient.post('guard/submit-handover', body: {
        'notes': _notesController.text.trim(),
        'checklist': _checklist.map((c) => {'item': c.title, 'checked': c.checked}).toList(),
      });

      if (response['success'] == true) {
        AppHelpers.showSuccess('Handover submitted successfully');
        Get.back();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to submit handover');
      }
    } catch (e) {
      AppHelpers.showError('Submission failed');
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Shift Handover', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Shift summary
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Current Shift Summary',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _summaryItem('Visitors', '${_shiftSummary['total_visitors'] ?? 0}', AppColors.accent),
                            _summaryItem('Staff', '${_shiftSummary['total_staff'] ?? 0}', AppColors.info),
                            _summaryItem('Packages', '${_shiftSummary['total_packages'] ?? 0}', AppColors.warning),
                            _summaryItem('Incidents', '${_shiftSummary['total_incidents'] ?? 0}', AppColors.error),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Checklist
                  const Text(
                    'Handover Checklist',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: List.generate(_checklist.length, (i) {
                        final item = _checklist[i];
                        return Column(
                          children: [
                            CheckboxListTile(
                              value: item.checked,
                              onChanged: (val) {
                                setState(() => _checklist[i].checked = val ?? false);
                              },
                              title: Text(
                                item.title,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: item.checked ? AppColors.success : AppColors.textPrimary,
                                  decoration: item.checked ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              activeColor: AppColors.success,
                              controlAffinity: ListTileControlAffinity.leading,
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            if (i < _checklist.length - 1)
                              const Divider(height: 1, indent: 56),
                          ],
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Notes
                  const Text(
                    'Handover Notes',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesController,
                    maxLines: 5,
                    decoration: InputDecoration(
                      hintText: 'Any important notes for the next shift...\n\ne.g. Expecting large delivery at 3 PM, Guest for Flat A-401 arriving late',
                      hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 13, height: 1.5),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.accent),
                      ),
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Submit
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _submitHandover,
                      icon: _isSubmitting
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.handshake),
                      label: Text(
                        _isSubmitting ? 'Submitting...' : 'Submit Handover',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _summaryItem(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _CheckItem {
  final String title;
  bool checked;
  _CheckItem(this.title, this.checked);
}
