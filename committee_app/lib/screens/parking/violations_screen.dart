import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class ViolationsScreen extends StatefulWidget {
  const ViolationsScreen({super.key});

  @override
  State<ViolationsScreen> createState() => _ViolationsScreenState();
}

class _ViolationsScreenState extends State<ViolationsScreen> {
  bool _isLoading = true;
  List<dynamic> _violations = [];

  @override
  void initState() {
    super.initState();
    _loadViolations();
  }

  Future<void> _loadViolations() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/parking/violations');
      setState(() => _violations = response['data'] ?? []);
    } catch (e) {
      AppHelpers.showError('Failed to load violations');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Parking Violations'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _violations.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_outline,
                          size: 56,
                          color: AppColors.success.withOpacity(0.5)),
                      const SizedBox(height: 12),
                      const Text('No parking violations',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadViolations,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _violations.length,
                    itemBuilder: (_, i) =>
                        _buildViolationTile(_violations[i]),
                  ),
                ),
    );
  }

  Widget _buildViolationTile(Map<String, dynamic> violation) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
        border:
            const Border(left: BorderSide(color: AppColors.error, width: 3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.warning_amber,
                color: AppColors.error, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  violation['vehicle_number'] ?? 'Unknown Vehicle',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  violation['violation_type'] ?? 'Unauthorized parking',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 3),
                Text(
                  'Slot: ${violation['slot_number'] ?? 'N/A'} - ${AppHelpers.formatDateTime(violation['reported_at'])}',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textHint),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppHelpers.getStatusBgColor(
                  violation['status'] ?? 'pending'),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              (violation['status'] ?? 'pending')
                      .toString()
                      .capitalizeFirst ??
                  '',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppHelpers.getStatusColor(
                    violation['status'] ?? 'pending'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
