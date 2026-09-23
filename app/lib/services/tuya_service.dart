 import 'package:flutter/foundation.dart';
import 'package:tuya_flutter_ha_sdk/tuya_flutter_ha_sdk.dart';
import '../config/tuya_config.dart';
import '../api/api_client.dart';

class TuyaService {
  static bool _sdkInitialized = false;
  static bool _loggedIn = false;
  static bool _isEmulator = false;

  static bool get isInitialized => _sdkInitialized;
  static bool get isLoggedIn => _loggedIn;
  static bool get isEmulator => _isEmulator;

  // Temporary: Disable Tuya SDK to test app crash
  static Future<bool> initSdk() async {
    debugPrint("Tuya SDK temporarily disabled");
    _sdkInitialized = false;
    return false;
  }

  static Future<bool> silentLogin() async {
    return false;
  }

  static Future<int?> ensureHome() async {
    return null;
  }

  static Future<void> logout() async {
    _loggedIn = false;
    _sdkInitialized = false;
  }
}