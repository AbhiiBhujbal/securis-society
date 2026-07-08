import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class PollsScreen extends StatefulWidget {
  const PollsScreen({super.key});

  @override
  State<PollsScreen> createState() => _PollsScreenState();
}

class _PollsScreenState extends State<PollsScreen> {
  bool _isLoading = true;
  List<dynamic> _polls = [];

  @override
  void initState() {
    super.initState();
    _loadPolls();
  }

  Future<void> _loadPolls() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/polls');
      setState(() => _polls = response['data'] ?? []);
    } catch (e) {
      AppHelpers.showError('Failed to load polls');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ============================================================
  // NEW: Create Poll Dialog with End Date picker
  // ============================================================
  void _showCreatePollDialog() {
    final questionController = TextEditingController();
    final optionControllers = [
      TextEditingController(),
      TextEditingController(),
    ];
    final formKey = GlobalKey<FormState>();

    // Default end date: 7 days from now at 23:59:59
    DateTime _selectedEndDate = DateTime.now().add(const Duration(days: 7));
    TimeOfDay _selectedEndTime = const TimeOfDay(hour: 23, minute: 59);

    Get.dialog(
      StatefulBuilder(builder: (ctx, setDialogState) {
        return AlertDialog(
          title: const Text('Create Poll'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Question
                  TextFormField(
                    controller: questionController,
                    decoration: const InputDecoration(
                      labelText: 'Question',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                    v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),

                  // Options
                  ...optionControllers.asMap().entries.map((e) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: e.value,
                              decoration: InputDecoration(
                                labelText: 'Option ${e.key + 1}',
                                border: const OutlineInputBorder(),
                              ),
                              validator: (v) =>
                              v == null || v.isEmpty ? 'Required' : null,
                            ),
                          ),
                          if (optionControllers.length > 2)
                            IconButton(
                              icon: const Icon(Icons.remove_circle,
                                  color: AppColors.error),
                              onPressed: () {
                                setDialogState(() {
                                  optionControllers.removeAt(e.key);
                                });
                              },
                            ),
                        ],
                      ),
                    );
                  }),
                  TextButton.icon(
                    onPressed: () {
                      setDialogState(() {
                        optionControllers.add(TextEditingController());
                      });
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add Option'),
                  ),

                  const SizedBox(height: 12),

                  // ---------- NEW: End Date Picker ----------
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: ctx,
                              initialDate: _selectedEndDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (date != null) {
                              setDialogState(() {
                                _selectedEndDate = date;
                              });
                            }
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'End Date',
                              border: OutlineInputBorder(),
                              suffixIcon: Icon(Icons.calendar_today),
                            ),
                            child: Text(
                              '${_selectedEndDate.day}/${_selectedEndDate.month}/${_selectedEndDate.year}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final time = await showTimePicker(
                              context: ctx,
                              initialTime: _selectedEndTime,
                            );
                            if (time != null) {
                              setDialogState(() {
                                _selectedEndTime = time;
                              });
                            }
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'End Time',
                              border: OutlineInputBorder(),
                              suffixIcon: Icon(Icons.access_time),
                            ),
                            child: Text(
                              _selectedEndTime.format(ctx),
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  // -------------------------------------------
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Get.back(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;

                // Build end_date string: YYYY-MM-DD HH:MM:SS
                final endDateTime = DateTime(
                  _selectedEndDate.year,
                  _selectedEndDate.month,
                  _selectedEndDate.day,
                  _selectedEndTime.hour,
                  _selectedEndTime.minute,
                );
                final endDateStr =
                    '${endDateTime.year}-${endDateTime.month.toString().padLeft(2, '0')}-${endDateTime.day.toString().padLeft(2, '0')} '
                    '${endDateTime.hour.toString().padLeft(2, '0')}:${endDateTime.minute.toString().padLeft(2, '0')}:00';

                Get.back();
                await _createPoll(
                  questionController.text.trim(),
                  optionControllers.map((c) => c.text.trim()).toList(),
                  endDateStr,
                );
              },
              style:
              ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
              child: const Text('Create',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      }),
    );
  }

  // Updated create method with endDate parameter
  Future<void> _createPoll(String question, List<String> options, String endDate) async {
    try {
      final response = await ApiClient.post('committee/polls', body: {
        'question': question,
        'options': options,
        'end_date': endDate,   // ✅ Added
      });
      if (response['success'] == true) {
        AppHelpers.showSuccess('Poll created');
        _loadPolls();
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to create poll');
      }
    } catch (e) {
      AppHelpers.showError('Failed to create poll');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Polls & Surveys'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreatePollDialog,
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _polls.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.poll_outlined,
                size: 56, color: AppColors.textHint),
            SizedBox(height: 12),
            Text('No polls yet',
                style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadPolls,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _polls.length,
          itemBuilder: (_, i) => _buildPollCard(_polls[i]),
        ),
      ),
    );
  }

  Widget _buildPollCard(Map<String, dynamic> poll) {
    final options = poll['options'] as List? ?? [];
    final totalVotes = (poll['total_votes'] ?? 0) as num;
    final isActive = poll['is_active'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  poll['question'] ?? '',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.success.withOpacity(0.12)
                      : AppColors.textHint.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isActive ? 'Active' : 'Closed',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isActive ? AppColors.success : AppColors.textHint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...options.map((opt) {
            final votes = (opt['votes'] ?? 0) as num;
            final pct = totalVotes > 0 ? (votes / totalVotes * 100) : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          opt['text'] ?? '',
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textPrimary),
                        ),
                      ),
                      Text(
                        '${votes.toInt()} votes (${pct.toStringAsFixed(0)}%)',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct / 100,
                      backgroundColor: AppColors.divider,
                      valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${totalVotes.toInt()} total votes',
                style:
                const TextStyle(fontSize: 12, color: AppColors.textHint),
              ),
              Text(
                AppHelpers.formatDate(poll['created_at']),
                style:
                const TextStyle(fontSize: 12, color: AppColors.textHint),
              ),
            ],
          ),
        ],
      ),
    );
  }
}