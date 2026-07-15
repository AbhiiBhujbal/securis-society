import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:securis_committee/screens/vendors/vendor_detail_screen.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';


class VendorListScreen extends StatefulWidget {
  const VendorListScreen({super.key});

  @override
  State<VendorListScreen> createState() => _VendorListScreenState();
}

class _VendorListScreenState extends State<VendorListScreen> {
  bool _isLoading = true;
  List<dynamic> _vendors = [];
  final _searchController = TextEditingController();
  List<dynamic> _filtered = [];

  @override
  void initState() {
    super.initState();
    _loadVendors();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadVendors() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.get('committee/vendors');
      setState(() {
        _vendors = response['data'] ?? [];
        _filtered = _vendors;
      });
    } catch (e) {
      AppHelpers.showError('Failed to load vendors');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterVendors(String query) {
    setState(() {
      if (query.isEmpty) {
        _filtered = _vendors;
      } else {
        final q = query.toLowerCase();
        _filtered = _vendors.where((v) {
          return (v['name'] ?? '').toString().toLowerCase().contains(q) ||
              (v['service_type'] ?? '').toString().toLowerCase().contains(q);
        }).toList();
      }
    });
  }

  void _showAddVendorDialog({Map<String, dynamic>? vendor}) {
    final nameCtrl = TextEditingController(text: vendor?['name'] ?? '');
    final phoneCtrl = TextEditingController(text: vendor?['phone'] ?? '');
    final serviceCtrl =
        TextEditingController(text: vendor?['service_type'] ?? '');
    final companyCtrl = TextEditingController(text: vendor?['company'] ?? '');
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      AlertDialog(
        title: Text(vendor == null ? 'Add Vendor' : 'Edit Vendor'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Name', border: OutlineInputBorder()),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                      labelText: 'Phone', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: serviceCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Service Type', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: companyCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Company', border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Get.back();
              try {
                final body = {
                  'name': nameCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'service_type': serviceCtrl.text.trim(),
                  'company': companyCtrl.text.trim(),
                };
                // final response = vendor != null
                //     ? await ApiClient.post(
                //         'committee/vendors/${vendor['id']}', body: body)

                final response = vendor != null
                    ? await ApiClient.put(
                  'committee/vendors/${vendor['id']}',
                  body: body,
                )
                    : await ApiClient.post(
                  'committee/vendors',
                  body: body,
                );
                    // : await ApiClient.post('committee/vendors', body: body);
                if (response['success'] == true) {
                  AppHelpers.showSuccess('Vendor saved');
                  _loadVendors();
                }
              } catch (_) {
                AppHelpers.showError('Failed to save vendor');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Vendors'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddVendorDialog(),
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search vendors...',
                hintStyle: const TextStyle(color: AppColors.textHint),
                prefixIcon:
                    const Icon(Icons.search, color: AppColors.textHint),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onChanged: _filterVendors,
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.storefront,
                                size: 56, color: AppColors.textHint),
                            SizedBox(height: 12),
                            Text('No vendors found',
                                style:
                                    TextStyle(color: AppColors.textSecondary)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadVendors,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) =>
                              _buildVendorTile(_filtered[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildVendorTile(Map<String, dynamic> vendor) {
    return GestureDetector(
      onTap: () {
        Get.to(
              () => const VendorDetailScreen(),
          arguments: vendor,
        );
      },
      // onTap: () => Get.toNamed('/vendor-detail', arguments: vendor),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.accent.withOpacity(0.12),
              child: Text(
                (vendor['name'] ?? 'V')[0].toUpperCase(),
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(vendor['name'] ?? '',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 3),
                  Text(
                    '${vendor['service_type'] ?? ''} ${vendor['company'] != null ? '- ${vendor['company']}' : ''}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              color: AppColors.textSecondary,
              onPressed: () => _showAddVendorDialog(vendor: vendor),
            ),
          ],
        ),
      ),
    );
  }
}
