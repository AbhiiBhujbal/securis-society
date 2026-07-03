import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../api/api_client.dart';

// Must be top-level for background messages
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background messages are handled automatically by FCM
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    // Request permission
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Get and store FCM token
    final token = await messaging.getToken();
    if (token != null) {
      GetStorage().write('fcm_token', token);
    }

    // Listen for token refresh
    messaging.onTokenRefresh.listen((newToken) {
      GetStorage().write('fcm_token', newToken);
      _updateTokenOnServer(newToken);
    });

    // Initialize local notifications
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    await _localNotifications.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create notification channel for Android
    const channel = AndroidNotificationChannel(
      'securis_default',
      'Securis Notifications',
      description: 'Default notification channel for Securis',
      importance: Importance.high,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Foreground message handler
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Background message handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Handle notification tap when app was in background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // Handle notification tap when app was terminated
    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageOpenedApp(initialMessage);
    }
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    // Show local notification
    _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'securis_default',
          'Securis Notifications',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: message.data['reference_type'] != null
          ? '${message.data['reference_type']}:${message.data['reference_id']}'
          : null,
    );
  }

  static void _handleMessageOpenedApp(RemoteMessage message) {
    final type = message.data['reference_type'];
    final id = message.data['reference_id'];

    // Navigate based on notification type
    if (type == 'visitor') {
      Get.toNamed('/visitors/detail', arguments: int.tryParse(id ?? ''));
    } else if (type == 'bill') {
      Get.toNamed('/bills/detail', arguments: int.tryParse(id ?? ''));
    } else if (type == 'complaint') {
      Get.toNamed('/complaints/detail', arguments: int.tryParse(id ?? ''));
    } else {
      Get.toNamed('/notifications');
    }
  }

  static void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || !payload.contains(':')) {
      Get.toNamed('/notifications');
      return;
    }
    final parts = payload.split(':');
    _handleMessageOpenedApp(RemoteMessage(data: {
      'reference_type': parts[0],
      'reference_id': parts[1],
    }));
  }

  static Future<void> _updateTokenOnServer(String token) async {
    if (ApiClient.isLoggedIn) {
      await ApiClient.put('auth/update-fcm-token', body: {
        'fcm_token': token,
      });
    }
  }

  /// Call after login to ensure server has latest FCM token
  static Future<void> updateFcmToken() async {
    final token = GetStorage().read('fcm_token');
    if (token != null && token.isNotEmpty) {
      await _updateTokenOnServer(token);
    }
  }
}
