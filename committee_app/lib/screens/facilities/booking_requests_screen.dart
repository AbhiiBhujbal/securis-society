import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class BookingRequestsScreen extends StatefulWidget {
  const BookingRequestsScreen({super.key});

  @override
  State<BookingRequestsScreen> createState() => _BookingRequestsScreenState();
}

class _BookingRequestsScreenState extends State<BookingRequestsScreen> {
  bool _isLoading = true;
  List<dynamic> _requests = [];
  final Set<String> _processingIds = {};

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);
    try {
      // ✅ CORRECT ENDPOINT: GET /facilities/bookings?status=pending
      final response = await ApiClient.get('facilities/bookings',
          params: {'status': 'pending'});
      setState(() => _requests = response['data'] ?? []);
    } catch (e) {
      AppHelpers.showError('Failed to load requests');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleAction(String id, String action) async {
    setState(() => _processingIds.add(id));
    try {
      if (action == 'approve') {
        // PUT /facilities/bookings/{id} with status=approved
        final response = await ApiClient.put('facilities/bookings/$id',
            body: {'status': 'approved'});
        if (response['success'] == true) {
          AppHelpers.showSuccess('Booking approved');
          setState(() => _requests.removeWhere((r) => r['id'].toString() == id));
        }
      } else if (action == 'reject') {
        // PUT /facilities/bookings/{id} with status=rejected
        final response = await ApiClient.put('facilities/bookings/$id',
            body: {'status': 'rejected'});
        if (response['success'] == true) {
          AppHelpers.showSuccess('Booking rejected');
          setState(() => _requests.removeWhere((r) => r['id'].toString() == id));
        }
      }
    } catch (e) {
      AppHelpers.showError('Failed to $action booking');
    } finally {
      setState(() => _processingIds.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Booking Requests'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _requests.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline,
                size: 56,
                color: AppColors.success.withOpacity(0.5)),
            const SizedBox(height: 12),
            const Text('No pending requests',
                style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadRequests,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _requests.length,
          itemBuilder: (_, i) =>
              _buildRequestTile(_requests[i]),
        ),
      ),
    );
  }

  Widget _buildRequestTile(Map<String, dynamic> request) {
    final id = request['id'].toString();
    final isProcessing = _processingIds.contains(id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.meeting_room,
                    color: AppColors.secondary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request['facility_name'] ?? 'Facility',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'By: ${request['resident_name'] ?? ''} - Flat ${request['flat_number'] ?? ''}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.calendar_today, size: 14, color: AppColors.textHint),
              const SizedBox(width: 4),
              Text(
                AppHelpers.formatDate(request['booking_date']),
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 16),
              Icon(Icons.access_time, size: 14, color: AppColors.textHint),
              const SizedBox(width: 4),
              Text(
                '${request['start_time'] ?? ''} - ${request['end_time'] ?? ''}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          if (request['purpose'] != null) ...[
            const SizedBox(height: 6),
            Text(
              'Purpose: ${request['purpose']}',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isProcessing
                      ? null
                      : () => _handleAction(id, 'reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: isProcessing
                      ? null
                      : () => _handleAction(id, 'approve'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: isProcessing
                      ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                      : const Text('Approve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}