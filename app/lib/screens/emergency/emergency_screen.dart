import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../controllers/emergency_controller.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/status_badge.dart';
import 'sos_screen.dart';

class EmergencyScreen extends StatelessWidget {
  EmergencyScreen({super.key});

  final controller = Get.put(EmergencyController());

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
                          'Emergency',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '🚨 Quick access to emergency help',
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

          // ---- SOS Button (red, pulsing) ----
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: GestureDetector(
                onTap: () => Get.to(() => SOSScreen()),
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.error,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.error.withOpacity(0.5),
                        blurRadius: 30,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.white, size: 40),
                      SizedBox(height: 4),
                      Text(
                        'SOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ---- Capsule Tab Bar ----
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.divider, width: 1),
              ),
            ),
            child: Obx(() => Row(
              children: [
                Expanded(
                  child: _tabButton(
                    label: 'Contacts',
                    isSelected: controller.selectedFilter.value == 'contacts' ||
                        controller.selectedFilter.value == 'all',
                    onTap: () => controller.selectedFilter.value = 'contacts',
                  ),
                ),
                Expanded(
                  child: _tabButton(
                    label: 'Alerts',
                    isSelected: controller.selectedFilter.value == 'alerts',
                    onTap: () => controller.selectedFilter.value = 'alerts',
                  ),
                ),
              ],
            )),
          ),

          // ---- Tab Content ----
          Expanded(
            child: Obx(() {
              if (controller.selectedFilter.value == 'all' ||
                  controller.selectedFilter.value == 'contacts') {
                return _buildContactsTab();
              }
              return _buildAlertsTab();
            }),
          ),
        ],
      ),
    );
  }

  // ---- Capsule Tab Button ----
  Widget _tabButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
            colors: [Color(0xFF0D47A1), Color(0xFF42A5F5)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          )
              : null,
          borderRadius: BorderRadius.circular(30),
          border: isSelected
              ? null
              : Border.all(color: AppColors.divider, width: 1),
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: const Color(0xFF0D47A1).withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  // ─── Contacts Tab ──────────────────────────────────────────

  Widget _buildContactsTab() {
    return Obx(() {
      if (controller.isContactsLoading.value && controller.contacts.isEmpty) {
        return const LoadingWidget(message: 'Loading contacts...');
      }

      if (controller.contacts.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.contact_phone_outlined,
          title: 'No Emergency Contacts',
          subtitle: 'Emergency contacts will appear here',
          buttonText: ApiClient.isPrimary ? 'Add Contact' : null,
          onButtonPressed:
          ApiClient.isPrimary ? () => _showAddContactDialog() : null,
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.fetchContacts(),
        child: Column(
          children: [
            if (ApiClient.isPrimary)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _showAddContactDialog(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Contact'),
                  ),
                ),
              ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: controller.contacts.length,
                itemBuilder: (context, index) {
                  final contact = controller.contacts[index];
                  return _buildContactCard(contact);
                },
              ),
            ),
          ],
        ),
      );
    });
  }

  // ---- Contact Card with left border ----
  Widget _buildContactCard(dynamic contact) {
    IconData icon;
    Color iconColor;
    switch (contact.type?.toLowerCase()) {
      case 'police':
        icon = Icons.local_police;
        iconColor = AppColors.primary;
        break;
      case 'fire':
        icon = Icons.local_fire_department;
        iconColor = AppColors.error;
        break;
      case 'ambulance':
      case 'medical':
        icon = Icons.local_hospital;
        iconColor = AppColors.success;
        break;
      case 'security':
        icon = Icons.security;
        iconColor = AppColors.warning;
        break;
      default:
        icon = Icons.phone;
        iconColor = AppColors.textSecondary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: iconColor, width: 6),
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(
          contact.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              contact.phone,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            if (contact.type != null)
              Text(
                contact.type!.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: iconColor,
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.phone, color: AppColors.success),
              onPressed: () => _makeCall(contact.phone),
            ),
            if (ApiClient.isPrimary)
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showAddContactDialog(contact: contact);
                  } else if (value == 'delete') {
                    _confirmDelete(contact.id);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ─── Alerts Tab ──────────────────────────────────────────

  Widget _buildAlertsTab() {
    return Obx(() {
      if (controller.isLoading.value && controller.alerts.isEmpty) {
        return const LoadingWidget(message: 'Loading alerts...');
      }

      if (controller.alerts.isEmpty) {
        return const EmptyStateWidget(
          icon: Icons.notifications_off_outlined,
          title: 'No Alerts',
          subtitle: 'Recent emergency alerts will appear here',
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.fetchAlerts(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.alerts.length,
          itemBuilder: (context, index) {
            final alert = controller.alerts[index];
            return _buildAlertCard(alert);
          },
        ),
      );
    });
  }

  // ---- Alert Card with left border ----
  Widget _buildAlertCard(dynamic alert) {
    Color typeColor;
    IconData typeIcon;
    switch (alert.alertType?.toLowerCase()) {
      case 'sos':
        typeColor = AppColors.error;
        typeIcon = Icons.sos;
        break;
      case 'fire':
        typeColor = Colors.deepOrange;
        typeIcon = Icons.local_fire_department;
        break;
      case 'medical':
        typeColor = AppColors.success;
        typeIcon = Icons.medical_services;
        break;
      case 'security':
        typeColor = AppColors.warning;
        typeIcon = Icons.security;
        break;
      default:
        typeColor = AppColors.error;
        typeIcon = Icons.warning;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: typeColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: typeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(typeIcon, color: typeColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (alert.alertType ?? 'SOS').toUpperCase(),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: typeColor,
                        ),
                      ),
                      if (alert.userName != null)
                        Text(
                          '${alert.userName} - ${alert.flatNumber ?? ''}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                StatusBadge(status: alert.status),
              ],
            ),
            if (alert.message != null && alert.message!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                alert.message!,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              AppHelpers.timeAgo(alert.createdAt),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Helper Functions (unchanged) ──────────────────────

  void _makeCall(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _showAddContactDialog({dynamic contact}) {
    final nameCtrl = TextEditingController(text: contact?.name ?? '');
    final phoneCtrl = TextEditingController(text: contact?.phone ?? '');
    String selectedType = contact?.type ?? 'other';

    final types = ['police', 'fire', 'ambulance', 'security', 'other'];

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(contact != null ? '✏️ Edit Contact' : '➕ Add Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Contact Name',
                hintText: 'e.g. Local Police Station',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                hintText: 'e.g. 100',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: selectedType,
              items: types
                  .map((t) => DropdownMenuItem(
                value: t,
                child: Text(t.capitalizeFirst ?? t),
              ))
                  .toList(),
              onChanged: (val) => selectedType = val ?? 'other',
              decoration: const InputDecoration(labelText: 'Type'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty || phoneCtrl.text.isEmpty) {
                AppHelpers.showError('Name and phone are required');
                return;
              }

              final data = {
                'name': nameCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                'type': selectedType,
              };

              bool success;
              if (contact != null) {
                success = await controller.updateContact(contact.id, data);
              } else {
                success = await controller.addContact(data);
              }

              if (success) Get.back();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF8F00),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(contact != null ? '✅ Update' : '✅ Add'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(int contactId) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Contact'),
        content: const Text('Are you sure you want to delete this contact?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              await controller.deleteContact(contactId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Delete'),
          ),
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











