import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );
    _controller.forward();

    Future.delayed(const Duration(milliseconds: 2500), () {
      _navigate();
    });
  }

  Future<void> _navigate() async {
    if (ApiClient.isLoggedIn) {
      final response = await ApiClient.get('auth/profile');
      if (response['success'] == true) {
        final data = response['data'] ?? {};
        if (data['user'] != null) {
          ApiClient.saveUserData(data['user']);
        }
        final bool hasSociety = data['has_society'] ?? (ApiClient.societyId != null);
        if (!hasSociety) {
          Get.offAllNamed('/society-select');
        } else {
          if (data['society'] != null) {
            ApiClient.saveSocietyData(data['society']);
          }
          Get.offAllNamed('/home');
        }
      } else {
        Get.offAllNamed('/login');
      }
    } else {
      Get.offAllNamed('/login');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Image.asset(
                'assets/images/securis_logo_icon.png',
                width: 80,
                height: 80,
              ),
              const SizedBox(height: 16),
              Image.asset(
                'assets/images/securis_logo_text.png',
                width: 200,
              ),
              const SizedBox(height: 24),
              const Text(
                'Smart Society',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Resident',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF7C3AED),
                  decoration: TextDecoration.none,
                ),
              ),
              const Spacer(),
              const Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: Text(
                  'Powered by Securis',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF9CA3AF),
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
