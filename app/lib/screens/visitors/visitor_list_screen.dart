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
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Get.back(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Visitors',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.person_add_alt_1, color: Colors.white),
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
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          onPressed: () => _controller.fetchVisitors(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '📋 Manage your visitors',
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

          // ---- Custom Tab Bar ----
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ValueListenableBuilder(
              valueListenable: _tabController.animation!,
              builder: (context, animation, child) {
                final labels = ['Expected', 'Active', 'History'];
                return Row(
                  children: List.generate(3, (index) {
                    final isSelected = _tabController.index == index;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          _tabController.animateTo(index);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                          padding: const EdgeInsets.symmetric(vertical: 10),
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
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(30),
                              onTap: () {
                                _tabController.animateTo(index);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                child: Center(
                                  child: Text(
                                    labels[index],
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                      color: isSelected ? Colors.white : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),

          // ---- Tab Content ----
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

  // ---- Walk‑in Dialog (unchanged) ----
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
                  _buildDialogField(
                    controller: nameController,
                    label: 'Visitor Name *',
                    hint: 'Enter visitor name',
                    icon: Icons.person_outline,
                    validator: (val) => val?.trim().isEmpty ?? true ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 14),
                  _buildDialogField(
                    controller: phoneController,
                    label: 'Phone Number',
                    hint: 'Enter phone number',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 14),
                  _buildDialogField(
                    controller: purposeController,
                    label: 'Purpose',
                    hint: 'Enter visit purpose',
                    icon: Icons.description_outlined,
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
                        backgroundColor: const Color(0xFFFF8F00),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 8,
                        shadowColor: const Color(0xFFFF8F00).withOpacity(0.3),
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
                          : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_add_alt_1, size: 20),
                          SizedBox(width: 8),
                          Text(
                            '✅ Register Walk-in',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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

  Widget _buildDialogField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }
}

// ========== VISITOR TAB ==========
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

// ========== REDESIGNED VISITOR CARD ==========
class _VisitorCard extends StatelessWidget {
  final VisitorModel visitor;
  final VisitorController controller;
  final bool isGuard;

  const _VisitorCard({
    required this.visitor,
    required this.controller,
    required this.isGuard,
  });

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

  String _getInitials() {
    final name = visitor.name.trim();
    if (name.isEmpty) return '?';
    final parts = name.split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final color = _getVisitorTypeColor();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: color, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Get.to(() => VisitorDetailScreen(visitor: visitor));
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row: avatar, name, status
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: color.withOpacity(0.15),
                    child: Text(
                      _getInitials(),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          visitor.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (visitor.purpose != null &&
                            visitor.purpose!.isNotEmpty)
                          Text(
                            visitor.purpose!,
                            style: const TextStyle(
                              fontSize: 14,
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
              // Info row (flat & vehicle)
              if (visitor.flatNumber != null || visitor.towerName != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.apartment, size: 16, color: AppColors.textHint),
                    const SizedBox(width: 4),
                    Text(
                      [
                        if (visitor.towerName != null) visitor.towerName,
                        if (visitor.flatNumber != null) visitor.flatNumber,
                      ].join(' - '),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (visitor.vehicleNumber != null &&
                        visitor.vehicleNumber!.isNotEmpty) ...[
                      const SizedBox(width: 16),
                      Icon(Icons.directions_car_outlined,
                          size: 16, color: AppColors.textHint),
                      const SizedBox(width: 4),
                      Text(
                        visitor.vehicleNumber!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              // Visitor type chip
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    visitor.visitorTypeDisplay,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ),
              // Action buttons
              if (_shouldShowActions()) ...[
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 12),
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
            _ActionChip(
              label: 'Reject',
              icon: Icons.close,
              color: AppColors.error,
              isLoading: isSubmitting,
              onTap: () => controller.rejectVisitor(visitor.id!),
            ),
            const SizedBox(width: 8),
            _ActionChip(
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
            _ActionChip(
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
            _ActionChip(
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

// ========== ACTION CHIP (new) ==========
class _ActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
  final bool isLoading;
  final VoidCallback onTap;

  const _ActionChip({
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
      return Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: isLoading ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: isLoading
                    ? [
                  SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                ]
                    : [
                  Icon(icon, size: 16, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Outlined chip
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: isLoading ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: isLoading
                  ? [
                SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                )
              ]
                  : [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ========== CUSTOM CLIPPER ==========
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





























