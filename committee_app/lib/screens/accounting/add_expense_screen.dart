import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String _category = 'maintenance';
  String? _vendorId;
  bool _isLoading = false;
  bool _isLoadingVendors = true;
  List<dynamic> _vendors = [];
  DateTime _selectedDate = DateTime.now();
  bool _visible = false;

  final List<String> _categories = [
    'maintenance', 'utilities', 'salary', 'repairs', 'security', 'other'
  ];

  @override
  void initState() {
    super.initState();
    _loadVendors();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadVendors() async {
    try {
      final response = await ApiClient.get('accounting/vendors');
      setState(() {
        _vendors = response['data'] ?? [];
        _isLoadingVendors = false;
      });
    } catch (_) {
      setState(() => _isLoadingVendors = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final dateStr = _selectedDate.toIso8601String().split('T')[0];
      final response = await ApiClient.post('accounting/expenses', body: {
        'title': _titleController.text.trim(),
        'amount': double.tryParse(_amountController.text) ?? 0,
        'category': _category,
        'vendor_id': _vendorId,
        'expense_date': dateStr,
        'notes': _notesController.text.trim(),
      });
      if (response['success'] == true) {
        Get.snackbar(
          'Success',
          'Expense added successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
        Get.offNamed('/expenses');
      } else {
        Get.snackbar('Error', response['message'] ?? 'Failed to add');
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to add expense');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Add Expense'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6C2BD9), Color(0xFFE94057)],
            ),
          ),
        ),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: AnimatedOpacity(
          opacity: _visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          child: Form(
            key: _formKey,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.9, end: 1.0),
              duration: const Duration(milliseconds: 400),
              curve: Curves.elasticOut,
              builder: (context, scale, child) {
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.textHint.withOpacity(0.15),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ─── Category chips ──────────────────────────
                        const Text(
                          'Category',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _categories.map((c) {
                            final selected = _category == c;
                            return GestureDetector(
                              onTap: () => setState(() => _category = c),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: selected
                                      ? const LinearGradient(
                                    colors: [AppColors.primary, AppColors.secondary],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                      : const LinearGradient(
                                    colors: [AppColors.background, AppColors.background],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected ? AppColors.primary : AppColors.divider,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  _capitalize(c),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: selected ? Colors.white : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),

                        // ─── Title ──────────────────────────────────
                        TextFormField(
                          controller: _titleController,
                          decoration: InputDecoration(
                            labelText: 'Expense Title',
                            filled: true,
                            fillColor: AppColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                          validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // ─── Amount ──────────────────────────────────
                        TextFormField(
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Amount',
                            prefixText: '₹ ',
                            filled: true,
                            fillColor: AppColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Required';
                            if (double.tryParse(v) == null) return 'Invalid amount';
                            return null;
                          },
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // ─── Date picker ─────────────────────────────
                        GestureDetector(
                          onTap: _pickDate,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.divider,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today,
                                    size: 18, color: AppColors.textSecondary),
                                const SizedBox(width: 10),
                                Text(
                                  '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // ─── Vendor (optional) ────────────────────────
                        if (!_isLoadingVendors && _vendors.isNotEmpty)
                          DropdownButtonFormField<String>(
                            value: _vendorId,
                            decoration: InputDecoration(
                              labelText: 'Vendor (optional)',
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 4),
                            ),
                            items: _vendors
                                .map((v) => DropdownMenuItem<String>(
                              value: v['id'].toString(),
                              child: Text(v['name'] ?? ''),
                            ))
                                .toList(),
                            onChanged: (v) => setState(() => _vendorId = v),
                          ),
                        const SizedBox(height: 14),

                        // ─── Notes ────────────────────────────────────
                        TextFormField(
                          controller: _notesController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Notes / Receipt Info',
                            alignLabelWithHint: true,
                            filled: true,
                            fillColor: AppColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ─── Submit button (colour changed to accent) ──
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _isLoading ? null : _saveExpense,
                            icon: _isLoading
                                ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.save),
                            label: Text(_isLoading ? 'Saving...' : 'Add Expense'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent, // ✅ colour changed
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}












// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import '../../api/api_client.dart';
// import '../../utils/helpers.dart';
//
// class AddExpenseScreen extends StatefulWidget {
//   const AddExpenseScreen({super.key});
//
//   @override
//   State<AddExpenseScreen> createState() => _AddExpenseScreenState();
// }
//
// class _AddExpenseScreenState extends State<AddExpenseScreen> {
//   final _formKey = GlobalKey<FormState>();
//   final _titleController = TextEditingController();
//   final _amountController = TextEditingController();
//   final _notesController = TextEditingController();
//   String _category = 'maintenance';
//   String? _vendorId;
//   bool _isLoading = false;
//   bool _isLoadingVendors = true;
//   List<dynamic> _vendors = [];
//   DateTime _selectedDate = DateTime.now();
//
//
//   final List<String> _categories = [
//     'maintenance', 'utilities', 'salary', 'repairs', 'security', 'other'
//   ];
//
//   @override
//   void initState() {
//     super.initState();
//     _loadVendors();
//   }
//
//   @override
//   void dispose() {
//     _titleController.dispose();
//     _amountController.dispose();
//     _notesController.dispose();
//     super.dispose();
//   }
//
//   //
//   Future<void> _loadVendors() async {
//     try {
//       final response = await ApiClient.get('accounting/vendors');
//       setState(() {
//         _vendors = response['data'] ?? [];
//         _isLoadingVendors = false;
//       });
//     } catch (_) {
//       setState(() => _isLoadingVendors = false);
//     }
//   }
//
//   Future<void> _pickDate() async {
//     final picked = await showDatePicker(
//       context: context,
//       initialDate: _selectedDate,
//       firstDate: DateTime.now().subtract(const Duration(days: 365)),
//       lastDate: DateTime.now(),
//     );
//     if (picked != null) setState(() => _selectedDate = picked);
//   }
//
//   //
//   Future<void> _saveExpense() async {
//     if (!_formKey.currentState!.validate()) return;
//     setState(() => _isLoading = true);
//     try {
//       // Format date as YYYY-MM-DD
//       final dateStr = _selectedDate.toIso8601String().split('T')[0];
//
//       final response = await ApiClient.post('accounting/expenses', body: {
//         'title': _titleController.text.trim(),
//         'amount': double.tryParse(_amountController.text) ?? 0,
//         'category': _category,
//         'vendor_id': _vendorId,
//
//         'expense_date': dateStr,
//         'notes': _notesController.text.trim(),
//       });
//       if (response['success'] == true) {
//         Get.snackbar('Success', 'Expense added successfully');
//
//         Get.offNamed('/expenses'); // Navigate to Expense List
//       } else {
//         Get.snackbar('Error', response['message'] ?? 'Failed to add');
//       }
//     } catch (e) {
//       Get.snackbar('Error', 'Failed to add expense');
//     } finally {
//       setState(() => _isLoading = false);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,
//       appBar: AppBar(
//         title: const Text('Add Expense'),
//         backgroundColor: Colors.blue.shade700,
//         foregroundColor: Colors.white,
//         elevation: 0,
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(16),
//         child: Form(
//           key: _formKey,
//           child: Container(
//             padding: const EdgeInsets.all(20),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(16),
//               boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 8)],
//             ),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Category chips
//                 const Text('Category',
//                     style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.black87)),
//                 const SizedBox(height: 8),
//                 Wrap(
//                   spacing: 8,
//                   runSpacing: 8,
//                   children: _categories.map((c) {
//                     final selected = _category == c;
//                     return GestureDetector(
//                       onTap: () => setState(() => _category = c),
//                       child: Container(
//                         padding: const EdgeInsets.symmetric(
//                             horizontal: 14, vertical: 8),
//                         decoration: BoxDecoration(
//                           color: selected
//                               ? Colors.blue.shade700
//                               : Colors.grey.shade200,
//                           borderRadius: BorderRadius.circular(20),
//                         ),
//                         child: Text(
//                           c.capitalizeFirst ?? c,
//                           style: TextStyle(
//                             fontSize: 12,
//                             fontWeight: FontWeight.w600,
//                             color: selected
//                                 ? Colors.white
//                                 : Colors.grey.shade700,
//                           ),
//                         ),
//                       ),
//                     );
//                   }).toList(),
//                 ),
//                 const SizedBox(height: 16),
//                 // Title
//                 TextFormField(
//                   controller: _titleController,
//                   decoration: InputDecoration(
//                     labelText: 'Expense Title',
//                     filled: true,
//                     fillColor: Colors.grey.shade50,
//                     border: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(12),
//                       borderSide: BorderSide.none,
//                     ),
//                   ),
//                   validator: (v) =>
//                   v == null || v.isEmpty ? 'Required' : null,
//                 ),
//                 const SizedBox(height: 14),
//                 // Amount
//                 TextFormField(
//                   controller: _amountController,
//                   keyboardType: TextInputType.number,
//                   decoration: InputDecoration(
//                     labelText: 'Amount',
//                     prefixText: '₹ ',
//                     filled: true,
//                     fillColor: Colors.grey.shade50,
//                     border: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(12),
//                       borderSide: BorderSide.none,
//                     ),
//                   ),
//                   validator: (v) {
//                     if (v == null || v.isEmpty) return 'Required';
//                     if (double.tryParse(v) == null) return 'Invalid amount';
//                     return null;
//                   },
//                 ),
//                 const SizedBox(height: 14),
//                 // Date picker
//                 GestureDetector(
//                   onTap: _pickDate,
//                   child: Container(
//                     width: double.infinity,
//                     padding: const EdgeInsets.all(14),
//                     decoration: BoxDecoration(
//                       color: Colors.grey.shade50,
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Row(
//                       children: [
//                         const Icon(Icons.calendar_today,
//                             size: 18, color: Colors.grey),
//                         const SizedBox(width: 10),
//                         Text(
//                           '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
//                           style: const TextStyle(
//                             fontSize: 14,
//                             fontWeight: FontWeight.w600,
//                             color: Colors.black87,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 14),
//                 // Vendor (optional) – agar vendors list empty hai toh skip karein
//                 if (!_isLoadingVendors && _vendors.isNotEmpty)
//                   DropdownButtonFormField<String>(
//                     value: _vendorId,
//                     decoration: InputDecoration(
//                       labelText: 'Vendor (optional)',
//                       filled: true,
//                       fillColor: Colors.grey.shade50,
//                       border: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(12),
//                         borderSide: BorderSide.none,
//                       ),
//                     ),
//                     items: _vendors
//                         .map((v) => DropdownMenuItem<String>(
//                       value: v['id'].toString(),
//                       child: Text(v['name'] ?? ''),
//                     ))
//                         .toList(),
//                     onChanged: (v) => setState(() => _vendorId = v),
//                   ),
//                 const SizedBox(height: 14),
//                 // Notes
//                 TextFormField(
//                   controller: _notesController,
//                   maxLines: 3,
//                   decoration: InputDecoration(
//                     labelText: 'Notes / Receipt Info',
//                     alignLabelWithHint: true,
//                     filled: true,
//                     fillColor: Colors.grey.shade50,
//                     border: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(12),
//                       borderSide: BorderSide.none,
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 24),
//                 SizedBox(
//                   width: double.infinity,
//                   height: 52,
//                   child: ElevatedButton.icon(
//                     onPressed: _isLoading ? null : _saveExpense,
//                     icon: _isLoading
//                         ? const SizedBox(
//                         width: 20,
//                         height: 20,
//                         child: CircularProgressIndicator(
//                             strokeWidth: 2, color: Colors.white))
//                         : const Icon(Icons.save),
//                     label: Text(_isLoading ? 'Saving...' : 'Add Expense'),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.blue.shade700,
//                       foregroundColor: Colors.white,
//                       shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(12)),
//                       elevation: 0,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }