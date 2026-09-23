import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import 'post_carpool_screen.dart';

class CarpoolScreen extends StatefulWidget {
  const CarpoolScreen({super.key});

  @override
  State<CarpoolScreen> createState() => _CarpoolScreenState();
}

class _CarpoolScreenState extends State<CarpoolScreen> {
  final isLoading = true.obs;
  final carpools = <Map<String, dynamic>>[].obs;
  final selectedFilter = 'all'.obs;

  final List<Map<String, String>> filters = const [
    {'label': 'All', 'value': 'all'},
    {'label': 'Offers', 'value': 'offer'},
    {'label': 'Requests', 'value': 'request'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchCarpools();
  }

  Future<void> _fetchCarpools() async {
    isLoading.value = true;
    final params = <String, String>{};
    if (selectedFilter.value != 'all') {
      params['type'] = selectedFilter.value;
    }
    final response = await ApiClient.get('marketplace/carpool', params: params);
    if (response['success'] == true) {
      carpools.value = List<Map<String, dynamic>>.from(response['data']);
    }
    isLoading.value = false;
  }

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
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Get.back(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Carpool',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '🚗 Share rides with neighbours',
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

          // ---- Filter Chips (capsule style) ----
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.divider, width: 1),
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Obx(() => Row(
                children: filters.map((filter) {
                  final isSelected = selectedFilter.value == filter['value'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter['label']!),
                      selected: isSelected,
                      onSelected: (_) {
                        selectedFilter.value = filter['value']!;
                        _fetchCarpools();
                      },
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                        side: BorderSide(
                          color: isSelected ? AppColors.primary : AppColors.divider,
                          width: 1,
                        ),
                      ),
                      shadowColor: isSelected ? AppColors.primary.withOpacity(0.3) : null,
                      elevation: isSelected ? 4 : 0,
                    ),
                  );
                }).toList(),
              )),
            ),
          ),

          // ---- Carpool List ----
          Expanded(
            child: Obx(() {
              if (isLoading.value && carpools.isEmpty) {
                return const LoadingWidget(message: 'Loading carpools...');
              }

              if (carpools.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.directions_car_outlined,
                  title: 'No Carpools',
                  subtitle: 'Carpool offers and requests will appear here',
                  buttonText: 'Post Carpool',
                  onButtonPressed: () async {
                    final result = await Get.to(() => const PostCarpoolScreen());
                    if (result == true) _fetchCarpools();
                  },
                );
              }

              return RefreshIndicator(
                onRefresh: _fetchCarpools,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: carpools.length,
                  itemBuilder: (context, index) =>
                      _buildCarpoolCard(carpools[index]),
                ),
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Get.to(() => const PostCarpoolScreen());
          if (result == true) _fetchCarpools();
        },
        backgroundColor: const Color(0xFFFF8F00),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // ---- Carpool Card with left border based on type ----
  Widget _buildCarpoolCard(Map<String, dynamic> carpool) {
    final type = carpool['type'] ?? 'offer';
    final isOffer = type.toString().toLowerCase() == 'offer';
    final borderColor = isOffer ? AppColors.success : AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(color: borderColor, width: 6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showDetailDialog(carpool),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isOffer
                          ? AppColors.approvedBg
                          : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isOffer ? '✅ OFFER' : '📢 REQUEST',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isOffer
                            ? AppColors.approvedText
                            : AppColors.primaryDark,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (carpool['poster_name'] != null &&
                      carpool['poster_name'].toString().isNotEmpty)
                    Row(
                      children: [
                        const Icon(Icons.person_outline,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          carpool['poster_name'],
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // Route
              Row(
                children: [
                  Column(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.success, width: 2),
                        ),
                      ),
                      Container(
                        width: 2,
                        height: 20,
                        color: AppColors.divider,
                      ),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          carpool['from_location'] ?? '',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          carpool['to_location'] ?? '',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              // Info row
              Row(
                children: [
                  if (carpool['departure_time'] != null) ...[
                    const Icon(Icons.access_time,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      AppHelpers.formatTime(carpool['departure_time'].toString()),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                  const Icon(Icons.event_seat,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    '${carpool['seats_available'] ?? 0} seats',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (carpool['vehicle_type'] != null &&
                      carpool['vehicle_type'].toString().isNotEmpty) ...[
                    const SizedBox(width: 14),
                    const Icon(Icons.directions_car,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      carpool['vehicle_type'].toString().capitalizeFirst ?? '',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              // Days
              if (carpool['days'] != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: _getDaysList(carpool['days']).map((day) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Text(
                      day.length > 3 ? day.substring(0, 3) : day,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<String> _getDaysList(dynamic days) {
    if (days is List) return days.map((d) => d.toString()).toList();
    if (days is String) return days.split(',').map((d) => d.trim()).toList();
    return [];
  }

  // ---- Detail Dialog ----
  void _showDetailDialog(Map<String, dynamic> carpool) {
    final type = carpool['type'] ?? 'offer';
    final daysList = _getDaysList(carpool['days']);

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      type.toString().capitalizeFirst ?? 'Carpool',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Get.back(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const Divider(height: 20),
                _buildDetailRow('From', carpool['from_location'] ?? ''),
                _buildDetailRow('To', carpool['to_location'] ?? ''),
                _buildDetailRow('Departure',
                    AppHelpers.formatTime(carpool['departure_time']?.toString())),
                _buildDetailRow('Seats', '${carpool['seats_available'] ?? 0}'),
                if (carpool['vehicle_type'] != null &&
                    carpool['vehicle_type'].toString().isNotEmpty)
                  _buildDetailRow('Vehicle',
                      carpool['vehicle_type'].toString().capitalizeFirst ?? ''),
                if (daysList.isNotEmpty)
                  _buildDetailRow('Days', daysList.join(', ')),
                if (carpool['poster_name'] != null &&
                    carpool['poster_name'].toString().isNotEmpty)
                  _buildDetailRow('Posted by', carpool['poster_name']),
                if (carpool['phone'] != null &&
                    carpool['phone'].toString().isNotEmpty)
                  _buildDetailRow('Contact', carpool['phone']),
                if (carpool['notes'] != null &&
                    carpool['notes'].toString().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Notes',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    carpool['notes'],
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Get.back(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'N/A' : value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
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

