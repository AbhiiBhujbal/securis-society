import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../models/guard_model.dart';

class GuardScreen extends StatefulWidget {
  const GuardScreen({super.key});

  @override
  State<GuardScreen> createState() => _GuardScreenState();
}

class _GuardScreenState extends State<GuardScreen> {
  List<Guard> _guards = [];
  final Set<int> _selectedIds = {};
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _fetchGuards();
  }

  //  FETCH all guards
  Future<void> _fetchGuards() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/guards');
      if (response['success'] == true) {
        final List data = response['data'] ?? [];
        setState(() {
          _guards = data.map((e) => Guard.fromJson(e)).toList();
        });
      } else {
        AppHelpers.showError(response['message'] ?? 'Failed to load guards');
      }
    } catch (e) {
      AppHelpers.showError('Error loading guards: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  //  ADD new guard
  Future<void> _addGuard(Guard guard, {File? photoFile, String? password}) async {
    setState(() => _isSaving = true);
    try {
      final body = {
        'name': guard.name,
        'email': guard.email,
        'phone': guard.phone,
        'address': guard.address,
        'shift_id': guard.shiftId.isNotEmpty ? int.tryParse(guard.shiftId) ?? guard.shiftId : null,
        'status': guard.status,
        'password': password ?? 'Guard@123',
      };
      final response = await ApiClient.post(
        'committee/guards',
        body: body,
      );
      if (response['success'] == true) {
        final guardId = response['data']['guard_id'];
        await _fetchGuardDetails(guardId);

        setState(() {
          final index = _guards.indexWhere((g) => g.id == guardId);
          if (index != -1) {
            final old = _guards[index];
            _guards[index] = Guard(
              id: old.id,
              name: old.name,
              email: old.email,
              phone: old.phone,
              address: old.address,
              shiftId: old.shiftId,
              status: guard.status,
              guardId: old.guardId,
              societyId: old.societyId,
              createdAt: old.createdAt,
              updatedAt: old.updatedAt,
              photo: old.photo,
            );
          }
        });

        AppHelpers.showSuccess('Guard added successfully');
      } else {
        AppHelpers.showError(response['message'] ?? 'Add failed');
      }
    } catch (e) {
      AppHelpers.showError('Error adding guard: ${e.toString()}');
    } finally {
      setState(() => _isSaving = false);
    }
  }

  //  FETCH single guard details
  Future<void> _fetchGuardDetails(int guardId) async {
    try {
      final response = await ApiClient.get('committee/guards/$guardId');
      if (response['success'] == true) {
        final newGuard = Guard.fromJson(response['data']);
        setState(() {
          _guards.insert(0, newGuard);
        });
      }
    } catch (e) {
      // silent
    }
  }

  // UPDATE guard
  Future<void> _updateGuard(Guard guard, {File? photoFile, String? newPassword}) async {
    setState(() => _isSaving = true);
    try {
      final body = {
        'name': guard.name,
        'email': guard.email,
        'phone': guard.phone,
        'address': guard.address,
        'shift_id': guard.shiftId.isNotEmpty ? int.tryParse(guard.shiftId) ?? guard.shiftId : null,
        'status': guard.status,
      };
      if (newPassword != null && newPassword.isNotEmpty) {
        body['password'] = newPassword;
      }
      final response = await ApiClient.put(
        'committee/guards/${guard.id}/activate',
        body: body,
      );
      if (response['success'] == true) {
        await _fetchAndUpdateGuard(guard.id!);

        setState(() {
          final index = _guards.indexWhere((g) => g.id == guard.id);
          if (index != -1) {
            final old = _guards[index];
            _guards[index] = Guard(
              id: old.id,
              name: old.name,
              email: old.email,
              phone: old.phone,
              address: old.address,
              shiftId: old.shiftId,
              status: guard.status,
              guardId: old.guardId,
              societyId: old.societyId,
              createdAt: old.createdAt,
              updatedAt: old.updatedAt,
              photo: old.photo,
            );
          }
        });

        AppHelpers.showSuccess('Guard updated successfully');
      } else {
        AppHelpers.showError(response['message'] ?? 'Update failed');
      }
    } catch (e) {
      AppHelpers.showError('Error updating guard: ${e.toString()}');
    } finally {
      setState(() => _isSaving = false);
    }
  }

  //  Fetch and update single guard in list
  Future<void> _fetchAndUpdateGuard(int guardId) async {
    try {
      final response = await ApiClient.get('committee/guards/$guardId');
      if (response['success'] == true) {
        final updated = Guard.fromJson(response['data']);
        setState(() {
          final index = _guards.indexWhere((g) => g.id == guardId);
          if (index != -1) _guards[index] = updated;
        });
      }
    } catch (e) {
      // silent
    }
  }

  //  DELETE guard (permanent)
  Future<void> _deleteGuard(int id) async {
    // Optimistic removal: remove from list immediately
    final removedGuard = _guards.firstWhere((g) => g.id == id);
    setState(() {
      _guards.removeWhere((g) => g.id == id);
    });

    try {
      final response = await ApiClient.delete('committee/guards/$id');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Guard deleted successfully');
      } else {
        // Rollback if deletion fails
        setState(() {
          _guards.insert(0, removedGuard);
        });
        AppHelpers.showError(response['message'] ?? 'Delete failed');
      }
    } catch (e) {
      // Rollback on exception
      setState(() {
        _guards.insert(0, removedGuard);
      });
      AppHelpers.showError('Error deleting guard: ${e.toString()}');
    }
  }

  //  DEACTIVATE guard (called automatically when status is inactive) ──
  Future<void> _deactivateGuard(int id) async {
    setState(() => _isSaving = true);
    try {
      final response = await ApiClient.put('committee/guards/$id/deactivate');
      if (response['success'] == true) {
        // Refresh the guard data to reflect the new status
        await _fetchAndUpdateGuard(id);
        AppHelpers.showSuccess('Guard deactivated successfully');
      } else {
        AppHelpers.showError(response['message'] ?? 'Deactivation failed');
      }
    } catch (e) {
      AppHelpers.showError('Error deactivating guard: ${e.toString()}');
    } finally {
      setState(() => _isSaving = false);
    }
  }

  //  Build
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Committee Guard',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: _isLoading ? null : () => _showAddEditBottomSheet(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isLoading ? null : () => _showAddEditBottomSheet(),
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading && _guards.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _fetchGuards,
        color: AppColors.accent,
        child: _guards.isEmpty
            ? _buildEmptyState()
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _guards.length,
          itemBuilder: (context, index) {
            final guard = _guards[index];
            return _buildGuardCard(guard);
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.security, size: 80, color: AppColors.textHint),
          const SizedBox(height: 16),
          Text(
            'No guards added yet',
            style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the + button to add a guard',
            style: TextStyle(fontSize: 13, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }

  //  Guard Card
  Widget _buildGuardCard(Guard guard) {
    return GestureDetector(
      onTap: () => _showDetailBottomSheet(guard),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.textHint.withOpacity(0.2),
                backgroundImage: guard.photo != null && guard.photo!.isNotEmpty
                    ? NetworkImage(guard.photo!) as ImageProvider
                    : null,
                child: guard.photo == null || guard.photo!.isEmpty
                    ? Text(
                  guard.name[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        guard.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(guard.status),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        guard.status,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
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

  // ─── Detail Bottom Sheet ─────────────────────────────
  void _showDetailBottomSheet(Guard guard) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            left: 24,
            right: 24,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Text(
                    'Guard Details',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: AppColors.textHint.withOpacity(0.15),
                    backgroundImage: guard.photo != null && guard.photo!.isNotEmpty
                        ? NetworkImage(guard.photo!) as ImageProvider
                        : null,
                    child: guard.photo == null || guard.photo!.isEmpty
                        ? Icon(Icons.person, size: 50, color: AppColors.textHint)
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                _buildDetailRow('Guard ID', guard.guardId),
                _buildDetailRow('Society ID', guard.societyId),
                _buildDetailRow('Name', guard.name),
                _buildDetailRow('Email', guard.email),
                _buildDetailRow('Phone', guard.phone),
                _buildDetailRow('Address', guard.address),
                _buildDetailRow('Shift ID', guard.shiftId),
                _buildDetailRow('Status', guard.status),
                _buildDetailRow('Created At', AppHelpers.formatDate(guard.createdAt)),
                _buildDetailRow('Updated At', AppHelpers.formatDate(guard.updatedAt)),
                const SizedBox(height: 20),
                // Action buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showAddEditBottomSheet(guard: guard);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit'),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _confirmDelete(guard.id!);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.delete),
                      label: const Text('Delete'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : '—',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.green;
      case 'inactive':
        return Colors.red;
      case 'on leave':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  //  Photo Picker
  Future<File?> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) return File(picked.path);
    return null;
  }

  // ─── Add/Edit Bottom Sheet (with Status Dropdown) ──
  void _showAddEditBottomSheet({Guard? guard}) {
    final bool isEdit = guard != null;

    final nameCtrl = TextEditingController(text: guard?.name ?? '');
    final emailCtrl = TextEditingController(text: guard?.email ?? '');
    final phoneCtrl = TextEditingController(text: guard?.phone ?? '');
    final addressCtrl = TextEditingController(text: guard?.address ?? '');
    final shiftCtrl = TextEditingController(text: guard?.shiftId ?? '');
    String? selectedStatus = guard?.status ?? 'active';
    final passwordCtrl = TextEditingController();
    File? _tempPhoto;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (context) {
        bool obscureText = true; // persistent for eye toggle

        return StatefulBuilder(
          builder: (context, setStateModal) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 24,
                right: 24,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        isEdit ? 'Edit Guard' : 'Add Guard',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 44,
                            backgroundColor: AppColors.textHint.withOpacity(0.15),
                            backgroundImage: _tempPhoto != null
                                ? FileImage(_tempPhoto!) as ImageProvider
                                : null,
                            child: _tempPhoto == null
                                ? Icon(Icons.person, size: 44, color: AppColors.textHint)
                                : null,
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () async {
                              final file = await _pickPhoto();
                              if (file != null) setStateModal(() => _tempPhoto = file);
                            },
                            style: TextButton.styleFrom(
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Add Photo',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(nameCtrl, 'Full Name *'),
                    _buildTextField(emailCtrl, 'Email *'),
                    _buildTextField(phoneCtrl, 'Phone *'),
                    _buildTextField(addressCtrl, 'Address *'),
                    _buildTextField(shiftCtrl, 'Shift ID (optional)'),

                    // ─── STATUS DROPDOWN ──
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownButtonFormField<String>(
                        value: selectedStatus,
                        decoration: InputDecoration(
                          labelText: 'Status',
                          labelStyle: const TextStyle(color: AppColors.textSecondary),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'active', child: Text('Active')),
                          DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                          DropdownMenuItem(value: 'on leave', child: Text('On Leave')),
                        ],
                        onChanged: (String? newValue) {
                          setStateModal(() {
                            selectedStatus = newValue;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please select a status';
                          }
                          return null;
                        },
                      ),
                    ),

                    //  Password field with eye icon
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextField(
                        controller: passwordCtrl,
                        obscureText: obscureText,
                        decoration: InputDecoration(
                          labelText: isEdit
                              ? 'New Password (leave blank to keep)'
                              : 'Password *',
                          hintText: isEdit ? 'Enter new password' : 'Enter password',
                          labelStyle: const TextStyle(color: AppColors.textSecondary),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureText ? Icons.visibility_off : Icons.visibility,
                              color: AppColors.textHint,
                            ),
                            onPressed: () {
                              setStateModal(() {
                                obscureText = !obscureText;
                              });
                            },
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                          ),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _isSaving
                              ? null
                              : () async {
                            final now = DateTime.now().toIso8601String();
                            if (isEdit) {
                              final updatedGuard = Guard(
                                id: guard!.id,
                                name: nameCtrl.text.trim(),
                                email: emailCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                address: addressCtrl.text.trim(),
                                shiftId: shiftCtrl.text.trim(),
                                status: selectedStatus ?? 'active',
                                guardId: guard.guardId,
                                societyId: guard.societyId,
                                createdAt: guard.createdAt,
                                updatedAt: now,
                                photo: _tempPhoto?.path ?? guard.photo,
                              );
                              final newPwd = passwordCtrl.text.trim();
                              // First, update all fields using the general update endpoint
                              await _updateGuard(
                                updatedGuard,
                                photoFile: _tempPhoto,
                                newPassword: newPwd.isNotEmpty ? newPwd : null,
                              );
                              // If the new status is 'inactive', also call the deactivate endpoint
                              if (selectedStatus == 'inactive') {
                                await _deactivateGuard(guard.id!);
                              }
                            } else {
                              final newGuard = Guard(
                                id: DateTime.now().millisecondsSinceEpoch,
                                name: nameCtrl.text.trim(),
                                email: emailCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                address: addressCtrl.text.trim(),
                                shiftId: shiftCtrl.text.trim(),
                                status: selectedStatus ?? 'active',
                                guardId: 'Auto-generated by server',
                                societyId: 'Auto-generated by server',
                                createdAt: now,
                                updatedAt: now,
                                photo: _tempPhoto?.path,
                              );
                              await _addGuard(
                                newGuard,
                                photoFile: _tempPhoto,
                                password: passwordCtrl.text.trim(),
                              );
                            }
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : Text(isEdit ? 'Update' : 'Add'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTextField(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textSecondary),
          filled: true,
          fillColor: AppColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // Delete Confirmation Dialog
  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Guard'),
        content: const Text('Are you sure you want to permanently delete this guard? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteGuard(id);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}