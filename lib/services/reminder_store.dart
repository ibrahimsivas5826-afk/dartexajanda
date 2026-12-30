import 'dart:convert';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../logic/reminder_logic.dart';
import 'calendar_service.dart';
import 'notification_service.dart';

/// Hatırlatıcıların tek kaynağı. Takvim, Notlar ve bildirim düğmeleri aynı kaydı kullanır.
class ReminderStore extends ChangeNotifier {
  ReminderStore._();
  static final ReminderStore instance = ReminderStore._();

  static const String _key = 'calendar_events';
  static const String portName = 'dartex_reminders_port';

  ReminderMap events = {};
  Future<void> _queue = Future<void>.value();

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    events = _decode(prefs.getString(_key));
    notifyListeners();
  }

  /// Uygulama açıkken bildirim düğmesine basılırsa ekran kendini yeniler.
  void listenToBackground() {
    final port = ReceivePort();
    IsolateNameServer.removePortNameMapping(portName);
    IsolateNameServer.registerPortWithName(port.sendPort, portName);
    port.listen((_) => load());
  }

  static ReminderMap _decode(String? data) {
    if (data == null) return {};
    try {
      final Map<String, dynamic> raw = jsonDecode(data);
      return raw.map((k, v) => MapEntry(
          k, [for (final e in v as List) Map<String, dynamic>.from(e as Map)]));
    } catch (e) {
      debugPrint('Hatırlatıcılar okunamadı: $e');
      return {};
    }
  }

  /// Her değişiklik önce diskteki son hâli okur; böylece bildirimden yapılan
  /// değişikliğin üstüne yazılmaz.
  Future<void> _mutate(void Function(ReminderMap ev) change) {
    final run = _queue.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final ev = _decode(prefs.getString(_key));
      change(ev);
      ev.removeWhere((_, list) => list.isEmpty);
      await prefs.setString(_key, jsonEncode(ev));
      events = ev;
      notifyListeners();
      await NotificationService().syncAll(ev);
    });
    _queue = run.catchError((Object e) {
      debugPrint('Kayıt hatası: $e');
    });
    return run;
  }

  (String, Reminder)? find(int id) => _findIn(events, id);

  static (String, Reminder)? _findIn(ReminderMap ev, int id) {
    for (final entry in ev.entries) {
      for (final r in entry.value) {
        if (r['id'] == id) return (entry.key, r);
      }
    }
    return null;
  }

  static void _remove(ReminderMap ev, int id) {
    for (final list in ev.values) {
      list.removeWhere((r) => r['id'] == id);
    }
  }

  /// Yeni kayıt ya da düzenleme (tarih de değişebilir).
  Future<void> save(String key, Reminder reminder) async {
    final id = reminder['id'] as int;
    final old = find(id);
    final r = Map<String, dynamic>.of(reminder);
    if (old != null) {
      await NotificationService().dismiss(id);
      await CalendarService.removeFor(old.$2);
    }
    r.remove('calendarEventId');
    r.remove('calendarId');
    await _mutate((ev) {
      _remove(ev, id);
      (ev[key] ??= []).add(r);
    });
  }

  Future<void> delete(int id) async {
    final old = find(id);
    await _mutate((ev) => _remove(ev, id));
    await NotificationService().dismiss(id);
    if (old != null) await CalendarService.removeFor(old.$2);
  }

  Future<void> setDone(int id, String day, bool done) async {
    if (done) await NotificationService().dismiss(id);
    await _mutate((ev) {
      final f = _findIn(ev, id);
      if (f == null) return;
      final r = f.$2;
      if (done) r.remove('snooze');
      if (repeatOf(r) == 'none') {
        r['done'] = done;
        return;
      }
      final days = [for (final d in (r['doneDates'] as List? ?? const [])) d.toString()]
        ..remove(day);
      if (done) days.add(day);
      days.sort();
      r['doneDates'] = days.length > 60 ? days.sublist(days.length - 60) : days;
    });
  }

  /// Eski sürümlerin telefon takvimine yazdığı kayıtları kaldırır.
  Future<void> cleanPhoneCalendar() async {
    final linked = [
      for (final r in events.values.expand((l) => l))
        if (r['calendarEventId'] != null) Map<String, dynamic>.of(r),
    ];
    final cleaned = <int>{};
    for (final r in linked) {
      if (r['id'] is int && await CalendarService.removeFor(r)) cleaned.add(r['id'] as int);
    }
    if (cleaned.isEmpty) return;
    await _mutate((ev) {
      for (final r in ev.values.expand((l) => l)) {
        if (cleaned.contains(r['id'])) {
          r
            ..remove('calendarEventId')
            ..remove('calendarId');
        }
      }
    });
  }

  /// Yedek başka telefondan gelmiş olabilir: eski takvim numaraları bu telefonda
  /// başka bir etkinliğe ait olabileceği için bağlantı koparılır.
  Future<void> forgetCalendarLinks() => _mutate((ev) {
        for (final r in ev.values.expand((l) => l)) {
          r
            ..remove('calendarEventId')
            ..remove('calendarId');
        }
      });

  Future<void> markDoneFromNotification(int id) async {
    final f = find(id);
    if (f == null) return;
    await setDone(id, lastNotifiedKey(f.$2, f.$1, DateTime.now()), true);
  }

  Future<void> snooze(int id, Duration by) => _mutate((ev) {
        final f = _findIn(ev, id);
        if (f == null) return;
        f.$2['snooze'] = DateTime.now().add(by).millisecondsSinceEpoch;
      });
}
