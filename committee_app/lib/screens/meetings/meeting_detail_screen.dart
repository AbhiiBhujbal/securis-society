import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import 'package:file_picker/file_picker.dart';

class MeetingDetailScreen extends StatefulWidget {
  const MeetingDetailScreen({super.key});

  @override
  State<MeetingDetailScreen> createState() => _MeetingDetailScreenState();
}

class _MeetingDetailScreenState extends State<MeetingDetailScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _meeting = {};
  List<dynamic> _attendees = [];

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) _meeting = args;
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => _isLoading = true);
    try {
      final id = _meeting['id'] ?? _meeting['meeting_id'];
      final results = await Future.wait([
        ApiClient.get('committee/meetings/$id'),
        ApiClient.get('committee/meetings/$id/attendees'),
      ]);
      setState(() {
        _meeting = results[0]['data'] ?? _meeting;
        _attendees = results[1]['data'] ?? [];
      });
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  // Future<void> _uploadMinutes() async {
  //   AppHelpers.showInfo('File picker for minutes upload');
  // }

  Future<void> _uploadMinutes() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );

    if (result == null) {
      return; // User cancelled
    }

    final file = result.files.single;

    print(file.path);

    AppHelpers.showSuccess("Selected file: ${file.name}");
  }

  Future<void> _cancelMeeting() async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Cancel Meeting'),
        content: const Text('Are you sure you want to cancel this meeting?'),
        actions: [
          TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('No')),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child:
                const Text('Cancel Meeting', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final id = _meeting['id'] ?? _meeting['meeting_id'];
      final response = await ApiClient.delete(
        'committee/meetings/$id',
      );
      /////DELETE /api/v1/committee/meetings/{meeting_id}
      if (response['success'] == true) {
        AppHelpers.showSuccess('Meeting cancelled');
        // _loadDetails();

        Get.offNamed('/meetings');
      }
    } catch (e) {
      AppHelpers.showError('Failed to cancel meeting');
    }
  }

  @override
  Widget build(BuildContext context) {
    // final type = _meeting['type'] ?? 'committee';
    final type = _meeting['meeting_type'] ??
        _meeting['type'] ??
        'committee';
    final status = _meeting['status'] ?? 'upcoming';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Meeting Details'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (status == 'upcoming')
            PopupMenuButton<String>(
              onSelected: (val) {
                if (val == 'cancel') _cancelMeeting();
                if (val == 'minutes') _uploadMinutes();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'minutes', child: Text('Upload Minutes')),
                const PopupMenuItem(value: 'cancel', child: Text('Cancel Meeting')),
              ],
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDetails,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Meeting info card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.secondary.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  type.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppHelpers.getStatusBgColor(status),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  // status.capitalizeFirst ?? status,
                                  status.isNotEmpty
                                      ? status[0].toUpperCase() + status.substring(1)
                                      : status,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppHelpers.getStatusColor(status),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _meeting['title'] ?? 'Meeting',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),

                _buildDetailRow(
                  Icons.calendar_today,
                  'Date & Time',
                  AppHelpers.formatDateTime(
                    _meeting['meeting_date'] ?? _meeting['date'] ?? '',
                  ),
                ),

                _buildDetailRow(
                  Icons.location_on,
                  'Venue',
                  _meeting['venue'] ?? 'TBD',
                ),

                _buildDetailRow(
                  Icons.people,
                  'Expected Attendees',
                  '${_meeting['expected_attendees'] ?? 'All members'}',
                ),
                        //   _buildDetailRow(Icons.calendar_today, 'Date & Time',
                        //       // AppHelpers.formatDateTime(_meeting['date'])),
                        //       AppHelpers.formatDateTime(
                        //           _meeting['meeting_date'] ?? _meeting['date']
                        //       )
                        //   _buildDetailRow(Icons.location_on, 'Venue',
                        //       _meeting['venue'] ?? 'TBD'),
                        //   _buildDetailRow(Icons.people, 'Expected Attendees',
                        //       '${_meeting['expected_attendees'] ?? 'All members'}'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Agenda
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Agenda',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary)),
                          const SizedBox(height: 10),
                          Text(
                            _meeting['agenda'] ?? 'No agenda specified',
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Minutes
                    if (_meeting['minutes_url'] != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6)],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.info.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.description,
                                  color: AppColors.info, size: 22),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Meeting Minutes',
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary)),
                                  Text('Tap to download',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            const Icon(Icons.download,
                                color: AppColors.accent),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    // Attendees
                    const Text('Attendees',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 8),
                    if (_attendees.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                            child: Text('No attendees recorded',
                                style: TextStyle(color: AppColors.textHint))),
                      )
                    else
                      ...List.generate(_attendees.length, (i) {
                        final a = _attendees[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor:
                                    AppColors.primary.withOpacity(0.1),
                                child: Text(
                                  (a['name'] ?? 'A')[0].toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  a['name'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                a['flat_number'] ?? '',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        );
                      }),
                    const SizedBox(height: 24),
                    // Upload minutes button
                    if (status == 'completed' &&
                        _meeting['minutes_url'] == null)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _uploadMinutes,
                          icon: const Icon(Icons.upload_file),
                          label: const Text('Upload Meeting Minutes'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.accent,
                            side: const BorderSide(color: AppColors.accent),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding:
                                const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textHint)),
              Text(value,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
        ],
      ),
    );
  }
}
