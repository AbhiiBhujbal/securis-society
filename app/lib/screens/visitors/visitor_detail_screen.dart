import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../api/api_client.dart';
import '../../controllers/visitor_controller.dart';
import '../../models/visitor_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/status_badge.dart';

class VisitorDetailScreen extends StatelessWidget {
  final VisitorModel visitor;

  const VisitorDetailScreen({super.key, required this.visitor});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<VisitorController>();
    final bool isGuard = ApiClient.isGuard;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Visitor Details',
        actions: [
          if (visitor.qrCode != null || visitor.pinCode != null)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: () => _shareVisitorInfo(),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Visitor Header Card
            _buildHeaderCard(),
            const SizedBox(height: 20),

            // QR Code Section
            if (visitor.qrCode != null && visitor.qrCode!.isNotEmpty)
              _buildQrSection(),

            // PIN Code Section
            if (visitor.pinCode != null && visitor.pinCode!.isNotEmpty)
              _buildPinSection(context),

            // Visitor Information
            _buildInfoSection(),
            const SizedBox(height: 20),

            // Timeline
            _buildTimeline(),
            const SizedBox(height: 24),

            // Action Buttons
            Obx(() => _buildActions(controller, isGuard)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: Colors.white.withOpacity(0.2),
            child: Text(
              visitor.name.isNotEmpty
                  ? visitor.name[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            visitor.name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          if (visitor.phone != null && visitor.phone!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              visitor.phone!,
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withOpacity(0.8),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  visitor.visitorTypeDisplay,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: visitor.status),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQrSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Entry QR Code',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: QrImageView(
              data: visitor.qrCode!,
              version: QrVersions.auto,
              size: 200,
              backgroundColor: Colors.white,
              errorCorrectionLevel: QrErrorCorrectLevel.M,
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildPinSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Entry PIN',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: AppColors.primary.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                visitor.pinCode!,
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                  letterSpacing: 10,
                ),
              ),
              const SizedBox(width: 16),
              IconButton(
                onPressed: () {
                  Clipboard.setData(
                      ClipboardData(text: visitor.pinCode!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('PIN copied to clipboard'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
                icon: const Icon(Icons.copy,
                    color: AppColors.primary, size: 22),
                tooltip: 'Copy PIN',
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildInfoSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Visit Information',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          if (visitor.purpose != null && visitor.purpose!.isNotEmpty)
            _buildInfoRow(Icons.description_outlined, 'Purpose',
                visitor.purpose!),
          if (visitor.vehicleNumber != null &&
              visitor.vehicleNumber!.isNotEmpty)
            _buildInfoRow(Icons.directions_car_outlined, 'Vehicle',
                visitor.vehicleNumber!),
          if (visitor.flatNumber != null || visitor.towerName != null)
            _buildInfoRow(
              Icons.apartment,
              'Flat',
              [
                if (visitor.towerName != null) visitor.towerName,
                if (visitor.flatNumber != null) visitor.flatNumber,
              ].join(' - '),
            ),
          if (visitor.validFrom != null)
            _buildInfoRow(Icons.schedule_outlined, 'Valid From',
                AppHelpers.formatDateTime(visitor.validFrom)),
          if (visitor.validUntil != null)
            _buildInfoRow(Icons.event_outlined, 'Valid Until',
                AppHelpers.formatDateTime(visitor.validUntil)),
          _buildInfoRow(Icons.fingerprint, 'Pre-Registered',
              visitor.preRegistered ? 'Yes' : 'No'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline() {
    final steps = <_TimelineStep>[];

    // Step 1: Created
    steps.add(_TimelineStep(
      title: 'Created',
      subtitle: visitor.createdAt != null
          ? AppHelpers.formatDateTime(visitor.createdAt)
          : null,
      icon: Icons.add_circle_outline,
      isCompleted: true,
      isActive: visitor.status == 'expected',
    ));

    // Step 2: Approved
    final isApprovedOrBeyond = visitor.status == 'approved' ||
        visitor.status == 'checked_in' ||
        visitor.status == 'checked_out';
    final isRejected = visitor.status == 'rejected';
    steps.add(_TimelineStep(
      title: isRejected ? 'Rejected' : 'Approved',
      subtitle: isRejected
          ? null
          : (isApprovedOrBeyond ? 'Approved by host' : null),
      icon: isRejected ? Icons.cancel_outlined : Icons.check_circle_outline,
      isCompleted: isApprovedOrBeyond || isRejected,
      isActive: visitor.status == 'approved',
      isError: isRejected,
    ));

    // Step 3: Checked In
    final isCheckedInOrBeyond =
        visitor.status == 'checked_in' || visitor.status == 'checked_out';
    steps.add(_TimelineStep(
      title: 'Checked In',
      subtitle: visitor.checkedInAt != null
          ? AppHelpers.formatDateTime(visitor.checkedInAt)
          : null,
      icon: Icons.login,
      isCompleted: isCheckedInOrBeyond,
      isActive: visitor.status == 'checked_in',
    ));

    // Step 4: Checked Out
    steps.add(_TimelineStep(
      title: 'Checked Out',
      subtitle: visitor.checkedOutAt != null
          ? AppHelpers.formatDateTime(visitor.checkedOutAt)
          : null,
      icon: Icons.logout,
      isCompleted: visitor.status == 'checked_out',
      isActive: visitor.status == 'checked_out',
    ));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Visit Timeline',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(steps.length, (index) {
            final step = steps[index];
            final isLast = index == steps.length - 1;
            return _buildTimelineItem(step, isLast);
          }),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(_TimelineStep step, bool isLast) {
    Color dotColor;
    if (step.isError) {
      dotColor = AppColors.error;
    } else if (step.isCompleted) {
      dotColor = AppColors.success;
    } else if (step.isActive) {
      dotColor = AppColors.info;
    } else {
      dotColor = AppColors.divider;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline line + dot
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                  ),
                  child: Icon(
                    step.icon,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: step.isCompleted
                          ? AppColors.success.withOpacity(0.4)
                          : AppColors.divider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: step.isCompleted || step.isActive || step.isError
                          ? AppColors.textPrimary
                          : AppColors.textHint,
                    ),
                  ),
                  if (step.subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      step.subtitle!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(VisitorController controller, bool isGuard) {
    final isSubmitting = controller.isSubmitting.value;

    // Resident: approve/reject for expected visitors
    if (!isGuard && visitor.canApprove) {
      return Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final success =
                            await controller.rejectVisitor(visitor.id!);
                        if (success) Get.back();
                      },
                icon: const Icon(Icons.close, size: 20),
                label: const Text('Reject',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final success =
                            await controller.approveVisitor(visitor.id!);
                        if (success) Get.back();
                      },
                icon: isSubmitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check, size: 20),
                label: const Text('Approve',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Guard: check in for approved/expected visitors
    if (isGuard && visitor.canCheckin) {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          onPressed: isSubmitting
              ? null
              : () async {
                  final success =
                      await controller.checkinVisitor(visitor.id!);
                  if (success) Get.back();
                },
          icon: isSubmitting
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.login, size: 20),
          label: const Text('Check In Visitor',
              style:
                  TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.success,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );
    }

    // Guard: check out for checked-in visitors
    if (isGuard && visitor.canCheckout) {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          onPressed: isSubmitting
              ? null
              : () async {
                  final success =
                      await controller.checkoutVisitor(visitor.id!);
                  if (success) Get.back();
                },
          icon: isSubmitting
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.logout, size: 20),
          label: const Text('Check Out Visitor',
              style:
                  TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.warning,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  void _shareVisitorInfo() {
    final shareText = StringBuffer();
    shareText.writeln('Visitor: ${visitor.name}');
    if (visitor.purpose != null && visitor.purpose!.isNotEmpty) {
      shareText.writeln('Purpose: ${visitor.purpose}');
    }
    if (visitor.pinCode != null && visitor.pinCode!.isNotEmpty) {
      shareText.writeln('Entry PIN: ${visitor.pinCode}');
    }
    if (visitor.validUntil != null) {
      shareText.writeln(
          'Valid Until: ${AppHelpers.formatDateTime(visitor.validUntil)}');
    }
    shareText
        .writeln('\nPlease show this to the security guard at the gate.');

    Share.share(shareText.toString());
  }
}

class _TimelineStep {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool isCompleted;
  final bool isActive;
  final bool isError;

  _TimelineStep({
    required this.title,
    this.subtitle,
    required this.icon,
    this.isCompleted = false,
    this.isActive = false,
    this.isError = false,
  });
}
