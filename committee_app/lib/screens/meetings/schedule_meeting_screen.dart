import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:securis_committee/screens/meetings/meeting_list_screen.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';

// ─── Use the same colour palette as CommitteeHome ──────────────
class MeetingColors {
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

class ScheduleMeetingScreen extends StatefulWidget {
  const ScheduleMeetingScreen({super.key});

  @override
  State<ScheduleMeetingScreen> createState() => _ScheduleMeetingScreenState();
}

class _ScheduleMeetingScreenState extends State<ScheduleMeetingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _venueController = TextEditingController();
  final _agendaController = TextEditingController();
  String _type = 'committee';
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 0);
  bool _isLoading = false;

  // ─── Fade‑in flag ──────────────────────────────────────────────
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _venueController.dispose();
    _agendaController.dispose();
    super.dispose();
  }

  // ─── Functionality (unchanged) ──────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _scheduleMeeting() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final dateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );
      final formattedDate =
          '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} '
          '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}:00';

      print('📤 Sending: ${{
        'title': _titleController.text.trim(),
        'meeting_type': _type,
        'meeting_date': formattedDate,
        'venue': _venueController.text.trim(),
        'agenda': _agendaController.text.trim(),
      }}');

      final response = await ApiClient.post('committee/meetings', body: {
        'title': _titleController.text.trim(),
        'meeting_type': _type,
        'meeting_date': formattedDate,
        'venue': _venueController.text.trim(),
        'agenda': _agendaController.text.trim(),
      });

      print('📥 Response: $response');

      if (response['success'] == true) {
        Get.snackbar(
          'Success',
          'Meeting scheduled successfully!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: MeetingColors.success,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
        Get.offAll(() => MeetingListScreen());
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to schedule meeting');
      }
    } catch (e) {
      print('❌ Error: $e');
      AppHelpers.showError('Failed to schedule meeting: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MeetingColors.background,
      appBar: AppBar(
        title: const Text('Schedule Meeting'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: MeetingColors.headerGradient,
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
                gradient: MeetingColors.cardGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: MeetingColors.textHint.withOpacity(0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Title ──────────────────────────────────────────
                  TextFormField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: 'Meeting Title *',
                      filled: true,
                      fillColor: MeetingColors.background,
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
                      color: MeetingColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ─── Meeting Type (animated chips) ─────────────────
                  const Text(
                    'Meeting Type',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: MeetingColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildTypeChip('AGM', 'agm'),
                      _buildTypeChip('SGM', 'sgm'),
                      _buildTypeChip('Emergency', 'emergency'),
                      _buildTypeChip('Committee', 'committee'),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // ─── Date & Time (glass‑like) ─────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _pickDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: MeetingColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: MeetingColors.divider,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today,
                                    size: 20, color: MeetingColors.primary),
                                const SizedBox(width: 8),
                                Text(
                                  '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: MeetingColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: _pickTime,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: MeetingColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: MeetingColors.divider,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.access_time,
                                    size: 20, color: MeetingColors.primary),
                                const SizedBox(width: 8),
                                Text(
                                  _selectedTime.format(context),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: MeetingColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // ─── Venue ──────────────────────────────────────────
                  TextFormField(
                    controller: _venueController,
                    decoration: InputDecoration(
                      labelText: 'Venue *',
                      filled: true,
                      fillColor: MeetingColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                    validator: (v) =>
                    v == null || v.isEmpty ? 'Venue is required' : null,
                    style: const TextStyle(
                      fontSize: 14,
                      color: MeetingColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ─── Agenda ─────────────────────────────────────────
                  TextFormField(
                    controller: _agendaController,
                    maxLines: 6,
                    decoration: InputDecoration(
                      labelText: 'Agenda',
                      alignLabelWithHint: true,
                      hintText: 'Enter meeting agenda items...',
                      filled: true,
                      fillColor: MeetingColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      color: MeetingColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ─── Submit button ─────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _scheduleMeeting,
                      icon: _isLoading
                          ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.event_available),
                      label: Text(
                        _isLoading ? 'Scheduling...' : 'Schedule Meeting',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MeetingColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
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

  // ─── Type Chip Widget ────────────────────────────────────────────
  Widget _buildTypeChip(String label, String value) {
    final selected = _type == value;
    return GestureDetector(
      onTap: () => setState(() => _type = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
            colors: [MeetingColors.primary, MeetingColors.secondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : const LinearGradient(
            colors: [MeetingColors.background, MeetingColors.background],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? MeetingColors.primary : MeetingColors.divider,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : MeetingColors.textSecondary,
          ),
        ),
      ),
    );
  }
}









