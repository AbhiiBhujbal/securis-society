import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:xrda3_society/screens/auth/login_screen.dart';
import 'package:xrda3_society/screens/switchFlat/switch_flat_screen.dart';
import 'controllers/marketplace_controller.dart';
import 'services/notification_service.dart';
import 'utils/app_theme.dart';
import 'utils/constants.dart';
import 'controllers/theme_controller.dart';
import 'controllers/payment_controller.dart';
import 'controllers/lock_management_controller.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth/otp_screen.dart';
import 'screens/auth/profile_setup_screen.dart';
import 'screens/society/society_select_screen.dart';
import 'screens/home/home_screen.dart';
// Core feature screens
import 'screens/access/my_keys_screen.dart';
import 'screens/access/generate_key_screen.dart';
import 'screens/access/scan_qr_screen.dart';
import 'screens/access/access_logs_screen.dart';
import 'screens/visitors/visitor_list_screen.dart';
import 'screens/visitors/pre_register_screen.dart';
import 'screens/visitors/visitor_detail_screen.dart';
import 'screens/maintenance/bill_list_screen.dart';
import 'screens/maintenance/bill_detail_screen.dart';
import 'screens/maintenance/payment_history_screen.dart';
import 'screens/notices/notice_list_screen.dart';
import 'screens/notices/notice_detail_screen.dart';
import 'screens/complaints/complaint_list_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/notifications/notification_screen.dart';
import 'screens/documents/document_viewer_screen.dart';
import 'screens/maintenance/receipt_screen.dart';
// V2 screens
import 'screens/staff/staff_list_screen.dart';
import 'screens/staff/staff_detail_screen.dart';
import 'screens/staff/register_staff_screen.dart';
import 'screens/staff/staff_attendance_screen.dart';
import 'screens/parking/parking_screen.dart';
import 'screens/parking/book_parking_screen.dart';
import 'screens/parking/report_violation_screen.dart';
import 'screens/emergency/emergency_screen.dart';
import 'screens/emergency/sos_screen.dart';
import 'screens/chat/chat_list_screen.dart';
import 'screens/chat/chat_screen.dart';
import 'screens/chat/create_group_screen.dart';
import 'screens/marketplace/classifieds_screen.dart';
import 'screens/marketplace/post_classified_screen.dart';
import 'screens/marketplace/classified_detail_screen.dart';
import 'screens/marketplace/services_screen.dart';
import 'screens/marketplace/service_detail_screen.dart';
import 'screens/marketplace/carpool_screen.dart';
import 'screens/marketplace/post_carpool_screen.dart';
import 'screens/events/event_list_screen.dart';
import 'screens/events/event_detail_screen.dart';
import 'screens/events/create_event_screen.dart';
import 'screens/packages/package_list_screen.dart';
import 'screens/packages/log_package_screen.dart';
import 'screens/pets/pet_list_screen.dart';
import 'screens/pets/register_pet_screen.dart';
import 'screens/pets/pet_detail_screen.dart';
import 'screens/accounting/expense_list_screen.dart';
import 'screens/accounting/add_expense_screen.dart';
import 'screens/accounting/ledger_screen.dart';
import 'screens/committee/committee_screen.dart';
import 'screens/committee/meeting_detail_screen.dart';
import 'screens/committee/schedule_meeting_screen.dart';
import 'screens/assets/asset_list_screen.dart';
import 'screens/assets/asset_detail_screen.dart';
import 'screens/assets/add_asset_screen.dart';
import 'screens/tenant/tenant_screen.dart';
import 'screens/move/move_request_screen.dart';
import 'screens/move/create_move_request_screen.dart';
import 'screens/profile/family_screen.dart';
import 'screens/profile/vehicles_screen.dart';
import 'screens/profile/settings_screen.dart';
import 'screens/facilities/facility_list_screen.dart';
import 'screens/facilities/booking_screen.dart';
import 'screens/facilities/my_bookings_screen.dart';
import 'screens/access/tuya_devices_screen.dart';
import 'screens/access/smart_lock_screen.dart';
import 'screens/access/device_pairing_screen.dart';
import 'screens/access/manual_log_screen.dart';
import 'screens/committee/lock_management_screen.dart';
import 'screens/committee/grant_access_screen.dart';
import 'screens/committee/link_lock_screen.dart';
import 'utils/colors.dart';
import 'services/tuya_service.dart';
import 'controllers/auth_controller.dart';

void main() async {
  print("========== APP STARTED ==========");
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();

  // Initialize Tuya SDK (non-blocking, fails silently in debug/emulator)
  try {
    await TuyaService.initSdk();
  } catch (e) {
    debugPrint('Tuya SDK init skipped: $e');
  }

  // Initialize Firebase & FCM (only when enabled)
  if (AppConstants.enableFCM) {
    try {
      await Firebase.initializeApp();
      await NotificationService.init();
    } catch (e) {
      debugPrint('Firebase init failed: $e');
    }
  }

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

  // Disable edge-to-edge to prevent content going behind nav bar
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Pre-register ThemeController so it's available during GetMaterialApp build
  Get.put(ThemeController(), permanent: true);

  runApp(const SecurisApp());
}

class SecurisApp extends StatelessWidget {
  const SecurisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'SecurIS Smart Society',
      debugShowCheckedModeBanner: false,
      initialBinding: BindingsBuilder(() {
        // ThemeController already registered in main()
        Get.put(AuthController(), permanent: true);
        Get.lazyPut(() => PaymentController());
        Get.lazyPut(() => LockManagementController());
        Get.put(MarketplaceController(), permanent: true);
      }),
      builder: (context, child) {
        return SafeArea(
          top: false,  // Let app bar handle status bar
          child: child ?? const SizedBox.shrink(),
        );
      },
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: Get.find<ThemeController>().themeMode,
      initialRoute: '/',
      getPages: [
        GetPage(name: '/', page: () => const SplashScreen()),
        GetPage(name: '/login', page: () => const LoginScreen()),
        GetPage(name: '/otp', page: () => const OtpScreen()),
        GetPage(name: '/profile-setup', page: () => const ProfileSetupScreen()),
        GetPage(name: '/society-select', page: () => const SocietySelectScreen()),
        GetPage(name: '/home', page: () => HomeScreen()),
        // Core feature routes
        GetPage(name: '/access', page: () => MyKeysScreen()),
        GetPage(name: '/my-keys', page: () => MyKeysScreen()),
        GetPage(name: '/generate-key', page: () => GenerateKeyScreen()),
        GetPage(name: '/scan-qr', page: () => ScanQrScreen()),
        GetPage(name: '/access-logs', page: () => AccessLogsScreen()),
        GetPage(name: '/visitors', page: () => VisitorListScreen()),
        GetPage(name: '/visitors/pre-register', page: () => PreRegisterScreen()),
        GetPage(name: '/visitors/detail', page: () => VisitorDetailScreen(visitor: Get.arguments ?? {})),
        GetPage(name: '/bills', page: () => BillListScreen()),
        GetPage(name: '/bills/detail', page: () => BillDetailScreen(billId: Get.arguments as int? ?? 0)),
        GetPage(name: '/bills/history', page: () => PaymentHistoryScreen()),
        GetPage(name: '/notices', page: () => NoticeListScreen()),
        GetPage(name: '/notices/detail', page: () => NoticeDetailScreen(noticeId: Get.arguments is int ? Get.arguments as int : (Get.arguments is Map ? (Get.arguments as Map)['id'] ?? 0 : 0))),
        GetPage(name: '/complaints', page: () => ComplaintListScreen()),
        GetPage(name: '/profile', page: () => ProfileScreen()),
        GetPage(name: '/notifications', page: () => const NotificationScreen()),
        GetPage(name: '/document-viewer', page: () => const DocumentViewerScreen()),
        GetPage(name: '/bills/receipt', page: () => ReceiptScreen(paymentId: Get.arguments is int ? Get.arguments as int : 0)),
        // V2 Routes
        GetPage(name: '/staff', page: () => StaffListScreen()),
        GetPage(name: '/staff/detail', page: () => StaffDetailScreen(staff: Get.arguments)),
        GetPage(name: '/staff/register', page: () => RegisterStaffScreen()),
        // GetPage(name: '/staff/attendance', page: () => StaffAttendanceScreen(staff: Get.arguments)),
        GetPage(name: '/parking', page: () => ParkingScreen()),
        GetPage(name: '/parking/book', page: () => BookParkingScreen()),
        GetPage(name: '/parking/report-violation', page: () => ReportViolationScreen()),
        GetPage(name: '/emergency', page: () => EmergencyScreen()),
        GetPage(name: '/emergency/sos', page: () => SOSScreen()),
        GetPage(name: '/chat', page: () => ChatListScreen()),
        GetPage(name: '/chat/conversation', page: () => ChatScreen(group: Get.arguments)),
        GetPage(name: '/chat/create-group', page: () => CreateGroupScreen()),
        GetPage(name: '/classifieds', page: () => ClassifiedsScreen()),
        GetPage(name: '/classifieds/post', page: () => PostClassifiedScreen()),
        GetPage(name: '/classifieds/detail', page: () => ClassifiedDetailScreen(classifiedId: Get.arguments as int)),
        GetPage(name: '/services', page: () => ServicesScreen()),
        GetPage(name: '/services/detail', page: () => ServiceDetailScreen(providerId: Get.arguments as int)),
        GetPage(name: '/carpool', page: () => CarpoolScreen()),
        GetPage(name: '/carpool/post', page: () => PostCarpoolScreen()),
        GetPage(name: '/events', page: () => EventListScreen()),
        GetPage(name: '/events/detail', page: () => EventDetailScreen(eventId: Get.arguments as int)),
        GetPage(name: '/events/create', page: () => CreateEventScreen()),
        GetPage(name: '/packages', page: () => PackageListScreen()),
        GetPage(name: '/packages/log', page: () => LogPackageScreen()),
        GetPage(name: '/pets', page: () => PetListScreen()),
        GetPage(name: '/pets/register', page: () => RegisterPetScreen()),
        GetPage(name: '/pets/detail', page: () => PetDetailScreen(petId: Get.arguments as int)),
        GetPage(name: '/expenses', page: () => ExpenseListScreen()),
        GetPage(name: '/expenses/add', page: () => AddExpenseScreen()),
        GetPage(name: '/ledger', page: () => LedgerScreen()),
        GetPage(name: '/committee', page: () => CommitteeScreen()),
        GetPage(name: '/committee/meeting', page: () => MeetingDetailScreen(meetingId: Get.arguments as int)),
        GetPage(name: '/committee/schedule-meeting', page: () => ScheduleMeetingScreen()),
        GetPage(name: '/assets', page: () => AssetListScreen()),
        GetPage(name: '/assets/detail', page: () => AssetDetailScreen(assetId: Get.arguments as int)),
        GetPage(name: '/assets/add', page: () => AddAssetScreen()),
        GetPage(name: '/tenant', page: () => TenantScreen()),
        GetPage(name: '/move', page: () => MoveRequestScreen()),
        GetPage(name: '/move/create', page: () => CreateMoveRequestScreen()),
        // Profile sub-routes
        GetPage(name: '/family', page: () => FamilyScreen()),
        GetPage(name: '/vehicles', page: () => VehiclesScreen()),
        GetPage(name: '/settings', page: () => SettingsScreen()),
        // Facility routes
        GetPage(name: '/facilities', page: () => FacilityListScreen()),
        GetPage(name: '/facilities/book', page: () => const BookingScreen()),
        GetPage(name: '/facilities/my-bookings', page: () => MyBookingsScreen()),
        // Tuya Smart Lock routes
        GetPage(name: '/smart-locks', page: () => TuyaDevicesScreen()),
        // GetPage(name: '/smart-locks', page: () => LoginScreen()), // here  change the class
        GetPage(name: '/smart-lock-control', page: () {
          final args = Get.arguments as Map<String, dynamic>;
          return SmartLockScreen(
            devId: args['tuya_device_id'] ?? '',
            deviceName: args['name'] ?? 'Smart Lock',
            homeId: args['tuya_home_id'] as int?,
            accessPointId: (args['access_point_id'] as num?)?.toInt() ?? 0,
          );
        }),
        GetPage(name: '/pair-device', page: () {

          final homeId = Get.arguments as int;
          print("Home id :$homeId");
          return DevicePairingScreen(homeId: homeId);
        }),
        // Lock Management V2 routes
        GetPage(name: '/lock-management', page: () => LockManagementScreen()),
        GetPage(name: '/grant-access', page: () => const GrantAccessScreen()),
        GetPage(name: '/link-lock', page: () => const LinkLockScreen()),
        GetPage(name: '/manual-log', page: () => const ManualLogScreen()),

        // Switch Flat
        GetPage(name: '/switch-flat',page: () => const SwitchFlatScreen())],
    );
  }
}
