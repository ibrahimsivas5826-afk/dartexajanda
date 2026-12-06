// lib/services/notification_service.dart
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Tüm uygulamada bu kanal ID'si kullanılacak
  static const String channelId = 'datex_alerts_v1';
  static const String channelName = 'DartexAjanda Hatırlatıcılar';

  Future<void> init() async {
    // Zamanlar "an" (instant) olarak saklanır; UTC ile planlamak her saat dilimindeki
    // cihazda doğru saatte çalar.
    tz.initializeTimeZones();
    // device_calendar bu "local" konumu kullanır (eski sürümlerle aynı davranış).
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings settings =
        InitializationSettings(android: androidSettings);

    await _notificationsPlugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Bildirime tıklandı: ${response.payload}');
      },
    );

    await _requestAndroidPermissions();
  }

  Future<void> _requestAndroidPermissions() async {
    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    // Android 13+ izinleri
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
    await androidPlugin?.requestExactAlarmsPermission();

    // Yüksek öncelikli ana kanal
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description: 'Acil hatırlatıcı bildirimleri',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        showBadge: true,
      ),
    );

    // Düşük öncelikli genel kanal (isteğe bağlı)
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        'datex_default',
        'Genel Bildirimler',
        description: 'Düşük öncelikli genel bildirimler.',
        importance: Importance.defaultImportance,
        playSound: false,
        enableVibration: false,
      ),
    );
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    final scheduledTime = tz.TZDateTime.from(scheduledDate, tz.UTC);

    if (scheduledTime.isBefore(tz.TZDateTime.now(tz.UTC))) {
      debugPrint('⚠️ Geçmiş zaman için bildirim kurulamaz: $scheduledTime');
      return;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.max,
        priority: Priority.max,
        icon: '@mipmap/ic_launcher',
        playSound: true,
        enableVibration: true,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
      ),
    );

    Future<void> schedule(AndroidScheduleMode mode) {
      return _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledTime,
        details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }

    try {
      await schedule(AndroidScheduleMode.exactAllowWhileIdle);
      debugPrint('✅ Bildirim kuruldu: $title -> $scheduledTime');
    } catch (e) {
      // Tam zamanlı alarm izni yoksa yaklaşık zamanlı olarak kur (bildirim kaybolmasın).
      debugPrint('Tam zamanlı alarm kurulamadı, yaklaşık zamanlıya geçiliyor: $e');
      try {
        await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
      } catch (e2) {
        debugPrint('❌ Bildirim hatası: $e2');
      }
    }
  }

  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  Future<void> showTestNotification() async {
    await _notificationsPlugin.show(
      9999,
      'Test Başarılı',
      'Bildirimler çalışıyor!',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.max,
          priority: Priority.max,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  Future<void> scheduleTestNotification() async {
    final scheduleTime = tz.TZDateTime.now(tz.UTC).add(const Duration(seconds: 10));
    await scheduleNotification(
      id: 8888,
      title: 'Zamanlı Test',
      body: '10 saniye sonra çalıştı!',
      scheduledDate: scheduleTime,
    );
  }
}