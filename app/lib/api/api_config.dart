class ApiConfig {
  // Change this to your server URL
  // For Android emulator: http://10.0.2.2
  // For iOS simulator: http://localhost
  // For real device: your server IP
  // Production URL
  // static const String baseUrl = 'https://securis.iwatechnology.in/api/v1';

  // Local development (WAMP) — uncomment for testing:
  // static const String baseUrl = 'http://10.0.2.2/smlockfull/api/v1';
  // static const String baseUrl = 'https://xrda3-society-backend.onrender.com/api/v1';
  // static const String baseUrl = 'http://localhost/society_backend/api/v1';
  // static const String baseUrl = 'http://10.200.159.128/society_backend/api/v1';
 // static const String baseUrl = 'https://securisglobal.com/community/api/v1';

  static const String baseUrl = 'http://187.127.104.207/community/api/v1';
  // static const String baseUrl =  'http://187.127.104.207/community/api/v1';
 static const String imageBaseUrl ="https://securisglobal.com/community/";
  // static const String baseUrl =
  //     'https://shrushtiapi.kesug.com/xrda3_society-backend/api/v1';

  // API Key for server authentication
  static const String apiKey = '105d370dbc82acf35db6f0374a8b2b9c';

  // Local development URLs (uncomment as needed):
  // static const String baseUrl = 'http://10.0.2.2/smartlockfull/backend/api/v1'; // Android emulator
  // static const String baseUrl = 'http://localhost/society_backend/api/v1'; // iOS simulator

  // Endpoints
  static const String auth = 'auth';
  static const String society = 'society';
  static const String resident = 'resident';
  static const String maintenance = 'maintenance';
  static const String notices = 'notices';
  static const String polls = 'polls';
  static const String complaints = 'complaints';
  static const String facilities = 'facilities';
  static const String access = 'access';
  static const String visitors = 'visitors';
  static const String notifications = 'notifications';

  // V2 Endpoints
  static const String payment = 'payment';
  static const String accounting = 'accounting';
  static const String staff = 'staff';
  static const String vendors = 'vendors';
  static const String parking = 'parking';
  static const String emergency = 'emergency';
  static const String chat = 'chat';
  static const String marketplace = 'marketplace';
  static const String events = 'events';
  static const String packages = 'packages';
  static const String pets = 'pets';
  static const String committee = 'committee';
  static const String assets = 'assets';
  static const String tenant = 'tenant';
  static const String move = 'move';
  static const String builder = 'builder';

  // Tuya device management
  static const String tuyaBindDevice = 'tuya/bind-device';
  static const String tuyaUnbindDevice = 'tuya/unbind-device';
  static const String tuyaMyDevices = 'tuya/my-devices';
  static const String tuyaLogAction = 'tuya/log-action';
  static const String tuyaDeviceHistory = 'tuya/device-history';
  static const String tuyaShareDevice = 'tuya/share-device';
  static const String tuyaRevokeShare = 'tuya/revoke-share';
  static const String tuyaSocietyConfig = 'tuya/society-config';
  static const String tuyaCheckDevice = 'tuya/check-device';

  // Tuya V2 — facility access grants
  static const String tuyaGrantAccess = 'tuya/grant-access';
  static const String tuyaRevokeAccess = 'tuya/revoke-access';
  static const String tuyaAccessGrants = 'tuya/access-grants';
  static const String tuyaMyGrants = 'tuya/my-grants';

  // Access V2
  static const String accessManualLog = 'access/manual-log';
}
