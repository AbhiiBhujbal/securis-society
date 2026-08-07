import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:xrda3_society/screens/switchFlat/switch_flat_detail_screen.dart';
import '../../controllers/auth_controller.dart';
import '../../utils/colors.dart';
import '../society/society_select_screen.dart';

class SwitchFlatScreen extends StatefulWidget {
  const SwitchFlatScreen({super.key});

  @override
  State<SwitchFlatScreen> createState() =>
      _SwitchFlatScreenState();
}

class _SwitchFlatScreenState extends State<SwitchFlatScreen> {
  final controller = Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    controller.fetchMyFlats();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Switch Flat"),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (controller.myFlats.isEmpty) {
                return const Center(
                  child: Text(
                    "No Flats Found",
                    style: TextStyle(fontSize: 16),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: controller.myFlats.length,
                itemBuilder: (context, index) {
                  final flat = controller.myFlats[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Get.to(
                              () => SwitchFlatDetailScreen(
                            flat: flat,
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 24,
                              child: Icon(Icons.apartment),
                            ),

                            const SizedBox(width: 15),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    flat["society_name"] ?? "",
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),

                                  const SizedBox(height: 5),

                                  Text(
                                    "${flat["tower_name"] ?? ""} • Flat ${flat["flat_number"] ?? ""}",
                                  ),

                                  const SizedBox(height: 8),

                                  Row(
                                    children: [
                                      if (flat["is_primary"] == true)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.blue.shade50,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: const Text(
                                            "PRIMARY",
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),

                                      if (flat["is_primary"] == true)
                                        const SizedBox(width: 8),

                                      if ((flat["status"] ?? "").toString().toLowerCase() ==
                                          "approved")
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: const Text(
                                            "APPROVED",
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text("Add Flat"),
                onPressed: () {
                  Get.to(
                        () => const SocietySelectScreen(
                      fromSwitchFlat: true,
                    ),
                  );
                },
              ),
            ),
          )
        ],
      ),
    );
  }

  void _showSwitchDialog(BuildContext context, Map flat) {

    Get.dialog(

      AlertDialog(

        title: const Text("Switch Flat"),

        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Text(flat["society"]),

            const SizedBox(height: 10),

            Text(flat["tower"]),

            Text("Flat ${flat["flat"]}"),

            const SizedBox(height: 15),

            const Text(
              "Do you want to switch to this flat?",
            ),

          ],
        ),

        actions: [

          TextButton(
            onPressed: (){
              Get.back();
            },
            child: const Text("Cancel"),
          ),

          ElevatedButton(
            onPressed: (){

              Get.back();

              // API call later

            },
            child: const Text("Switch"),
          ),

        ],
      ),
    );
  }
}