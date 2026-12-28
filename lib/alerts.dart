import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class AlertsService {
  static const String channelId = 'maktabati_alerts';
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool _fcmHooked = false;

  static bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> init() async {
    if (!_isAndroid) return;
    if (_ready) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await _plugin.initialize(initSettings);
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          'إشعارات مكتبتي',
          description: 'تنبيهات المحاضرات والإعلانات والتحديثات الجديدة',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
      _ready = true;
    } catch (_) {}

    if (!_fcmHooked) {
      _fcmHooked = true;
      try {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
        await FirebaseMessaging.instance.subscribeToTopic('all_students');
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          final title = message.notification?.title ?? message.data['title']?.toString() ?? 'مكتبتي';
          final body = message.notification?.body ?? message.data['body']?.toString() ?? '';
          if (body.isNotEmpty || title.isNotEmpty) {
            show(title: title, body: body);
          }
        });
      } catch (_) {}
    }
  }

  static Future<void> show({required String title, required String body}) async {
    if (!_isAndroid) return;
    try {
      SystemSound.play(SystemSoundType.alert);
    } catch (_) {}
    try {
      if (!_ready) await init();
      const androidDetails = AndroidNotificationDetails(
        channelId,
        'إشعارات مكتبتي',
        channelDescription: 'تنبيهات المحاضرات والإعلانات والتحديثات الجديدة',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        ticker: 'إشعار جديد من مكتبتي',
      );
      const details = NotificationDetails(android: androidDetails);
      final id = DateTime.now().millisecondsSinceEpoch.remainder(1000000);
      await _plugin.show(id, title, body, details);
    } catch (_) {}
  }
}
