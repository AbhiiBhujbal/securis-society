import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../api/api_client.dart';
import '../../utils/helpers.dart';
import '../../models/guard_model.dart';

// ─── Colour palette ──────────────────────────────────────────────
class GuardColors {
  static const Color primary = Color(0xFF6C2BD9);
  static const Color secondary = Color(0xFFE94057);
  static const Color tertiary = Color(0xFFF27121);
  static const Color accent = Color(0xFF00D2FF);
  static const Color background = Color(0xFFF8F9FE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
  );
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white, Color(0xFFF8F9FE)],
  );
}

class GuardScreen extends StatefulWidget {
  const GuardScreen({super.key});

  @override
  State<GuardScreen> createState() => _GuardScreenState();
}

class _GuardScreenState extends State<GuardScreen> {
  // ─── State ──────────────────────────────────────────────────────
  List<Guard> _guards = [];
  bool _isLoading = false;
  bool _isSaving = false;
  bool _visible = false;

  // Form flags
  bool _isForm = false;
  bool _isEdit = false;
  Guard? _editingGuard;

  // Form controllers
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _shiftCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _status = 'active';
  File? _photoFile;
  bool _obscureText = true;

  // ─── Lifecycle ──────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _fetchGuards();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _shiftCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // ─── CRUD (unchanged) ──────────────────────────────────────────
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
      final response = await ApiClient.post('committee/guards', body: body);
      if (response['success'] == true) {
        final guardId = response['data']['guard_id'];
        await _fetchGuardDetails(guardId);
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

  Future<void> _deleteGuard(int id) async {
    final removedGuard = _guards.firstWhere((g) => g.id == id);
    setState(() {
      _guards.removeWhere((g) => g.id == id);
    });
    try {
      final response = await ApiClient.delete('committee/guards/$id');
      if (response['success'] == true) {
        AppHelpers.showSuccess('Guard deleted successfully');
      } else {
        setState(() {
          _guards.insert(0, removedGuard);
        });
        AppHelpers.showError(response['message'] ?? 'Delete failed');
      }
    } catch (e) {
      setState(() {
        _guards.insert(0, removedGuard);
      });
      AppHelpers.showError('Error deleting guard: ${e.toString()}');
    }
  }

  Future<void> _deactivateGuard(int id) async {
    setState(() => _isSaving = true);
    try {
      final response = await ApiClient.put('committee/guards/$id/deactivate');
      if (response['success'] == true) {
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

  // ─── Form helpers ──────────────────────────────────────────────
  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _photoFile = File(picked.path));
  }

  void _showForm({Guard? guard}) {
    _isEdit = guard != null;
    _editingGuard = guard;
    _nameCtrl.text = guard?.name ?? '';
    _emailCtrl.text = guard?.email ?? '';
    _phoneCtrl.text = guard?.phone ?? '';
    _addressCtrl.text = guard?.address ?? '';
    _shiftCtrl.text = guard?.shiftId ?? '';
    _status = guard?.status ?? 'active';
    _passwordCtrl.clear();
    _photoFile = null;
    _obscureText = true;
    setState(() => _isForm = true);
  }

  void _submitForm() {
    if (!_formKey.currentState!.validate()) return;
    final guard = Guard(
      id: _editingGuard?.id,
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      shiftId: _shiftCtrl.text.trim(),
      status: _status,
      guardId: _editingGuard?.guardId ?? '',
      societyId: _editingGuard?.societyId ?? '',
      createdAt: _editingGuard?.createdAt ?? DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
      photo: _photoFile?.path,
    );
    final password = _passwordCtrl.text.trim().isEmpty ? null : _passwordCtrl.text.trim();
    if (_isEdit) {
      _updateGuard(guard, photoFile: _photoFile, newPassword: password);
      if (_status == 'inactive') _deactivateGuard(guard.id!);
    } else {
      _addGuard(guard, photoFile: _photoFile, password: password);
    }
    setState(() => _isForm = false);
    _fetchGuards();
  }

  // ─── UI ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GuardColors.background,
      appBar: AppBar(
        title: Text(_isForm ? (_isEdit ? 'Edit Guard' : 'Add Guard') : 'Committee Guard'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: GuardColors.headerGradient,
          ),
        ),
        foregroundColor: Colors.white,
        actions: _isForm
            ? [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => setState(() => _isForm = false),
          ),
        ]
            : [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: _isLoading ? null : () => _showForm(),
          ),
        ],
      ),
      body: _isForm ? _buildForm() : _buildList(),
      floatingActionButton: _isForm
          ? null
          : TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.8, end: 1.0),
        duration: const Duration(milliseconds: 500),
        curve: Curves.elasticOut,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: FloatingActionButton(
              onPressed: _isLoading ? null : () => _showForm(),
              backgroundColor: GuardColors.accent,
              child: const Icon(Icons.add, color: Colors.white),
            ),
          );
        },
      ),
    );
  }

  // ─── List view ──────────────────────────────────────────────────
  Widget _buildList() {
    if (_isLoading && _guards.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _fetchGuards,
      color: GuardColors.primary,
      child: AnimatedOpacity(
        opacity: _visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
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
          Icon(Icons.security, size: 80, color: GuardColors.textHint),
          const SizedBox(height: 16),
          Text(
            'No guards added yet',
            style: TextStyle(fontSize: 16, color: GuardColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the + button to add a guard',
            style: TextStyle(fontSize: 13, color: GuardColors.textHint),
          ),
        ],
      ),
    );
  }

  Widget _buildGuardCard(Guard guard) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: GestureDetector(
            onTap: () => _showDetailBottomSheet(guard),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                gradient: GuardColors.cardGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: GuardColors.textHint.withOpacity(0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: GuardColors.textHint.withOpacity(0.2),
                      backgroundImage: guard.photo != null && guard.photo!.isNotEmpty
                          ? NetworkImage(guard.photo!) as ImageProvider
                          : null,
                      child: guard.photo == null || guard.photo!.isEmpty
                          ? Text(
                        guard.name[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: GuardColors.textPrimary,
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
                                color: GuardColors.textPrimary,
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
          ),
        );
      },
    );
  }

  // ─── Detail Bottom Sheet ──────────────────────────────────────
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
                      color: GuardColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: GuardColors.textHint.withOpacity(0.15),
                    backgroundImage: guard.photo != null && guard.photo!.isNotEmpty
                        ? NetworkImage(guard.photo!) as ImageProvider
                        : null,
                    child: guard.photo == null || guard.photo!.isEmpty
                        ? Icon(Icons.person, size: 50, color: GuardColors.textHint)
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showForm(guard: guard);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GuardColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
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
                        backgroundColor: GuardColors.error,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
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
                color: GuardColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : '—',
              style: TextStyle(
                fontSize: 14,
                color: GuardColors.textPrimary,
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
      default:
        return Colors.grey;
    }
  }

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
            style: TextButton.styleFrom(foregroundColor: GuardColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  // ─── Form view ──────────────────────────────────────────────────
  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: GuardColors.cardGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: GuardColors.textHint.withOpacity(0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── Photo ──────────────────────────────────────────
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: GuardColors.textHint.withOpacity(0.15),
                      backgroundImage: _photoFile != null
                          ? FileImage(_photoFile!) as ImageProvider
                          : (_editingGuard?.photo != null && _editingGuard!.photo!.isNotEmpty
                          ? NetworkImage(_editingGuard!.photo!)
                          : null),
                      child: _photoFile == null && (_editingGuard?.photo == null || _editingGuard!.photo!.isEmpty)
                          ? Icon(Icons.person, size: 50, color: GuardColors.textHint)
                          : null,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _pickPhoto,
                      style: TextButton.styleFrom(
                        foregroundColor: GuardColors.primary,
                      ),
                      child: const Text('Choose Photo'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ─── Name ──────────────────────────────────────────
              _buildTextField(_nameCtrl, 'Full Name *', true),
              _buildTextField(_emailCtrl, 'Email *', true),
              _buildTextField(_phoneCtrl, 'Phone *', true),
              _buildTextField(_addressCtrl, 'Address *', true),
              _buildTextField(_shiftCtrl, 'Shift ID (optional)', false),

              // ─── Status ────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String>(
                  value: _status,
                  decoration: InputDecoration(
                    labelText: 'Status',
                    filled: true,
                    fillColor: GuardColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                  ],
                  onChanged: (val) => setState(() => _status = val!),
                ),
              ),

              // ─── Password ──────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscureText,
                  decoration: InputDecoration(
                    labelText: _isEdit
                        ? 'New Password (leave blank to keep)'
                        : 'Password *',
                    hintText: _isEdit ? 'Enter new password' : 'Enter password',
                    filled: true,
                    fillColor: GuardColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureText ? Icons.visibility_off : Icons.visibility,
                        color: GuardColors.textHint,
                      ),
                      onPressed: () => setState(() => _obscureText = !_obscureText),
                    ),
                  ),
                  validator: (v) {
                    if (!_isEdit && (v == null || v.isEmpty)) {
                      return 'Password is required';
                    }
                    return null;
                  },
                ),
              ),

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GuardColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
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
                      : Text(_isEdit ? 'Update Guard' : 'Add Guard'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, bool required) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: GuardColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        validator: (v) {
          if (required && (v == null || v.isEmpty)) {
            return 'This field is required';
          }
          return null;
        },
      ),
    );
  }
}








