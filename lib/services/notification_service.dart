import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Color, DartPluginRegistrant, IsolateNameServer;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../l10n/tr.dart';
import '../logic/reminder_logic.dart';
import 'device_service.dart';
import 'reminder_store.dart';

/// Bildirimdeki "Tamamlandı / Ertele" düğmeleri. Uygulama kapalıyken de çalışır.
@pragma('vm:entry-point')
Future<void> notificationActionHandler(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    appLang = prefs.getString('app_language') ?? 'tr';
    await NotificationService().initTimeZone(prefs);
    await NotificationService().handleAction(response);
    // Uygulama o sırada açıksa ekranı tazelesin.
    IsolateNameServer.lookupPortByName(ReminderStore.portName)?.send('changed');
  } catch (e) {
    debugPrint('Bildirim düğmesi hatası: $e');
  }
}

/// Bildirim durumu (Ayarlar > Bildirim kontrolü).
class NotificationHealth {
  final bool permission;
  final bool exact;
  final bool restricted;
  final bool batteryUnrestricted;
  final bool samsung;
  final int pending;
  const NotificationHealth({
    required this.permission,
    required this.exact,
    required this.restricted,
    required this.batteryUnrestricted,
    required this.samsung,
    required this.pending,
  });
}

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static const String _chMain = 'datex_alerts_v1';
  static const String _chAlarm = 'datex_alarm_v1';
  static const String _chSummary = 'datex_summary_v1';
  static const String _icon = 'ic_stat_dartex';
  static const Color _color = Color(0xFF6C63FF);

  static const int _summaryBase = 7000000;
  static const int _summaryDays = 14;
  static const int _testNow = 9999;
  static const int _testLater = 8888;

  /// Bildirime dokununca açılacak gün; takvim ekranı dinler.
  final ValueNotifier<DateTime?> openDay = ValueNotifier<DateTime?>(null);

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final zone = await DeviceService.timeZone();
    if (zone != null) await prefs.setString('device_time_zone', zone);
    await initTimeZone(prefs);

    await _plugin.initialize(
      const InitializationSettings(android: AndroidInitializationSettings(_icon)),
      onDidReceiveNotificationResponse: _onTap,
      onDidReceiveBackgroundNotificationResponse: notificationActionHandler,
    );
    await createChannels();

    // Uygulama bildirime dokunularak açıldıysa o güne git.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final response = launch?.notificationResponse;
    if (launch?.didNotificationLaunchApp == true && response != null) _onTap(response);
  }

  /// Tekrarlayan hatırlatıcılar yaz/kış saati değişse de aynı saatte çalsın diye
  /// telefonun saat dilimi kullanılır.
  Future<void> initTimeZone(SharedPreferences prefs) async {
    tzdata.initializeTimeZones();
    final name = prefs.getString('device_time_zone') ?? 'Europe/Istanbul';
    try {
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
  }

  Future<void> createChannels() async {
    await _android?.createNotificationChannel(AndroidNotificationChannel(
      _chMain,
      tr('ch_reminders'),
      importance: Importance.max,
      enableLights: true,
    ));
    await _android?.createNotificationChannel(AndroidNotificationChannel(
      _chAlarm,
      tr('ch_alarm'),
      importance: Importance.max,
      enableLights: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      vibrationPattern: Int64List.fromList([0, 600, 400, 600, 400, 600]),
    ));
    await _android?.createNotificationChannel(AndroidNotificationChannel(
      _chSummary,
      tr('ch_summary'),
      importance: Importance.defaultImportance,
    ));
    // Eski, hiç kullanılmayan kanal.
    await _android?.deleteNotificationChannel('datex_default');
  }

  // ==================== İZİN ====================

  Future<bool> isAllowed() async => await _android?.areNotificationsEnabled() ?? true;

  /// Yalnızca gerektiğinde (ilk hatırlatıcı kurulurken) sorulur.
  Future<bool> ensurePermission() async {
    if (await isAllowed()) return true;
    await Permission.notification.request();
    return isAllowed();
  }

  static Future<void> openSettings() => DeviceService.openNotificationSettings();

  Future<void> requestExactAlarm() async {
    await _android?.requestExactAlarmsPermission();
  }

  Future<NotificationHealth> health() async => NotificationHealth(
        permission: await isAllowed(),
        exact: await _android?.canScheduleExactNotifications() ?? true,
        restricted: await DeviceService.backgroundRestricted(),
        batteryUnrestricted: await DeviceService.batteryUnrestricted(),
        samsung: await DeviceService.isSamsung(),
        pending: (await _plugin.pendingNotificationRequests()).length,
      );

  // ==================== DOKUNMA ====================

  void _onTap(NotificationResponse response) {
    if (response.notificationResponseType ==
        NotificationResponseType.selectedNotificationAction) {
      return; // Düğmeler notificationActionHandler'da işlenir.
    }
    try {
      final data = jsonDecode(response.payload ?? '');
      if (data is! Map) return;
      final id = data['id'];
      var day = DateTime.now();
      if (id is int) {
        final found = ReminderStore.instance.find(id);
        if (found != null) {
          day = parseDayKey(lastNotifiedKey(found.$2, found.$1, DateTime.now()));
        }
      }
      openDay.value = day;
    } catch (_) {
      // Eski sürümden kalan içeriksiz bildirim: yalnızca uygulama açılır.
    }
  }

  Future<void> handleAction(NotificationResponse response) async {
    final data = jsonDecode(response.payload ?? '{}');
    final id = data is Map ? data['id'] : null;
    if (id is! int) return;
    final store = ReminderStore.instance;
    await store.load();
    switch (response.actionId) {
      case 'done':
        await store.markDoneFromNotification(id);
      case 'snooze10':
        await store.snooze(id, const Duration(minutes: 10));
      case 'snooze60':
        await store.snooze(id, const Duration(hours: 1));
    }
  }

  // ==================== KURMA ====================

  Future<void> _queue = Future<void>.value();

  /// Kayıtlı tüm hatırlatıcılara göre bildirimleri baştan hesaplar. Her değişiklikte ve
  /// her açılışta çalışır; böylece eksik kalan bir bildirim kendiliğinden düzelir.
  Future<void> syncAll(ReminderMap events) {
    final snapshot = <String, List<Reminder>>{
      for (final e in events.entries) e.key: [for (final r in e.value) Map.of(r)],
    };
    _queue = _queue.then((_) => _sync(snapshot)).catchError((Object e) {
      debugPrint('Bildirim eşitleme hatası: $e');
    });
    return _queue;
  }

  Future<void> _sync(ReminderMap events) async {
    final now = DateTime.now();
    final plans = planAll(events, now);
    final summaries = await _planSummaries(events, now);

    final wanted = <int>{
      _testLater,
      ...plans.map((p) => p.id),
      ...summaries.map((s) => s.$1),
      // Tam şu anda çalmak üzere olanı iptal etme.
      ...planAll(events, now.subtract(const Duration(minutes: 2))).map((p) => p.id),
    };
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (!wanted.contains(p.id)) await _plugin.cancel(p.id);
    }

    final exact = await _android?.canScheduleExactNotifications() ?? true;
    for (final p in plans) {
      await _schedule(
        id: p.id,
        title: (p.event['title'] ?? '').toString(),
        body: _body(p),
        when: p.when,
        match: p.match,
        payload: jsonEncode({'id': p.event['id']}),
        details: _details(p),
        exact: exact,
      );
    }
    for (final s in summaries) {
      await _schedule(
        id: s.$1,
        title: s.$3,
        body: s.$4,
        when: s.$2,
        payload: jsonEncode({'day': dayKey(s.$2)}),
        details: AndroidNotificationDetails(
          _chSummary,
          tr('ch_summary'),
          icon: _icon,
          color: _color,
          styleInformation: BigTextStyleInformation(s.$4),
          visibility: NotificationVisibility.private,
        ),
        exact: exact,
      );
    }
  }

  String _body(PlannedNotification p) {
    final t = _hm(p.occurrence);
    final note = (p.event['note'] ?? '').toString().trim();
    final first = switch (p.kind) {
      PlanKind.main => tr('n_now', {'t': t}),
      PlanKind.lead => tr('n_lead', {'b': tr('before_${beforeOf(p.event)}'), 't': t}),
      PlanKind.snooze => tr('n_snoozed'),
    };
    return note.isEmpty ? first : '$first\n$note';
  }

  static String _hm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  AndroidNotificationDetails _details(PlannedNotification p) {
    // "Önceden haber ver" bildirimi alarm gibi çalmaz.
    final alarm = p.event['alarm'] == true && p.kind != PlanKind.lead;
    return AndroidNotificationDetails(
      alarm ? _chAlarm : _chMain,
      tr(alarm ? 'ch_alarm' : 'ch_reminders'),
      importance: Importance.max,
      priority: Priority.max,
      icon: _icon,
      color: _color,
      category: alarm ? AndroidNotificationCategory.alarm : AndroidNotificationCategory.reminder,
      audioAttributesUsage:
          alarm ? AudioAttributesUsage.alarm : AudioAttributesUsage.notification,
      // 4 = FLAG_INSISTENT: bakılana kadar ses tekrar eder.
      additionalFlags: alarm ? Int32List.fromList(<int>[4]) : null,
      // Uygulama PIN'li; kilit ekranında içerik telefonun gizlilik ayarına uyar.
      visibility: NotificationVisibility.private,
      styleInformation: BigTextStyleInformation(_body(p)),
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction('done', tr('act_done')),
        AndroidNotificationAction('snooze10', tr('act_snooze10')),
        AndroidNotificationAction('snooze60', tr('act_snooze60')),
      ],
    );
  }

  Future<List<(int, DateTime, String, String)>> _planSummaries(
      ReminderMap events, DateTime now) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('summary_enabled') != true) return const [];
    final minutes = prefs.getInt('summary_minutes') ?? 480;
    final out = <(int, DateTime, String, String)>[];
    for (var i = 0; i < _summaryDays; i++) {
      final when = DateTime(now.year, now.month, now.day + i, minutes ~/ 60, minutes % 60);
      if (!when.isAfter(now)) continue;
      final key = dayKey(when);
      final items = remindersOn(events, when).where((r) => !isDoneOn(r.$2, key)).toList();
      if (items.isEmpty) continue;
      final lines = items.take(6).map((r) {
        final (h, m) = timeOf(r.$2);
        return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}  ${r.$2['title']}';
      }).join('\n');
      // Kimlik takvim gününe bağlı: her gün aynı bildirimin yerini almaz.
      final dayNo = DateTime.utc(when.year, when.month, when.day).millisecondsSinceEpoch ~/ 86400000;
      out.add((_summaryBase + dayNo % 1000, when, tr('n_summary', {'n': items.length}), lines));
    }
    return out;
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required String payload,
    required AndroidNotificationDetails details,
    required bool exact,
    String? match,
  }) async {
    Future<void> run(AndroidScheduleMode mode) => _plugin.zonedSchedule(
          id,
          title,
          body,
          tz.TZDateTime.from(when, tz.local),
          NotificationDetails(android: details),
          androidScheduleMode: mode,
          payload: payload,
          matchDateTimeComponents: switch (match) {
            'daily' => DateTimeComponents.time,
            'weekly' => DateTimeComponents.dayOfWeekAndTime,
            'monthly' => DateTimeComponents.dayOfMonthAndTime,
            'yearly' => DateTimeComponents.dateAndTime,
            _ => null,
          },
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
    try {
      await run(exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle);
    } catch (e) {
      debugPrint('Bildirim kurulamadı, yaklaşık zamanlı deneniyor: $e');
      try {
        await run(AndroidScheduleMode.inexactAllowWhileIdle);
      } catch (e2) {
        debugPrint('Bildirim kurulamadı: $e2');
      }
    }
  }

  /// Silinen / tamamlanan hatırlatıcının ekranda duran bildirimlerini de kaldırır.
  Future<void> dismiss(int eventId) async {
    await _plugin.cancel(eventId); // 1.0.x sürümünün kimliği
    for (var s = 0; s < totalSlots; s++) {
      await _plugin.cancel(notificationId(eventId, s));
    }
  }

  // ==================== DENEME ====================

  AndroidNotificationDetails get _testDetails => AndroidNotificationDetails(
        _chMain,
        tr('ch_reminders'),
        importance: Importance.max,
        priority: Priority.max,
        icon: _icon,
        color: _color,
      );

  Future<void> showTest() => _plugin.show(_testNow, tr('test_title'), tr('test_body'),
      NotificationDetails(android: _testDetails));

  Future<void> scheduleTest() async => _schedule(
        id: _testLater,
        title: tr('test_title'),
        body: tr('test_body'),
        when: DateTime.now().add(const Duration(seconds: 10)),
        payload: '{}',
        details: _testDetails,
        exact: await _android?.canScheduleExactNotifications() ?? true,
      );
}
