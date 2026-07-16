import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_core/firebase_core.dart';

import 'utils/app_theme.dart';
import 'utils/colors.dart';
import 'controllers/auth_controller.dart';
import 'controllers/home_controller.dart';
import 'controllers/visitor_controller.dart';
import 'controllers/staff_controller.dart';
import 'controllers/shift_controller.dart';

// Screen imports
import 'screens/splash/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/otp_screen.dart';
import 'screens/home/gatekeeper_home.dart';
import 'screens/scanner/qr_scanner_screen.dart';
import 'screens/visitors/expected_visitors_screen.dart';
import 'screens/visitors/walk_in_register_screen.dart';
import 'screens/visitors/visitor_detail_screen.dart';
import 'screens/visitors/visitor_log_screen.dart';
import 'screens/staff/staff_entry_screen.dart';
import 'screens/staff/staff_attendance_screen.dart';
import 'screens/packages/log_package_screen.dart';
import 'screens/emergency/emergency_screen.dart';
import 'screens/shifts/my_shifts_screen.dart';
import 'screens/shifts/handover_screen.dart';
import 'screens/parking/vehicle_log_screen.dart';
import 'screens/reports/daily_report_screen.dart';
import 'screens/reports/visitor_analytics_screen.dart';
import 'screens/reports/activity_timeline_screen.dart';
import 'screens/profile/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await GetStorage.init();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFFF8FAFB),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  runApp(const GatekeeperApp());
}

class GatekeeperApp extends StatelessWidget {
  const GatekeeperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Securis Gatekeeper',
      debugShowCheckedModeBanner: false,
      initialBinding: BindingsBuilder(() {
        Get.put(AuthController(), permanent: true);
        Get.lazyPut(() => HomeController());
        Get.lazyPut(() => VisitorController());
        Get.lazyPut(() => StaffController());
        Get.lazyPut(() => ShiftController());
      }),
      builder: (context, child) {
        return SafeArea(
          top: false,
          child: child ?? const SizedBox.shrink(),
        );
      },
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      getPages: [
        // Auth & Splash
        GetPage(name: '/', page: () => const SplashScreen()),
        GetPage(name: '/login', page: () => const LoginScreen()),
        GetPage(name: '/otp', page: () => const OtpScreen()),

        // Main
        GetPage(name: '/home', page: () => const GatekeeperHome()),
        GetPage(name: '/scanner', page: () => const QrScannerScreen()),

        // Visitors
        GetPage(name: '/visitors', page: () => const ExpectedVisitorsScreen()),
        GetPage(name: '/visitors/walk-in', page: () => const WalkInRegisterScreen()),
        GetPage(name: '/visitors/detail', page: () => const VisitorDetailScreen()),
        GetPage(name: '/visitors/log', page: () => const VisitorLogScreen()),

        // Staff
        GetPage(name: '/staff', page: () => const StaffEntryScreen()),
        GetPage(name: '/staff/attendance', page: () => const StaffAttendanceScreen()),

        // Packages
        GetPage(name: '/packages', page: () => const LogPackageScreen()),

        // Emergency
        GetPage(name: '/emergency', page: () => const EmergencyScreen()),

        // Shifts
        GetPage(name: '/shifts', page: () => const MyShiftsScreen()),
        GetPage(name: '/shifts/handover', page: () => const HandoverScreen()),

        // Parking
        GetPage(name: '/parking', page: () => const VehicleLogScreen()),

        // Reports
        GetPage(name: '/reports', page: () => const DailyReportScreen()),
        GetPage(name: '/reports/analytics', page: () => const VisitorAnalyticsScreen()),
        GetPage(name: '/reports/timeline', page: () => const ActivityTimelineScreen()),

        // Profile
        GetPage(name: '/profile', page: () => const ProfileScreen()),
      ],
    );
  }
}