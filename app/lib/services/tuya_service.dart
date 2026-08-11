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
    // Prevent multiple initializations
    if (_sdkInitialized) {
      debugPrint("Tuya SDK already initialized");
      return true;
    }

    try {
      await TuyaFlutterHaSdk.tuyaSdkInit(
        androidKey: TuyaConfig.androidAppKey,
        androidSecret: TuyaConfig.androidAppSecret,
        iosKey: TuyaConfig.iosAppKey,
        iosSecret: TuyaConfig.iosAppSecret,
      );

      _sdkInitialized = true;
      debugPrint("✅ Tuya SDK initialized successfully");
      return true;
    } catch (e, stackTrace) {
      _sdkInitialized = false;
      debugPrint("❌ Tuya SDK initialization failed: $e");
      debugPrint(stackTrace.toString());
      return false;
    }
  }

  static Future<bool> silentLogin() async {
    try {
      final uid = ApiClient.userId;
      if (uid == null) {
        debugPrint("❌ Tuya login skipped — userId null");
        return false;
      }
      await TuyaFlutterHaSdk.loginWithUid(
        countryCode: "91",
        uid: uid.toString(),
        password: TuyaConfig.tuyaPassword,
        createHome: true,
      );
      _loggedIn = true;
      debugPrint("✅ Tuya login success");
      return true;
    } catch (e) {
      debugPrint("❌ Tuya login failed: $e");
      _loggedIn = false;
      return false;
    }
  }

  static Future<int?> ensureHome() async {
    try {
      debugPrint('🏠 ensureHome() started');

      final homes = await TuyaFlutterHaSdk.getHomeList();

      debugPrint('🏠 Tuya homes: $homes');

      if (homes.isNotEmpty) {
        final home = homes.first;

        final dynamic homeId = home['homeId'] ?? home['id'];

        if (homeId != null) {
          final parsedHomeId = homeId is int
              ? homeId
              : int.tryParse(homeId.toString());

          debugPrint('✅ Existing Tuya Home ID: $parsedHomeId');

          return parsedHomeId;
        }
      }

      debugPrint('🏠 No Tuya Home found. Creating one...');

      final newHomeId = await TuyaFlutterHaSdk.createHome(
        name: 'My Home',
        geoName: 'Home',
        rooms: ['Living Room'],
      );

      debugPrint('✅ Created Tuya Home ID: $newHomeId');

      return newHomeId is int
          ? newHomeId
          : int.tryParse(newHomeId.toString());
    } catch (e, stackTrace) {
      debugPrint('❌ ensureHome failed: $e');
      debugPrint('$stackTrace');
      return null;
    }
  }

  static Future<void> logout() async {
    _loggedIn = false;
    _sdkInitialized = false;
  }
}

