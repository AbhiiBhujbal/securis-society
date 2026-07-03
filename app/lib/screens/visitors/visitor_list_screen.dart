import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../controllers/visitor_controller.dart';
import '../../models/visitor_model.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/status_badge.dart';
import 'pre_register_screen.dart';
import 'visitor_detail_screen.dart';

class VisitorListScreen extends StatefulWidget {
  const VisitorListScreen({super.key});

  @override
  State<VisitorListScreen> createState() => _VisitorListScreenState();
}

class _VisitorListScreenState extends State<VisitorListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final VisitorController _controller;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _controller = Get.put(VisitorController());

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        switch (_tabController.index) {
          case 0:
            _controller.changeFilter('expected');
            break;
          case 1:
            _controller.changeFilter('checked_in');
            break;
          case 2:
            _controller.changeFilter('checked_out');
            break;
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isGuard = ApiClient.isGuard;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Visitors',
        showBack: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1),
            onPressed: () {
              if (ApiClient.isGuard) {
                _showWalkInDialog(context);
              } else {
                Get.to(() => const PreRegisterScreen());
              }
            },
            tooltip: ApiClient.isGuard ? 'Walk-in Entry' : 'Pre-Register',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.fetchVisitors(),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.primary,
            child: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              tabs: const [
                Tab(text: 'Expected'),
                Tab(text: 'Active'),
                Tab(text: 'History'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _VisitorTab(
                  controller: _controller,
                  statusFilter: 'expected',
                  emptyIcon: Icons.person_outline,
                  emptyTitle: 'No Expected Visitors',
                  emptySubtitle: 'Pre-register a visitor to get started',
                  isGuard: isGuard,
                ),
                _VisitorTab(
                  controller: _controller,
                  statusFilter: 'checked_in',
                  emptyIcon: Icons.login,
                  emptyTitle: 'No Active Visitors',
                  emptySubtitle: 'No visitors are currently checked in',
                  isGuard: isGuard,
                ),
                _VisitorTab(
                  controller: _controller,
                  statusFilter: 'checked_out',
                  emptyIcon: Icons.history,
                  emptyTitle: 'No Visitor History',
                  emptySubtitle: 'Past visitor records will appear here',
                  isGuard: isGuard,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showWalkInDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final purposeController = TextEditingController();
    String selectedType = 'guest';
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Walk-in Visitor Entry',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Visitor Name *',
                      hintText: 'Enter visitor name',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      hintText: 'Enter phone number',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: purposeController,
                    decoration: InputDecoration(
                      labelText: 'Purpose',
                      hintText: 'Enter visit purpose',
                      prefixIcon: const Icon(Icons.description_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  StatefulBuilder(
                    builder: (context, setLocalState) {
                      return DropdownButtonFormField<String>(
                        value: selectedType,
                        decoration: InputDecoration(
                          labelText: 'Visitor Type',
                          prefixIcon: const Icon(Icons.category_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: ['guest', 'delivery', 'staff', 'vendor', 'cab']
                            .map((type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(
                                    '${type[0].toUpperCase()}${type.substring(1)}',
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setLocalState(() => selectedType = val);
                          }
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Obx(() => SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _controller.isSubmitting.value
                              ? null
                              : () async {
                                  if (formKey.currentState!.validate()) {
                                    final success =
                                        await _controller.registerWalkIn(
                                      name: nameController.text.trim(),
                                      phone: phoneController.text.trim(),
                                      purpose: purposeController.text.trim(),
                                      visitorType: selectedType,
                                    );
                                    if (success) {
                                      Navigator.of(context).pop();
                                    }
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _controller.isSubmitting.value
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Register Walk-in',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      )),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VisitorTab extends StatelessWidget {
  final VisitorController controller;
  final String statusFilter;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;
  final bool isGuard;

  const _VisitorTab({
    required this.controller,
    required this.statusFilter,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.isGuard,
  });

  List<VisitorModel> _getFilteredVisitors() {
    switch (statusFilter) {
      case 'expected':
        return controller.expectedVisitors;
      case 'checked_in':
        return controller.activeVisitors;
      case 'checked_out':
        return controller.historyVisitors;
      default:
        return controller.visitors;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value && controller.visitors.isEmpty) {
        return const ShimmerLoading();
      }

      final filtered = _getFilteredVisitors();

      if (filtered.isEmpty) {
        return EmptyStateWidget(
          icon: emptyIcon,
          title: emptyTitle,
          subtitle: emptySubtitle,
        );
      }

      return RefreshIndicator(
        onRefresh: () => controller.fetchVisitors(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            return _VisitorCard(
              visitor: filtered[index],
              controller: controller,
              isGuard: isGuard,
            );
          },
        ),
      );
    });
  }
}

class _VisitorCard extends StatelessWidget {
  final VisitorModel visitor;
  final VisitorController controller;
  final bool isGuard;

  const _VisitorCard({
    required this.visitor,
    required this.controller,
    required this.isGuard,
  });

  IconData _getVisitorTypeIcon() {
    switch (visitor.visitorType?.toLowerCase()) {
      case 'delivery':
        return Icons.local_shipping_outlined;
      case 'staff':
        return Icons.badge_outlined;
      case 'vendor':
        return Icons.store_outlined;
      case 'cab':
        return Icons.local_taxi_outlined;
      default:
        return Icons.person_outline;
    }
  }

  Color _getVisitorTypeColor() {
    switch (visitor.visitorType?.toLowerCase()) {
      case 'delivery':
        return AppColors.warning;
      case 'staff':
        return AppColors.info;
      case 'vendor':
        return Colors.purple;
      case 'cab':
        return Colors.teal;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Get.to(() => VisitorDetailScreen(visitor: visitor));
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: _getVisitorTypeColor().withOpacity(0.1),
                    child: Icon(
                      _getVisitorTypeIcon(),
                      color: _getVisitorTypeColor(),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          visitor.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (visitor.purpose != null &&
                            visitor.purpose!.isNotEmpty)
                          Text(
                            visitor.purpose!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusBadge(status: visitor.status),
                      const SizedBox(height: 4),
                      Text(
                        AppHelpers.timeAgo(visitor.createdAt),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textHint,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              // Flat info row
              if (visitor.flatNumber != null || visitor.towerName != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const SizedBox(width: 56),
                    Icon(Icons.apartment, size: 14, color: AppColors.textHint),
                    const SizedBox(width: 4),
                    Text(
                      [
                        if (visitor.towerName != null) visitor.towerName,
                        if (visitor.flatNumber != null) visitor.flatNumber,
                      ].join(' - '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (visitor.vehicleNumber != null &&
                        visitor.vehicleNumber!.isNotEmpty) ...[
                      const SizedBox(width: 16),
                      Icon(Icons.directions_car_outlined,
                          size: 14, color: AppColors.textHint),
                      const SizedBox(width: 4),
                      Text(
                        visitor.vehicleNumber!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              // Visitor type badge
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 56),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _getVisitorTypeColor().withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    visitor.visitorTypeDisplay,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _getVisitorTypeColor(),
                    ),
                  ),
                ),
              ),
              // Action buttons
              if (_shouldShowActions()) ...[
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),
                _buildActionButtons(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool _shouldShowActions() {
    if (!isGuard && visitor.canApprove) return true;
    if (isGuard && visitor.canCheckin) return true;
    if (isGuard && visitor.canCheckout) return true;
    return false;
  }

  Widget _buildActionButtons() {
    return Obx(() {
      final isSubmitting = controller.isSubmitting.value;

      // Resident: approve/reject expected visitors
      if (!isGuard && visitor.canApprove) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _ActionButton(
              label: 'Reject',
              icon: Icons.close,
              color: AppColors.error,
              isLoading: isSubmitting,
              onTap: () => controller.rejectVisitor(visitor.id!),
            ),
            const SizedBox(width: 12),
            _ActionButton(
              label: 'Approve',
              icon: Icons.check,
              color: AppColors.success,
              filled: true,
              isLoading: isSubmitting,
              onTap: () => controller.approveVisitor(visitor.id!),
            ),
          ],
        );
      }

      // Guard: checkin
      if (isGuard && visitor.canCheckin) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _ActionButton(
              label: 'Check In',
              icon: Icons.login,
              color: AppColors.success,
              filled: true,
              isLoading: isSubmitting,
              onTap: () => controller.checkinVisitor(visitor.id!),
            ),
          ],
        );
      }

      // Guard: checkout
      if (isGuard && visitor.canCheckout) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _ActionButton(
              label: 'Check Out',
              icon: Icons.logout,
              color: AppColors.warning,
              filled: true,
              isLoading: isSubmitting,
              onTap: () => controller.checkoutVisitor(visitor.id!),
            ),
          ],
        );
      }

      return const SizedBox.shrink();
    });
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
  final bool isLoading;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    this.filled = false,
    this.isLoading = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (filled) {
      return ElevatedButton.icon(
        onPressed: isLoading ? null : onTap,
        icon: isLoading
            ? SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(icon, size: 18),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: isLoading ? null : onTap,
      icon: isLoading
          ? SizedBox(
              height: 16,
              width: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: color,
              ),
            )
          : Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
