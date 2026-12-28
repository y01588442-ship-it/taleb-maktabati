import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/app_models.dart';

/// خدمة الإشعارات الفورية والمحلية لمنصة مكتبتي (آمنة للويب وويندوز وأندرويد)
class AlertsService {
  static final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready || kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await _local.initialize(initSettings);

      const channel = AndroidNotificationChannel(
        AppConst.notifChannelId,
        'إشعارات مكتبتي',
        description: 'تنبيهات المحاضرات والاختبارات والإعلانات الجامعية',
        importance: Importance.high,
      );
      await _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      final fm = FirebaseMessaging.instance;
      await fm.requestPermission(alert: true, badge: true, sound: true);
      await fm.subscribeToTopic('maktabati_all');

      FirebaseMessaging.onMessage.listen((msg) {
        final title = msg.notification?.title ?? AppConst.appName;
        final body = msg.notification?.body ?? '';
        if (body.isNotEmpty) {
          showLocal(title, body);
        }
      });
      _ready = true;
    } catch (_) {}
  }

  static Future<void> subscribeFaculty(String code) async {
    if (kIsWeb || code.isEmpty) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    try {
      await FirebaseMessaging.instance.subscribeToTopic('maktabati_$code');
    } catch (_) {}
  }

  static Future<void> showLocal(String title, String body) async {
    if (kIsWeb) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          AppConst.notifChannelId,
          'إشعارات مكتبتي',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _local.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        details,
      );
    } catch (_) {}
  }
}
