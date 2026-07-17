import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:securis_committee/screens/guard/guard_screen.dart';

// ---------- CONTROLLERS ----------
import 'controllers/auth_controller.dart';
import 'controllers/home_controller.dart';
import 'controllers/resident_controller.dart';
import 'controllers/billing_controller.dart';
import 'controllers/complaint_controller.dart';
import 'controllers/notice_controller.dart';
import 'controllers/meeting_controller.dart';
import 'controllers/setting_controller.dart';

// ---------- SCREENS ----------
import 'screens/splash/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/otp_screen.dart';
import 'screens/home/committee_home.dart';
import 'screens/residents/resident_list_screen.dart';
import 'screens/residents/resident_detail_screen.dart';
import 'screens/residents/pending_approvals_screen.dart';
import 'screens/billing/billing_dashboard_screen.dart';
import 'screens/billing/generate_bills_screen.dart';
import 'screens/billing/bill_list_screen.dart';
import 'screens/billing/record_payment_screen.dart';
import 'screens/billing/financial_report_screen.dart';
import 'screens/complaints/complaint_list_screen.dart';
import 'screens/complaints/complaint_detail_screen.dart';
import 'screens/complaints/complaint_categories_screen.dart';
import 'screens/notices/notice_list_screen.dart';
import 'screens/notices/create_notice_screen.dart';
import 'screens/notices/polls_screen.dart';
import 'screens/meetings/meeting_list_screen.dart';
import 'screens/meetings/schedule_meeting_screen.dart';
import 'screens/meetings/meeting_detail_screen.dart';
import 'screens/documents/document_list_screen.dart';
import 'screens/documents/upload_document_screen.dart';
import 'screens/facilities/facility_list_screen.dart';
import 'screens/facilities/booking_requests_screen.dart';
import 'screens/visitors/visitor_overview_screen.dart';   // ✅ Single import
import 'screens/parking/parking_management_screen.dart';
import 'screens/parking/violations_screen.dart';
import 'screens/vendors/vendor_list_screen.dart';
import 'screens/vendors/vendor_detail_screen.dart';
import 'screens/accounting/expense_list_screen.dart';
import 'screens/accounting/add_expense_screen.dart';
import 'screens/accounting/ledger_screen.dart';
import 'screens/reports/dashboard_report_screen.dart';
import 'screens/reports/revenue_report_screen.dart';
import 'screens/reports/complaint_report_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/settings/settings_screen.dart';

// ---------- UTILS ----------
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  runApp(const SecurisCommitteeApp());
}

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(AuthController(), permanent: true);
    Get.put(SettingsController(), permanent: true);
  }
}

class SecurisCommitteeApp extends StatelessWidget {
  const SecurisCommitteeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Securis Committee',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      initialBinding: InitialBinding(),
      initialRoute: '/',
      unknownRoute: GetPage(
        name: '/not-found',
        page: () => Scaffold(
          body: Center(
            child: Text('Route not found: ${Get.currentRoute}'),
          ),
        ),
      ),
      getPages: [
        // ---------- SPLASH & AUTH ----------
        GetPage(name: '/', page: () => const SplashScreen()),
        GetPage(name: '/login', page: () => const LoginScreen()),
        GetPage(name: '/otp', page: () => const OtpScreen()),

        // ---------- HOME ----------
        GetPage(
          name: '/home',
          page: () => const CommitteeHome(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => HomeController());
          }),
        ),

        // ---------- RESIDENTS ----------
        GetPage(
          name: '/residents',
          page: () => const ResidentListScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => ResidentController());
          }),
        ),
        GetPage(name: '/residents/detail', page: () => const ResidentDetailScreen()),
        GetPage(
          name: '/residents/pending',
          page: () => const PendingApprovalsScreen(),
          binding: BindingsBuilder(() {
            if (!Get.isRegistered<ResidentController>()) {
              Get.lazyPut(() => ResidentController());
            }
          }),
        ),

        // ---------- BILLING ----------
        GetPage(
          name: '/billing',
          page: () => const BillingDashboardScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => BillingController());
          }),
        ),
        GetPage(name: '/generate-bills', page: () => const GenerateBillsScreen()),
        GetPage(name: '/billing/generate', page: () => const GenerateBillsScreen()),
        GetPage(name: '/bill-list', page: () => const BillListScreen()),
        GetPage(name: '/billing/list', page: () => const BillListScreen()),
        GetPage(name: '/record-payment', page: () => const RecordPaymentScreen()),
        GetPage(name: '/billing/record-payment', page: () => const RecordPaymentScreen()),
        GetPage(name: '/financial-report', page: () => const FinancialReportScreen()),
        GetPage(name: '/billing/report', page: () => const FinancialReportScreen()),

        // ---------- COMPLAINTS ----------
        GetPage(
          name: '/complaints',
          page: () => const ComplaintListScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => ComplaintController());
          }),
        ),
        GetPage(name: '/complaints/detail', page: () => const ComplaintDetailScreen()),
        GetPage(name: '/complaints/categories', page: () => const ComplaintCategoriesScreen()),

        // ---------- NOTICES & POLLS ----------
        GetPage(
          name: '/notices',
          page: () => const NoticeListScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => NoticeController());
          }),
        ),
        GetPage(name: '/notices/create', page: () => const CreateNoticeScreen()),
        GetPage(name: '/polls', page: () => const PollsScreen()),

        // ---------- MEETINGS ----------
        GetPage(
          name: '/meetings',
          page: () => const MeetingListScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => MeetingController());
          }),
        ),
        GetPage(name: '/meetings/schedule', page: () => const ScheduleMeetingScreen()),
        GetPage(name: '/meetings/detail', page: () => const MeetingDetailScreen()),

        // ---------- DOCUMENTS ----------
        GetPage(name: '/documents', page: () => const DocumentListScreen()),
        GetPage(name: '/documents/upload', page: () => const UploadDocumentScreen()),

        // ---------- FACILITIES ----------
        GetPage(name: '/facilities', page: () => const FacilityListScreen()),
        GetPage(name: '/facilities/bookings', page: () => const BookingRequestsScreen()),

        // ✅---------- VISITORS (BOTH ROUTES) ----------
        GetPage(name: '/visitors', page: () => const VisitorOverviewScreen()),
        GetPage(name: '/visitor-overview', page: () => const VisitorOverviewScreen()), // alias

        // ✅---------- PARKING (BOTH ROUTES) ----------
        GetPage(name: '/parking', page: () => const ParkingManagementScreen()),
        GetPage(name: '/parking-management', page: () => const ParkingManagementScreen()), // alias
        GetPage(name: '/parking/violations', page: () => const ViolationsScreen()),

        // ---------- VENDORS ----------
        GetPage(name: '/vendors', page: () => const VendorListScreen()),
        GetPage(name: '/vendors/detail', page: () => const VendorDetailScreen()),

        // ---------- ACCOUNTING ----------
        GetPage(name: '/expenses', page: () => const ExpenseListScreen()),
        GetPage(name: '/accounting/expenses', page: () => const ExpenseListScreen()),
        GetPage(name: '/add-expense', page: () => const AddExpenseScreen()),
        GetPage(name: '/ledger', page: () => const LedgerScreen()),

        // ✅---------- REPORTS (BOTH ROUTES) ----------
        GetPage(name: '/reports', page: () => const DashboardReportScreen()),
        GetPage(name: '/dashboard-report', page: () => const DashboardReportScreen()), // alias
        GetPage(name: '/revenue-report', page: () => const RevenueReportScreen()),
        GetPage(name: '/complaint-report', page: () => const ComplaintReportScreen()),

        // ---------- PROFILE ----------
        GetPage(name: '/profile', page: () => const ProfileScreen()),

        // ✅---------- SETTINGS ----------
        GetPage(name: '/settings', page: () => const SettingsScreen()),

        // ---------- EXTRA ----------
        GetPage(name: '/complaint-categories', page: () => const ComplaintCategoriesScreen()),

        // ---------- Guard----------
        GetPage(
          name: '/guard', page: () => const GuardScreen(),
        ),
      ],
    );
  }
}