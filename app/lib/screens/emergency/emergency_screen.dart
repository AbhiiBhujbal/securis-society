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
      backgroundColor: AppColors.background,
      appBar: const CustomAppBar(title: 'Emergency'),
      body: Column(
        children: [
          _buildSOSButton(),
          _buildTabs(),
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

  Widget _buildSOSButton() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: GestureDetector(
          onTap: () => Get.to(() => SOSScreen()),
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.error,
              boxShadow: [
                BoxShadow(
                  color: AppColors.error.withOpacity(0.4),
                  blurRadius: 20,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.white, size: 36),
                SizedBox(height: 4),
                Text(
                  'SOS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      color: AppColors.surface,
      child: Obx(() => Row(
            children: [
              _buildTab('Contacts', 'contacts',
                  controller.selectedFilter.value == 'contacts' ||
                      controller.selectedFilter.value == 'all'),
              _buildTab('Alerts', 'alerts',
                  controller.selectedFilter.value == 'alerts'),
            ],
          )),
    );
  }

  Widget _buildTab(String label, String value, bool isSelected) {
    return Expanded(
      child: GestureDetector(
        onTap: () => controller.selectedFilter.value = value == 'contacts' ? 'contacts' : 'alerts',
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? AppColors.primary : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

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

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor),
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
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
          ],
        ),
      ),
    );
  }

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

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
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
        title: Text(contact != null ? 'Edit Contact' : 'Add Contact'),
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
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(contact != null ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(int contactId) {
    Get.dialog(
      AlertDialog(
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
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
