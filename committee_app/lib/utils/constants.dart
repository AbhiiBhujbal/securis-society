import 'package:get_storage/get_storage.dart';

class AppConstants {
  static const String appName = 'SecurIS Smart Society';
  static const String appVersion = '1.0.0';

  // Feature toggles — local defaults (overridden by server via GET /auth/feature-toggles)
  static const bool _defaultFCM = false;
  static const bool _defaultRazorpay = false;
  static const bool _defaultAgora = false;
  static const bool _defaultWhatsApp = false;

  /// Check if a feature is enabled.
  /// Reads from GetStorage (synced from server), falls back to local defaults.
  static bool get enableFCM => _isEnabled('fcm', _defaultFCM);
  static bool get enableRazorpay => _isEnabled('razorpay', _defaultRazorpay);
  static bool get enableAgora => _isEnabled('agora', _defaultAgora);
  static bool get enableWhatsApp => _isEnabled('whatsapp', _defaultWhatsApp);
  static bool get enableIntercom => _isEnabled('intercom', false);
  static bool get enableDarkMode => _isEnabled('dark_mode', true);

  static bool _isEnabled(String key, bool fallback) {
    try {
      final toggles = GetStorage().read('feature_toggles');
      if (toggles is Map && toggles.containsKey(key)) {
        return toggles[key] == true;
      }
    } catch (_) {}
    return fallback;
  }

  /// Fetch feature toggles from server and cache locally.
  /// Call after login when society is selected.
  static Future<void> syncFeatureToggles() async {
    // This is called from AuthController after login
    // The actual API call is in ApiClient to avoid circular imports
  }

  // Storage keys
  static const String keyAuthToken = 'auth_token';
  static const String keySocietyId = 'society_id';
  static const String keyUserId = 'user_id';
  static const String keyUserName = 'user_name';
  static const String keyUserPhone = 'user_phone';
  static const String keyUserAvatar = 'user_avatar';
  static const String keyFlatId = 'flat_id';
  static const String keyResidentId = 'resident_id';
  static const String keyIsGuard = 'is_guard';
  static const String keyIsPrimary = 'is_primary';
  static const String keySocietyName = 'society_name';
  static const String keyTowerName = 'tower_name';
  static const String keyFlatNumber = 'flat_number';

  // Visitor types
  static const List<String> visitorTypes = [
    'guest', 'delivery', 'staff', 'vendor', 'cab',
  ];

  // Complaint priorities
  static const List<String> complaintPriorities = [
    'low', 'medium', 'high', 'urgent',
  ];

  // Vehicle types
  static const List<String> vehicleTypes = [
    'car', 'bike', 'scooter', 'bicycle', 'other',
  ];

  // Payment modes
  static const List<String> paymentModes = [
    'cash', 'upi', 'bank_transfer', 'cheque', 'online',
  ];

  // Staff types
  static const List<String> staffTypes = [
    'maid', 'driver', 'cook', 'vendor', 'gardener', 'other',
  ];
}
