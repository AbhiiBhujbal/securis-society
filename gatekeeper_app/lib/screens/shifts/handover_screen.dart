import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';

// ========== Consistent color palette (sunset theme) ==========
class NewColors {
  static const Color primary = Color(0xFF2C3E7A);
  static const Color primaryDark = Color(0xFF1A235A);
  static const Color accent = Color(0xFFFF6B35);
  static const Color accent2 = Color(0xFF38B2AC);
  static const Color background = Color(0xFFF9FAFB);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF1A202C);
  static const Color textSecondary = Color(0xFF4A5568);
  static const Color textHint = Color(0xFFA0AEC0);
  static const Color divider = Color(0xFFE2E8F0);
  static const Color error = Color(0xFFE53E3E);
  static const Color success = Color(0xFF38A169);
  static const Color info = Color(0xFF3182CE);
  static const Color warning = Color(0xFFD69E2E);
  static const Color shadow = Color(0x1A000000);
}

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

  // ---------- ALL ORIGINAL LOGIC (unchanged) ----------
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
      backgroundColor: NewColors.background,
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: NewColors.accent))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Shift summary (glass card)
            _buildShiftSummary(),
            const SizedBox(height: 24),

            // Checklist (glass card)
            _buildSectionTitle('Handover Checklist'),
            const SizedBox(height: 12),
            _buildChecklist(),
            const SizedBox(height: 24),

            // Notes
            _buildSectionTitle('Handover Notes'),
            const SizedBox(height: 12),
            _buildNotesInput(),
            const SizedBox(height: 28),

            // Submit button
            _buildSubmitButton(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ---------- APP BAR (gradient) ----------
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [NewColors.primary, NewColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      title: const Text(
        'Shift Handover',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      foregroundColor: Colors.white,
    );
  }

  // ---------- SECTION TITLE ----------
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: NewColors.textPrimary,
      ),
    );
  }

  // ---------- SHIFT SUMMARY (glass card) ----------
  Widget _buildShiftSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Current Shift Summary',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: NewColors.textPrimary),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _summaryItem('Visitors', '${_shiftSummary['total_visitors'] ?? 0}', NewColors.accent),
              _summaryItem('Staff', '${_shiftSummary['total_staff'] ?? 0}', NewColors.info),
              _summaryItem('Packages', '${_shiftSummary['total_packages'] ?? 0}', NewColors.warning),
              _summaryItem('Incidents', '${_shiftSummary['total_incidents'] ?? 0}', NewColors.error),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: NewColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------- CHECKLIST (glass card) ----------
  Widget _buildChecklist() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: NewColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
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
                    color: item.checked ? NewColors.success : NewColors.textPrimary,
                    decoration: item.checked ? TextDecoration.lineThrough : null,
                  ),
                ),
                activeColor: NewColors.success,
                checkColor: Colors.white,
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              if (i < _checklist.length - 1)
                Divider(height: 1, indent: 56, color: NewColors.divider),
            ],
          );
        }),
      ),
    );
  }

  // ---------- NOTES INPUT (modern) ----------
  Widget _buildNotesInput() {
    return TextField(
      controller: _notesController,
      maxLines: 5,
      decoration: InputDecoration(
        hintText: 'Any important notes for the next shift...\n\ne.g. Expecting large delivery at 3 PM, Guest for Flat A-401 arriving late',
        hintStyle: TextStyle(color: NewColors.textHint, fontSize: 13, height: 1.5),
        filled: true,
        fillColor: NewColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: NewColors.accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
    );
  }

  // ---------- SUBMIT BUTTON (accent, glass) ----------
  Widget _buildSubmitButton() {
    return SizedBox(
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
          backgroundColor: NewColors.accent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
          shadowColor: NewColors.accent.withOpacity(0.3),
        ),
      ),
    );
  }
}

// ---------- CHECK ITEM CLASS (unchanged) ----------
class _CheckItem {
  final String title;
  bool checked;
  _CheckItem(this.title, this.checked);
}



















