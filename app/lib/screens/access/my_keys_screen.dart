import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../controllers/access_controller.dart';
import '../../models/digital_key_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';

class MyKeysScreen extends StatelessWidget {
  MyKeysScreen({super.key});

  final controller = Get.put(AccessController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ---- Curved Header ----
          ClipPath(
            clipper: _CurvedHeaderClipper(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A237E),
                    Color(0xFF0D47A1),
                    Color(0xFF1976D2),
                    Color(0xFF42A5F5),
                  ],
                  stops: [0.0, 0.3, 0.6, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 4),
                        const Text(
                          'My Digital Keys',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, color: Colors.white),
                          onPressed: () => Get.toNamed('/generate-key'),
                          tooltip: 'Generate Key',
                        ),
                        IconButton(
                          icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                          onPressed: () => Get.toNamed('/scan-qr'),
                          tooltip: 'Scan QR',
                        ),
                        IconButton(
                          icon: const Icon(Icons.history, color: Colors.white),
                          onPressed: () => Get.toNamed('/access-logs'),
                          tooltip: 'Access Logs',
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '🔑 Manage your access keys',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---- Main Content ----
          Expanded(
            child: Column(
              children: [
                // Smart Locks navigation card (modernised)
                _buildSmartLocksCard(),
                // Existing keys content
                Expanded(
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return const ShimmerLoading();
                    }

                    if (controller.myKeys.isEmpty) {
                      return const EmptyStateWidget(
                        icon: Icons.vpn_key_off,
                        title: 'No Digital Keys',
                        subtitle: 'Tap + in the top bar to generate a digital key',
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: controller.fetchMyKeys,
                      color: AppColors.primary,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: controller.myKeys.length,
                        itemBuilder: (context, index) {
                          final key = controller.myKeys[index];
                          return _KeyCard(
                            digitalKey: key,
                            onTap: () => _showQrBottomSheet(context, key),
                            onRevoke: () => _confirmRevoke(context, key),
                          );
                        },
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Smart Locks Card (with left border) ----
  Widget _buildSmartLocksCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: AppColors.primary, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.lock, color: AppColors.primary),
        ),
        title: const Text(
          'Smart Locks',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: const Text(
          'Control your Securis smart locks',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
        onTap: () => Get.toNamed('/smart-locks'),
      ),
    );
  }

  void _showQrBottomSheet(BuildContext context, DigitalKeyModel key) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _QrBottomSheet(digitalKey: key),
    );
  }

  void _confirmRevoke(BuildContext context, DigitalKeyModel key) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Revoke Key'),
        content: Text(
          'Are you sure you want to revoke the key for "${key.accessPointName}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              controller.revokeKey(key.id);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );
  }
}

// ─── Key Card Widget (with left border based on validity and type) ──
class _KeyCard extends StatelessWidget {
  final DigitalKeyModel digitalKey;
  final VoidCallback onTap;
  final VoidCallback onRevoke;

  const _KeyCard({
    required this.digitalKey,
    required this.onTap,
    required this.onRevoke,
  });

  @override
  Widget build(BuildContext context) {
    final isValid = digitalKey.isValid;
    // Left border colour: primary if valid, grey if invalid
    final borderColor = isValid ? AppColors.primary : AppColors.textHint;
    // Sub border colour based on type (for a subtle accent)
    Color typeColor;
    switch (digitalKey.keyType.toLowerCase()) {
      case 'one_time':
      case 'one-time':
        typeColor = AppColors.pendingText;
        break;
      case 'scheduled':
        typeColor = AppColors.primary;
        break;
      case 'temporary':
      default:
        typeColor = AppColors.approvedText;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: borderColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isValid
                          ? AppColors.primary.withOpacity(0.1)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.vpn_key,
                      color: isValid ? AppColors.primary : AppColors.textHint,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          digitalKey.accessPointName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (digitalKey.label != null &&
                            digitalKey.label!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              digitalKey.label!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _buildKeyTypeBadge(),
                ],
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Details row
              Row(
                children: [
                  // Validity
                  Expanded(
                    child: _DetailItem(
                      icon: Icons.schedule,
                      label: 'Valid Until',
                      value: digitalKey.validUntil != null
                          ? AppHelpers.formatDateTime(digitalKey.validUntil)
                          : 'No Expiry',
                    ),
                  ),
                  // Uses
                  if (digitalKey.maxUses > 0)
                    _DetailItem(
                      icon: Icons.confirmation_number_outlined,
                      label: 'Uses',
                      value: '${digitalKey.usedCount}/${digitalKey.maxUses}',
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // PIN + Actions row
              Row(
                children: [
                  if (digitalKey.pinCode != null &&
                      digitalKey.pinCode!.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.pin, size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            'PIN: ${digitalKey.pinCode}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'monospace',
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(
                                  ClipboardData(text: digitalKey.pinCode!));
                              AppHelpers.showSuccess('PIN copied to clipboard');
                            },
                            child: const Icon(Icons.copy,
                                size: 16, color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Spacer(),
                  // Share button
                  IconButton(
                    icon: const Icon(Icons.share, size: 20),
                    color: AppColors.primary,
                    onPressed: () => _shareKey(),
                    tooltip: 'Share',
                  ),
                  // Revoke button
                  if (isValid)
                    IconButton(
                      icon: const Icon(Icons.block, size: 20),
                      color: AppColors.error,
                      onPressed: onRevoke,
                      tooltip: 'Revoke',
                    ),
                ],
              ),

              // Expired/Inactive indicator
              if (!isValid)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.rejectedBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warning_amber,
                          size: 16, color: AppColors.error),
                      const SizedBox(width: 6),
                      Text(
                        digitalKey.isExpired ? 'Expired' : 'Inactive',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeyTypeBadge() {
    Color bgColor;
    Color textColor;
    String label;

    switch (digitalKey.keyType.toLowerCase()) {
      case 'one_time':
      case 'one-time':
        bgColor = AppColors.pendingBg;
        textColor = AppColors.pendingText;
        label = 'ONE-TIME';
        break;
      case 'scheduled':
        bgColor = const Color(0xFFE3F2FD);
        textColor = AppColors.primary;
        label = 'SCHEDULED';
        break;
      case 'temporary':
      default:
        bgColor = AppColors.approvedBg;
        textColor = AppColors.approvedText;
        label = 'TEMPORARY';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  void _shareKey() {
    final buffer = StringBuffer();
    buffer.writeln('SecurIS Smart Access Key');
    buffer.writeln('Access Point: ${digitalKey.accessPointName}');
    if (digitalKey.pinCode != null && digitalKey.pinCode!.isNotEmpty) {
      buffer.writeln('PIN: ${digitalKey.pinCode}');
    }
    buffer.writeln('QR Code: ${digitalKey.qrCode}');
    if (digitalKey.validUntil != null) {
      buffer.writeln(
          'Valid Until: ${AppHelpers.formatDateTime(digitalKey.validUntil)}');
    }

    Share.share(buffer.toString());
  }
}

// ─── Detail Item ────────────────────────────────────────────
class _DetailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textHint,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─── QR Bottom Sheet (modernised) ──────────────────────────
class _QrBottomSheet extends StatelessWidget {
  final DigitalKeyModel digitalKey;

  const _QrBottomSheet({required this.digitalKey});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Title
          Text(
            digitalKey.accessPointName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          if (digitalKey.label != null && digitalKey.label!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                digitalKey.label!,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ),

          const SizedBox(height: 24),

          // QR Code container with a subtle border
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: QrImageView(
              data: digitalKey.qrCode,
              version: QrVersions.auto,
              size: 200,
              backgroundColor: Colors.white,
              errorStateBuilder: (ctx, err) {
                return const Center(
                  child: Text(
                    'Error generating QR code',
                    style: TextStyle(color: AppColors.error),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // PIN code
          if (digitalKey.pinCode != null && digitalKey.pinCode!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'PIN: ',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    digitalKey.pinCode!,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                      color: AppColors.textPrimary,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.copy, color: AppColors.primary),
                    onPressed: () {
                      Clipboard.setData(
                          ClipboardData(text: digitalKey.pinCode!));
                      AppHelpers.showSuccess('PIN copied');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Validity info
          Text(
            digitalKey.validUntil != null
                ? 'Valid until ${AppHelpers.formatDateTime(digitalKey.validUntil)}'
                : 'No expiry',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 20),

          // Share button (orange)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                final buffer = StringBuffer();
                buffer.writeln('SecurIS Smart Access Key');
                buffer.writeln(
                    'Access Point: ${digitalKey.accessPointName}');
                if (digitalKey.pinCode != null &&
                    digitalKey.pinCode!.isNotEmpty) {
                  buffer.writeln('PIN: ${digitalKey.pinCode}');
                }
                buffer.writeln('QR Code: ${digitalKey.qrCode}');
                Share.share(buffer.toString());
              },
              icon: const Icon(Icons.share),
              label: const Text('Share Key'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF8F00),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ---- Curved Header Clipper ----
class _CurvedHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 30);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height + 10,
      size.width * 0.5,
      size.height - 15,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 20,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}









