// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  // final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  //    FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    // Web Handling: Prevent crash on web
    if (kIsWeb) {
      debugPrint(
        "NotificationService: Web detected. Native notifications disabled.",
      );
      _isInitialized = true;
      return;
    }

    // Native implementation commented out
    /*
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);

      await flutterLocalNotificationsPlugin.initialize(initializationSettings);
      _isInitialized = true;
      debugPrint("NotificationService: Initialized successfully.");
    } catch (e) {
      debugPrint("Error initializing notifications: $e");
    }
    */
    debugPrint("NotificationService: Native init disabled.");
  }

  Future<void> showNotification(String title, String body) async {
    if (kIsWeb) {
      debugPrint("Simulated Notification (Web): $title - $body");
      return;
    }

    if (!_isInitialized) await init();

    /*
    try {
      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
        'high_importance_channel', // id
        'High Importance Notifications', // title
        importance: Importance.max,
        priority: Priority.high,
      );

      const NotificationDetails platformChannelSpecifics =
          NotificationDetails(android: androidPlatformChannelSpecifics);

      await flutterLocalNotificationsPlugin.show(
        0,
        title,
        body,
        platformChannelSpecifics,
      );
    } catch (e) {
      debugPrint("Error showing notification: $e");
    }
    */
    debugPrint("NotificationService: Native showNotification disabled.");
  }
}
