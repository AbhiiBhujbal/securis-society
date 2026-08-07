import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../controllers/auth_controller.dart';
import '../../utils/colors.dart';

class SwitchFlatDetailScreen extends StatelessWidget {
  final Map flat;

  const SwitchFlatDetailScreen({
    super.key,
    required this.flat,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Flat Details"),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [

            _buildHeaderCard(),

            const SizedBox(height: 20),

            _buildFlatInfoCard(),

            const SizedBox(height: 20),

            _buildOwnerCard(),

            const SizedBox(height: 20),

            _buildActionButton(),

          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primaryDark,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [

          const CircleAvatar(
            radius: 40,
            backgroundColor: Colors.white24,
            child: Icon(
              Icons.apartment,
              size: 40,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 15),

          Text(
            flat["society_name"] ?? "",
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            "${flat["tower_name"] ?? ""} • Flat ${flat["flat_number"] ?? ""}",
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              if (flat["is_primary"] == true)
                _statusChip(
                  "PRIMARY",
                  Colors.blue,
                ),

              const SizedBox(width: 10),

              if ((flat["status"] ?? "").toString().toLowerCase() == "approved")
                _statusChip(
                  "ACTIVE",
                  Colors.green,
                ),

            ],
          )

        ],
      ),
    );
  }

  Widget _buildFlatInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const Text(
            "Flat Information",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 15),

          _infoRow(
            Icons.location_city,
            "Society",
            flat["society_name"] ?? "",
          ),

          _infoRow(
            Icons.apartment,
            "Tower",
            flat["tower_name"] ?? "",
          ),

          _infoRow(
            Icons.home,
            "Flat",
            (flat["is_primary"] == true) ? "Yes" : "No",
          ),

          _infoRow(
            Icons.star,
            "Primary",
            (flat["is_primary"] == true) ? "Yes" : "No",
          ),

          _infoRow(

            Icons.check_circle,
            "Status",
            (flat["status"] ?? "").toString().toLowerCase() == "approved"
                ? "Approved"
                : flat["status"].toString(),
          ),

        ],
      ),
    );
  }

  Widget _buildOwnerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const Text(
            "Resident Information",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 15),

          _infoRow(
            Icons.person,
            "Owner",
            "John Doe",
          ),

          _infoRow(
            Icons.phone,
            "Mobile",
            "9876543210",
          ),

          _infoRow(
            Icons.email,
            "Email",
            "john@gmail.com",
          ),

        ],
      ),
    );
  }

  Widget _buildActionButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: () {

          Get.defaultDialog(
            title: "Switch Flat",
            middleText:
            "Do you want to switch to this flat?",

            textCancel: "Cancel",

            textConfirm: "Switch",

            onConfirm: () async {
              Get.back();

              final authController = Get.find<AuthController>();

              await authController.selectFlat(
                flat["resident_id"],
              );
            },
          );

        },
        child: const Text(
          "Switch to this Flat",
        ),
      ),
    );
  }

  Widget _statusChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _infoRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: AppColors.textSecondary,
          ),

          const SizedBox(width: 10),

          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

        ],
      ),
    );
  }
}