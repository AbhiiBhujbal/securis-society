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

  // ─── Initialize Tuya SDK ────────────────────────────────
  static Future<bool> initSdk() async {
    if (_sdkInitialized) return true;

    // In debug mode, skip Tuya SDK init to avoid x86_64 emulator crashes.
    // Tuya native libs (.so) only ship for ARM — x86_64 emulators crash fatally.
    // UI screens remain visible, just BLE/device scanning won't work.
    // For production ARM builds (kReleaseMode), Tuya initializes normally.
    if (kDebugMode) {
      debugPrint('TuyaService: Skipping SDK init in debug mode (emulator safe)');
      _isEmulator = true;
      return false;
    }

    try {
      await TuyaFlutterHaSdk.tuyaSdkInit(
        androidKey: TuyaConfig.androidAppKey,
        androidSecret: TuyaConfig.androidAppSecret,
        iosKey: TuyaConfig.iosAppKey,
        iosSecret: TuyaConfig.iosAppSecret,
      );
      _sdkInitialized = true;
      debugPrint('TuyaService: SDK initialized successfully');
      return true;
    } catch (e) {
      debugPrint('TuyaService: SDK init failed: $e');
      return false;
    }
  }

  // ─── Silent Login ───────────────────────────────────────
  // Logs in using the Securis user ID. If the Tuya account
  // doesn't exist yet (first-time), loginWithUid with
  // createHome: true will auto-register.
  static Future<bool> silentLogin() async {
    if (_loggedIn) return true;
    if (!_sdkInitialized) {
      final ok = await initSdk();
      if (!ok) return false;
    }

    final userId = ApiClient.userId;
    if (userId == null) {
      debugPrint('TuyaService: No Securis userId, skipping login');
      return false;
    }

    final uid = 'securis_$userId';
    final password = 'Securis#${userId}Lock!';

    try {
      // Check if already logged in to Tuya
      final alreadyLoggedIn = await TuyaFlutterHaSdk.checkLogin();
      if (alreadyLoggedIn) {
        _loggedIn = true;
        debugPrint('TuyaService: Already logged in');
        return true;
      }
    } catch (_) {}

    try {
      // loginWithUid handles both login and registration
      await TuyaFlutterHaSdk.loginWithUid(
        countryCode: TuyaConfig.countryCode,
        uid: uid,
        password: password,
        createHome: true,
      );
      _loggedIn = true;
      debugPrint('TuyaService: Logged in as $uid');
      return true;
    } catch (e) {
      debugPrint('TuyaService: Login failed: $e');
      return false;
    }
  }

  // ─── Ensure Home Exists ─────────────────────────────────
  // Returns the first Tuya home ID, or creates one if none exist.
  static Future<int?> ensureHome() async {
    if (!_loggedIn) {
      final ok = await silentLogin();
      if (!ok) return null;
    }

    try {
      final homes = await TuyaFlutterHaSdk.getHomeList();
      if (homes.isNotEmpty) {
        return homes.first['homeId'] as int? ?? homes.first['id'] as int?;
      }

      // No homes — create one
      await TuyaFlutterHaSdk.createHome(
        name: 'My Home',
        geoName: '',
        rooms: [],
        latitude: 0.0,
        longitude: 0.0,
      );

      // Re-fetch to get the ID
      final updatedHomes = await TuyaFlutterHaSdk.getHomeList();
      if (updatedHomes.isNotEmpty) {
        return updatedHomes.first['homeId'] as int? ??
            updatedHomes.first['id'] as int?;
      }

      return null;
    } catch (e) {
      debugPrint('TuyaService: ensureHome failed: $e');
      return null;
    }
  }

  // ─── Logout ─────────────────────────────────────────────
  static Future<void> logout() async {
    try {
      await TuyaFlutterHaSdk.userLogout();
    } catch (e) {
      debugPrint('TuyaService: logout failed: $e');
    }
    _loggedIn = false;
    _sdkInitialized = false;
  }
}
