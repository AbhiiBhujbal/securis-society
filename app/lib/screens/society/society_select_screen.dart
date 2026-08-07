import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class SocietySelectScreen extends StatefulWidget {
  final bool fromSwitchFlat;

  const SocietySelectScreen({
    super.key,
    this.fromSwitchFlat = false,
  });

  @override
  State<SocietySelectScreen> createState() => _SocietySelectScreenState();
}

class _SocietySelectScreenState extends State<SocietySelectScreen> {
  final controller = Get.find<AuthController>();
  final inviteCodeCtrl = TextEditingController();
  bool _showJoinForm = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchSocieties(
        autoSelect: !widget.fromSwitchFlat,
      );
    });

    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
          (timer) {
        controller.fetchSocieties(
          autoSelect: !widget.fromSwitchFlat,
        );
      },
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    inviteCodeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Select Society'),
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => controller.logout(),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              // Join society toggle
              _buildJoinSection(),

              if (controller.societies.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(child: Divider(color: AppColors.divider)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'Your Societies',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: AppColors.divider)),
                    ],
                  ),
                ),
              ],

              SizedBox(
                height: MediaQuery.of(context).size.height * 0.55,
                child: _buildSocietiesList(),
              ),
            ],
          );
        }),
      ),
    );
  }

  // ─── Join Society Section ─────────────────────────────────
  Widget _buildJoinSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          // Toggle header
          InkWell(
            onTap: () => setState(() => _showJoinForm = !_showJoinForm),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.group_add,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Join Existing Society',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Enter the invite code from your society admin',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _showJoinForm
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),

          // Join form (expandable)
          if (_showJoinForm) ...[
            const Divider(height: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Invite code input
                  CustomTextField(
                    label: 'Invite Code',
                    hint: 'Enter society invite code',
                    controller: inviteCodeCtrl,
                    prefixIcon: const Icon(Icons.vpn_key_outlined,
                        color: AppColors.textHint),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search, color: AppColors.primary),
                      onPressed: () {
                        final code = inviteCodeCtrl.text.trim();
                        if (code.isEmpty) {
                          AppHelpers.showError('Please enter an invite code');
                          return;
                        }
                        FocusScope.of(context).unfocus();
                        controller.fetchFlats(code);
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Flats list (shown after invite code validated)
                  Obx(() {
                    if (controller.flats.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Select Your Flat',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Flat selection chips
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: controller.flats.map((flat) {
                            final flatId = flat['id'] as int;
                            final isSelected =
                                controller.selectedFlatId.value == flatId;
                            final label =
                                '${flat['tower_name'] ?? ''} - ${flat['flat_number'] ?? ''}';

                            return Obx(() => ChoiceChip(
                              label: Text(label),
                              selected:
                              controller.selectedFlatId.value == flatId,
                              onSelected: (selected) {
                                controller.selectedFlatId.value =
                                selected ? flatId : null;
                              },
                              selectedColor: AppColors.primaryLight,
                              labelStyle: TextStyle(
                                color:
                                controller.selectedFlatId.value == flatId
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                                fontWeight:
                                controller.selectedFlatId.value == flatId
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ));
                          }).toList(),
                        ),
                        const SizedBox(height: 16),

                        // Join button
                        Obx(() => CustomButton(
                          text: 'Join Society',
                          isLoading: controller.isLoading.value,
                          icon: Icons.check_circle_outline,
                          onPressed: controller.selectedFlatId.value == null
                              ? null
                              : () {
                            controller.joinSociety(
                              inviteCodeCtrl.text.trim(),
                              controller.selectedFlatId.value!,
                            );

                            if (widget.fromSwitchFlat) {
                              Get.offNamed('/switch-flat');
                            } else {
                              controller.fetchSocieties();
                            }
                          },
                        )),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Societies List ───────────────────────────────────────
  Widget _buildSocietiesList() {
    if (controller.isLoading.value && controller.societies.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.societies.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.apartment_outlined,
              size: 64,
              color: AppColors.textHint,
            ),
            const SizedBox(height: 16),
            const Text(
              'No societies yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Use an invite code to join your society',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textHint,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => controller.fetchSocieties(),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: controller.societies.length,
        itemBuilder: (context, index) {
          final society = controller.societies[index];
          return _buildSocietyCard(society);
        },
      ),
    );
  }

  // ─── Society Card ─────────────────────────────────────────
  Widget _buildSocietyCard(Map<String, dynamic> society) {
    final status = (society['status'] ?? 'pending').toString().toLowerCase();
    final isApproved = status == 'approved';
    final societyName = society['society_name'] ?? 'Unknown Society';
    final flatNumber = society['flat_number'] ?? '';
    final towerName = society['tower_name'] ?? '';
    final flatDisplay =
    towerName.isNotEmpty ? '$towerName - $flatNumber' : flatNumber;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: isApproved ? () => controller.selectSociety(society) : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Society icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isApproved
                      ? AppColors.approvedBg
                      : AppColors.pendingBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.apartment,
                  color: isApproved
                      ? AppColors.approvedText
                      : AppColors.pendingText,
                ),
              ),
              const SizedBox(width: 12),

              // Society info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      societyName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (flatDisplay.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Flat: $flatDisplay',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Status badge
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppHelpers.getStatusBgColor(status),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.capitalizeFirst ?? status,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppHelpers.getStatusColor(status),
                  ),
                ),
              ),

              // Arrow for approved
              if (isApproved) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: AppColors.textHint,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
